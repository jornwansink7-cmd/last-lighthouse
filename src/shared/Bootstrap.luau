--!strict
-- Starts a place's services (server) or controllers (client).
-- Finds every ModuleScript under `root` whose name ends in `suffix` (also in sub-folders such as
-- "Common" and "Match", but not inside other modules), calls Init() on all of them first and then
-- Start() on all of them.
-- Init: set up state, no yielding, no talking to other modules' state.
-- Start: run; everything is initialised by now.

type Module = {
	Init: ((self: any) -> ())?,
	Start: ((self: any) -> ())?,
}

local Bootstrap = {}

local function collect(container: Instance, suffix: string, found: { [string]: ModuleScript })
	for _, child in container:GetChildren() do
		if child:IsA("ModuleScript") then
			if string.sub(child.Name, -#suffix) == suffix then
				assert(not found[child.Name], `Two modules are called "{child.Name}"`)
				found[child.Name] = child
			end
		elseif child:IsA("Folder") then
			collect(child, suffix, found)
		end
	end
end

function Bootstrap.run(root: Instance, suffix: string, label: string)
	local scripts: { [string]: ModuleScript } = {}
	collect(root, suffix, scripts)

	local modules: { [string]: Module } = {}
	for name, moduleScript in scripts do
		local ok, result = pcall(require, moduleScript)
		if ok then
			modules[name] = result :: any
		else
			warn(`[{label}] could not load {name}: {result}`)
		end
	end

	for name, module in modules do
		local init = module.Init
		if init then
			local ok, err = pcall(function()
				init(module)
			end)
			if not ok then
				warn(`[{label}] {name}.Init failed: {err}`)
			end
		end
	end

	for name, module in modules do
		local start = module.Start
		if start then
			task.spawn(function()
				local ok, err = pcall(function()
					start(module)
				end)
				if not ok then
					warn(`[{label}] {name}.Start failed: {err}`)
				end
			end)
		end
	end
end

return Bootstrap
