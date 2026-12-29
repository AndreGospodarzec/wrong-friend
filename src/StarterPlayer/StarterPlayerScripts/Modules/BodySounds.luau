--!strict
-- BodySounds: footsteps and jumps of the other players. Roblox plays these only for bodies that
-- are linked to a player, so we do it here. Values are the same as Roblox's own.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local BodySounds = {}

local function sound(root: BasePart, name: string, id: string): Sound
	local new = Instance.new("Sound")
	new.Name = name
	new.SoundId = id
	new.Volume = 0.65
	new.RollOffMinDistance = 5
	new.RollOffMaxDistance = 150
	new.Parent = root
	return new
end

local function addSounds(body: Instance)
	local root = body:WaitForChild("HumanoidRootPart", 30) :: BasePart?
	local humanoid = body:WaitForChild("Humanoid", 30) :: Humanoid?
	if not root or not humanoid then
		return
	end
	local steps = sound(root, "OtherRunning", "rbxasset://sounds/action_footsteps_plastic.mp3")
	steps.Looped = true
	steps.PlaybackSpeed = 1.85
	local jump = sound(root, "OtherJumping", "rbxasset://sounds/action_jump.mp3")
	local wasUp = false

	local connection
	connection = RunService.Heartbeat:Connect(function()
		if not body.Parent then
			connection:Disconnect()
			return
		end
		local other = body ~= Players.LocalPlayer.Character -- Roblox plays our own
		local velocity = root.AssemblyLinearVelocity
		local inAir = humanoid.FloorMaterial == Enum.Material.Air
		local walking = other
			and not inAir
			and velocity.Magnitude > 0.5
			and humanoid.MoveDirection.Magnitude > 0.5
		if steps.Playing ~= walking then
			steps.Playing = walking
		end
		local up = inAir and velocity.Y > 10
		if other and up and not wasUp then
			jump:Play()
		end
		wasUp = up
	end)
end

function BodySounds.Start()
	local bodies = workspace:WaitForChild("Bodies")
	bodies.ChildAdded:Connect(addSounds)
	for _, body in bodies:GetChildren() do
		task.spawn(addSounds, body)
	end
end

return BodySounds
