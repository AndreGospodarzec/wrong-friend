--!strict
-- Server start script. Loads every ModuleScript in ServerScriptService.Modules, then starts them.
-- A module that has work to do at the start returns a table with a Start function.
-- All modules are loaded before any is started, so they can safely use each other.

local ServerScriptService = game:GetService("ServerScriptService")

local loaded: { any } = {}
for _, moduleScript in ServerScriptService.Modules:GetChildren() do
	if moduleScript:IsA("ModuleScript") then
		table.insert(loaded, (require :: any)(moduleScript))
	end
end

for _, module in loaded do
	if module.Start then
		module.Start()
	end
end

print(`[Wrong Friend] Server ready, {#loaded} modules`)
