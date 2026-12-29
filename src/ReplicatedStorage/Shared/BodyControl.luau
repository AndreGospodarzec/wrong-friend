--!strict
-- BodyControl: moves bodies from their player's own keys.
-- Roblox normally does this through Player.Character. We can't use that link, because every
-- device can read it, and a cheat would then know who is in a copied body.
--
-- The server runs this for every body. A player's device runs it for its own body only,
-- so walking feels instant. The server's result always wins.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local BodyControl = {}

local bodies: { [Player]: Model } = {} -- on a player's device this only ever holds its own body

function BodyControl.set(player: Player, body: Model?)
	bodies[player] = body :: any
end

local function readMove(context: Instance): Vector3
	local action = context:FindFirstChild("MoveAction") :: InputAction?
	local move = action and action:GetState()
	if typeof(move) ~= "Vector2" or move ~= move or move.Magnitude < 0.01 then
		return Vector3.zero
	end
	if move.Magnitude > 1 then
		move = move.Unit
	end
	return Vector3.new(move.X, 0, -move.Y)
end

local function step()
	for player, body in bodies do
		local humanoid = body:FindFirstChildOfClass("Humanoid")
		local contexts = player:FindFirstChild("InputContexts")
		local context = contexts and contexts:FindFirstChild("CharacterContext")
		if player.Parent ~= Players or not humanoid or not context then
			continue
		end
		local _, cameraAngle = player:GetCameraState().CFrame:ToOrientation()
		humanoid:Move(CFrame.Angles(0, cameraAngle, 0):VectorToWorldSpace(readMove(context)))
		local jump = context:FindFirstChild("JumpAction") :: InputAction?
		-- Humanoid.Jump does nothing on a body without a linked player, so we start the jump ourselves.
		if jump and jump:GetState() == true and humanoid:GetState() == Enum.HumanoidStateType.Running then
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
end

function BodyControl.Start()
	RunService:BindToSimulation(step)
end

return BodyControl
