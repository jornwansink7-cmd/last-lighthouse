--!strict
-- Runs the steps of a Story stage (StoryStages `steps`, Config/StorySearch) one after another.
-- Every step kind has a module in Search/ that gets the step, its folder Map.Search.<id> and a
-- Context with what it may do (prompts, minigames, enemies, texts). When the last step is done,
-- hooks.finished() runs (StoryMatchService: clue, boat).
-- The step being played is published as attribute SearchStep ("<id>:<kind>") for the client
-- (story/client/SearchController: detector, flashlight marks, carry hint).
-- Players without progress for StorySearch.hintDelay seconds get a hint.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StorySearch = require(ReplicatedStorage.Shared.Config.StorySearch)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Util = require(script.Parent.Search.Util)

local Attr = GameState.Attributes
local GATE_FADE = 1 -- seconds

local StoryObjectives = {}

export type Hooks = {
	say: (text: string) -> (),
	toast: (player: Player, text: string, kind: string) -> (),
	sound: (name: string, position: Vector3) -> (),
	spawn: (enemies: { [string]: number }, points: { Vector3 }) -> (),
	hold: (roleId: string, position: Vector3, facing: Vector3) -> Model?,
	release: (enemy: Model) -> (),
	zoneLeft: (zone: string) -> number, -- enemies of an encounter zone still alive (-1 = not come yet)
	reward: (coins: number) -> (), -- coins for everyone
	changed: () -> (), -- the objective text changed
	finished: () -> (), -- the last step is done
	replay: () -> boolean, -- everyone has saved the survivors before: steps use their `replay`
}

