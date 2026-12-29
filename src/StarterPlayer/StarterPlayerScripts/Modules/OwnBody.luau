--!strict
-- OwnBody: connects this device to its own body. The server tells only us which one it is.
-- Setting Character here changes nothing on the server or on other devices. It lets Roblox's own
-- camera, animations and sounds work as usual.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BodyControl = require(Shared:WaitForChild("BodyControl"))
local bodyGiven = Shared:WaitForChild("BodyGiven") :: RemoteEvent

local OwnBody = {}

function OwnBody.Start()
	local player = Players.LocalPlayer
	local newest: string? = nil
	BodyControl.Start()
	-- Roblox's Reset button can't reach a body that isn't linked, so we hide it.
	task.spawn(function()
		while not pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", false) do
			task.wait(1)
		end
	end)
	bodyGiven.OnClientEvent:Connect(function(name: string)
		newest = name
		local body = workspace:WaitForChild("Bodies"):WaitForChild(name, 30)
		if not body or not body:WaitForChild("HumanoidRootPart", 30) or newest ~= name then
			return
		end
		player.Character = body :: Model
		RunService:SetPredictionMode(body, Enum.PredictionMode.On)
		BodyControl.set(player, body :: Model)
		workspace.CurrentCamera.CameraSubject = body:WaitForChild("Humanoid") :: Humanoid
	end)
end

return OwnBody
