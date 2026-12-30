--!strict
-- Short tips on a note during the first Defense match of a player (Config/Guide.defenseTips): how to
-- begin, the beam, the pause and the boss. Saved as seen at the boss or at the end of the match.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Controls = require(ReplicatedStorage.Shared.Controls)
local DefenseProgress = require(ReplicatedStorage.Shared.DefenseProgress)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Guide = require(ReplicatedStorage.Shared.Config.Guide)
local GuideUtil = require(ReplicatedStorage.Shared.GuideUtil)
local PostKit = require(ReplicatedStorage.Shared.PostKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Config.UiTheme)
local UiKit = require(ReplicatedStorage.Shared.UiKit)

local Attr = GameState.Attributes
local PlayerAttr = GameState.PlayerAttributes
local States = GameState.MatchStates
local tips = Guide.defenseTips

local NOTE_TOP = 184 -- pixels: under the status line
local NOTE_BOSS_TOP = 332 -- under the boss bar and its warning (two lines)
local NOTE_WIDTH = 720
local FADE_SECONDS = 0.6

local player = Players.LocalPlayer

local DefenseTipsController = {}

local function attr(name: string, default: any): any
	local value = ReplicatedStorage:GetAttribute(name)
	return if value == nil then default else value
end

function DefenseTipsController:Start()
	while player:GetAttribute(PlayerAttr.DataLoaded) ~= true do
		player:GetAttributeChangedSignal(PlayerAttr.DataLoaded):Wait()
	end
	local isNew = next(DefenseProgress.decode(player:GetAttribute(PlayerAttr.DefenseLevels))) == nil
	if not isNew or GuideUtil.decode(player:GetAttribute(PlayerAttr.Guide))[Guide.flags.DefenseTips] then
		return
	end
	local playerGui = player:WaitForChild("PlayerGui")
	while playerGui:FindFirstChild("LoadingScreen") do
		task.wait(0.2)
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "DefenseTips"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 3
	local note = PostKit.note(gui, "Tip", UDim2.new(0.5, 0, 0, NOTE_TOP), NOTE_WIDTH, 22, Theme.post.colors.note)
	UiKit.scaleHud(gui)
	gui.Parent = playerGui

	-- Shows the lines one after another; stops early when `isOver`.
	local function show(lines: { string }, isOver: () -> boolean)
		for _, line in lines do
			if isOver() then
				break
			end
			note.root.Position = UDim2.new(0.5, 0, 0, if attr(Attr.BossName, "") == "" then NOTE_TOP else NOTE_BOSS_TOP)
			PostKit.showNote(note, Controls.text(line))
			local hideAt = os.clock() + tips.seconds
			while os.clock() < hideAt and not isOver() do
				task.wait(0.1)
			end
		end
		PostKit.hideNote(note, FADE_SECONDS)
	end
	local function state(): string
		return attr(Attr.MatchState, States.Waiting)
	end
	local function isEnded(): boolean
		return state() == States.Won or state() == States.Lost
	end
	local function bossIsHere(): boolean
		return attr(Attr.BossName, "") ~= ""
	end
	local function waitFor(condition: () -> boolean)
		while not condition() and not isEnded() do
			task.wait(0.2)
		end
	end

	show(tips.start, function()
		return state() ~= States.Waiting
	end)
	waitFor(function()
		return state() == States.Playing
	end)
	show(tips.fight, isEnded)
	waitFor(function()
		return attr(Attr.PauseEndsAt, 0) > 0 or bossIsHere()
	end)
	if not bossIsHere() then
		show(tips.pause, function()
			return isEnded() or bossIsHere()
		end)
	end
	waitFor(function(): boolean -- not while nothing hurts it (level 5)
		return bossIsHere() and not attr(Attr.BossGuarded, false)
	end)
	Remotes.get("GuideEvent"):FireServer(Guide.flags.DefenseTips)
	show(tips.boss, isEnded)
	task.wait(FADE_SECONDS)
	gui:Destroy()
end

return DefenseTipsController
