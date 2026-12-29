--!strict
-- Player-side start script. Works like the server's Main, for the Modules folder next to it.
-- These modules only show things and send requests. The server decides everything that matters.

local modules = script.Parent:WaitForChild("Modules")

local loaded: { any } = {}
for _, moduleScript in modules:GetChildren() do
	if moduleScript:IsA("ModuleScript") then
		table.insert(loaded, (require :: any)(moduleScript))
	end
end

for _, module in loaded do
	if module.Start then
		module.Start()
	end
end

print(`[Wrong Friend] Player ready, {#loaded} modules`)