export type Context = {
	step: StorySearch.Step,
	folder: Instance,
	map: Model,
	random: Random,
	alive: () -> boolean, -- false once this step is over (stop waiting)
	done: () -> (),
	progress: (n: number, total: number) -> (),
	say: (text: string) -> (),
	toast: (player: Player, text: string, kind: string) -> (),
	sound: (name: string, position: Vector3) -> (),
	hold: (roleId: string, position: Vector3, facing: Vector3) -> Model?, -- an enemy that waits (nil = no room)
	release: (enemy: Model) -> (),
	spawnAt: (enemies: { [string]: number }?, folder: Instance?) -> (), -- from folder.Spawns (or the step's)
	zoneLeft: (zone: string) -> number,
	itemText: (index: number) -> string?,
	prompt: (part: BasePart, action: string, objectText: string, hold: number, distance: number?) -> ProximityPrompt,
	-- Opens a minigame on one client. `onResult(success, value)`; success = false and value = "cancel"
	-- when the player closed it. A success faster than `minTime` counts as a failure.
	minigame: (player: Player, data: { [string]: any }, minTime: number, onResult: (success: boolean, value: any) -> ()) -> (),
}

export type Handle = {
	stop: (() -> ())?,
	tick: ((dt: number) -> ())?,
	answer: ((player: Player, what: string, a: any, b: any) -> ())?,
	shot: ((part: BasePart, player: Player) -> ())?,
}

export type Runner = {
	intro: () -> string?, -- the first step's startText while it is being played: for a player who arrives
	text: () -> string,
	stop: () -> (),
	tick: (dt: number) -> (),
	answer: (player: Player, what: string, a: any, b: any) -> (),
	shot: (part: BasePart, player: Player) -> (),
	active: () -> (), -- the players are busy (an enemy was defeated): the hint waits
}

type Pending = { token: string, started: number, minTime: number, onResult: (boolean, any) -> () }

local kindModules: { [string]: (StorySearch.Step, Instance, Context) -> Handle } = {}
for _, module in script.Parent:WaitForChild("Search"):GetChildren() do
	if module:IsA("ModuleScript") and module.Name ~= "Util" then
		kindModules[string.lower(string.sub(module.Name, 1, 1)) .. string.sub(module.Name, 2)] = require(module) :: any
	end
end

local function format(text: string, n: number, total: number): string
	local result = string.gsub(text, "{n}", tostring(n))
	result = string.gsub(result, "{total}", tostring(total))
	return result
end

-- The step as it is played: with its `replay` values when everyone has done the stage before.
local function played(step: StorySearch.Step?, hooks: Hooks): StorySearch.Step?
	if not step or not step.replay or not hooks.replay() then
		return step
	end
	local result = table.clone(step)
	for key, value in step.replay :: any do
		(result :: any)[key] = value
	end
	return result
end

local function spawnPoints(folder: Instance?): { Vector3 }
	local points: { Vector3 } = {}
	local spawns = folder and folder:FindFirstChild("Spawns")
	if spawns then
		for _, part in spawns:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(points, part.Position)
			end
		end
	end
	return points
end

function StoryObjectives.start(map: Model, steps: { StorySearch.Step }, hooks: Hooks): Runner
	local search = map:FindFirstChild("Search")
	local index = 0
	local running = true
	local stepToken = 0
	local handle: Handle? = nil
	local objective = ""
	local progressed = "" -- the last progress of this step
	local idle = 0 -- seconds without progress
	local prompts: { ProximityPrompt } = {}
	local pending: { [Player]: Pending } = {}
	local tokenCount = 0
	local random = Random.new()
	local leaving: RBXScriptConnection? = nil

	local function setStepAttribute(step: StorySearch.Step?)
		ReplicatedStorage:SetAttribute(Attr.SearchStep, if step then `{step.id}:{step.kind}` else "")
		ReplicatedStorage:SetAttribute(Attr.SearchLight, step ~= nil and step.kind == StorySearch.kinds.marks)
	end

	local function closeOnClient(player: Player, token: string)
		if player.Parent then
			Remotes.get("SearchStart"):FireClient(player, { kind = "close", token = token })
		end
	end

	local function cancelPending()
		for player, entry in pending do
			pending[player] = nil
			closeOnClient(player, entry.token)
			task.spawn(entry.onResult, false, "cancel")
		end
	end

	local function endStep()
		stepToken += 1
		cancelPending()
		if handle and handle.stop then
			handle.stop()
		end
		handle = nil
		for _, prompt in prompts do
			prompt:Destroy()
		end
		table.clear(prompts)
	end

	local startStep: () -> ()

	startStep = function()
		index += 1
		idle = 0
		progressed = ""
		local step = played(steps[index], hooks)
		if not step then
			setStepAttribute(nil)
			objective = ""
			hooks.finished()
			return
		end
		local folder = search and search:FindFirstChild(step.id)
		if not folder then
			warn(`[StoryObjectives] Map.Search.{step.id} is missing: step skipped`)
			startStep()
			return
		end
		local build = kindModules[step.kind]
		if not build then
			warn(`[StoryObjectives] Unknown step kind "{step.kind}": step skipped`)
			startStep()
			return
		end
		stepToken += 1
		local token = stepToken
		local finishedStep = false
		objective = format(step.text, 0, step.find or 1)
		setStepAttribute(step)
		hooks.changed()
		if step.startText and index > 1 then -- the first one: see Runner.intro
			hooks.say(step.startText)
		end

		local context: Context
		context = {
			step = step,
			folder = folder,
			map = map,
			random = random,
			alive = function(): boolean
				return running and stepToken == token
			end,
			done = function()
				if finishedStep or stepToken ~= token or not running then
					return
				end
				finishedStep = true
				if step.doneText then
					hooks.say(step.doneText)
				end
				if step.coins then
					hooks.reward(step.coins)
				end
				-- Whatever waits for this step: gates on the way, the lift (MapLift).
				local gates = map:FindFirstChild("Gates")
				for _, part in Util.parts(gates and gates:FindFirstChild(step.id)) do
					Util.fade(part, GATE_FADE)
				end
				map:SetAttribute("Done_" .. step.id, true)
				endStep()
				task.delay(StorySearch.doneDelay, function()
					if running then
						startStep()
					end
				end)
			end,
			progress = function(n: number, total: number)
				if stepToken ~= token then
					return
				end
				local now = `{n}/{total}`
				if now ~= progressed then
					progressed = now
					idle = 0
				end
				objective = format(step.text, n, total)
				hooks.changed()
			end,
			say = hooks.say,
			toast = hooks.toast,
			sound = hooks.sound,
			hold = hooks.hold,
			release = hooks.release,
			spawnAt = function(enemies: { [string]: number }?, from: Instance?)
				if not enemies or stepToken ~= token then
					return
				end
				local points = spawnPoints(from or folder)
				if #points == 0 then
					points = spawnPoints(folder)
				end
				if #points > 0 then
					hooks.spawn(enemies, points)
				end
			end,
			zoneLeft = hooks.zoneLeft,
			itemText = function(n: number): string?
				local texts = step.itemTexts
				return texts and texts[n]
			end,
			prompt = function(part: BasePart, action: string, objectText: string, hold: number, distance: number?): ProximityPrompt
				local prompt = Instance.new("ProximityPrompt")
				prompt.Name = "SearchPrompt"
				prompt.ActionText = action
				prompt.ObjectText = objectText
				prompt.HoldDuration = hold
				prompt.MaxActivationDistance = distance or StorySearch.promptDistance
				prompt.RequiresLineOfSight = false
				prompt.Parent = part
				table.insert(prompts, prompt)
				return prompt
			end,
			minigame = function(player: Player, data: { [string]: any }, minTime: number, onResult: (boolean, any) -> ())
				local old = pending[player]
				if old then
					pending[player] = nil
					closeOnClient(player, old.token)
					task.spawn(old.onResult, false, "cancel")
				end
				tokenCount += 1
				local id = `{token}-{tokenCount}`
				pending[player] = { token = id, started = os.clock(), minTime = minTime, onResult = onResult }
				local message = table.clone(data)
				message.token = id
				Remotes.get("SearchStart"):FireClient(player, message)
			end,
		}

		handle = build(step, folder, context)
		if step.enemies and step.kind ~= StorySearch.kinds.defend then
			context.spawnAt(step.enemies, folder)
		end
	end

	local runner: Runner = {
		intro = function(): string?
			local first = played(steps[1], hooks)
			return if index <= 1 and first then first.startText else nil
		end,
		text = function(): string
			return objective
		end,
		stop = function()
			running = false
			endStep()
			setStepAttribute(nil)
			if leaving then
				leaving:Disconnect()
				leaving = nil
			end
		end,
		tick = function(dt: number)
			if running and handle and handle.tick then
				handle.tick(dt)
			end
			idle += dt
			if running and idle >= StorySearch.hintDelay then
				idle = 0
				local step = steps[index]
				local hint = if step then step.hint or StorySearch.kindHints[step.kind] else StorySearch.boatHint
				if hint then
					hooks.say(StorySearch.hintPrefix .. hint)
				end
			end
		end,
		active = function()
			idle = 0
		end,
		answer = function(player: Player, what: string, a: any, b: any)
			if not running then
				return
			end
			if what == "result" then
				local entry = pending[player]
				if not entry or typeof(a) ~= "string" or a ~= entry.token then
					return
				end
				pending[player] = nil
				local success = b == true
				local value: any = nil
				if typeof(b) == "table" then
					success = (b :: any).success == true
					value = (b :: any).value
				end
				if success and os.clock() - entry.started < entry.minTime - StorySearch.minigameSlack then
					success, value = false, "fast" -- impossible that quickly
				end
				entry.onResult(success, value)
			elseif handle and handle.answer then
				handle.answer(player, what, a, b)
			end
		end,
		shot = function(part: BasePart, player: Player)
			if running and handle and handle.shot then
				handle.shot(part, player)
			end
		end,
	}

	leaving = Players.PlayerRemoving:Connect(function(player: Player)
		local entry = pending[player]
		if entry then
			pending[player] = nil
			entry.onResult(false, "cancel")
		end
	end)

	task.defer(startStep)
	return runner
end

return StoryObjectives
