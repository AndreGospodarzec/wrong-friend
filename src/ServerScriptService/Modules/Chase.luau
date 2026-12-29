--!strict
-- Chase: what happens after a mask cracks. The Copycat runs as a red shadow for a short time.
-- Any friend who touches it wins the round. If it gets away, it is itself again, out of sight.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local Sight = require(ReplicatedStorage.Shared.Sight)
local Bodies = require(script.Parent.Bodies)
local Disguise = require(script.Parent.Disguise)
local Jobs = require(script.Parent.Jobs)
local People = require(script.Parent.People)
local Round = require(script.Parent.Round)
local Feats = require(script.Parent.Feats)

local SETTINGS = GameSettings.Chase

local running = false

local Chase = {}

-- Bodies of the friends who are still in play
local function activeBodies(): { [Player]: Model }
	local found = {}
	for _, player in People.list() do
		local body = Bodies.of(player)
		local humanoid = body and body:FindFirstChildOfClass("Humanoid")
		if body and humanoid and humanoid.Health > 0 and Round.groupOf(player) == "Active" then
			found[player] = body
		end
	end
	return found
end

local function pushAway(from: Vector3)
	for _, body in activeBodies() do
		local root = body:FindFirstChild("HumanoidRootPart") :: BasePart?
		local offset = body:GetPivot().Position - from
		if root and offset.Magnitude <= SETTINGS.PushDistance then
			local flat = offset * Vector3.new(1, 0, 1)
			local direction = if flat.Magnitude > 0.1 then flat.Unit else Vector3.xAxis
			root.AssemblyLinearVelocity = direction * SETTINGS.PushSpeed + Vector3.new(0, 20, 0)
		end
	end
end

local function touchedBy(shadow: Model): Player?
	for player, body in activeBodies() do
		local offset = body:GetPivot().Position - shadow:GetPivot().Position
		if offset.Magnitude <= SETTINGS.TouchDistance and Sight.between(body, shadow, 20) then
			return player
		end
	end
	return nil
end

-- A free spot in a room that no friend can see, as far from them as possible.
local function hidingPlace(): CFrame
	local best, bestScore = CFrame.new(0, 3.5, 26), -math.huge
	local friends = activeBodies()
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Mall }
	for _, room in workspace.Mall.Rooms:GetChildren() do
		local floor = room:FindFirstChild("FloorColor") :: BasePart
		local top = floor.Position.Y + floor.CFrame:VectorToWorldSpace(floor.Size):Dot(Vector3.yAxis) / 2
		for _, offset in { Vector3.zero, Vector3.new(9, 0, 0), Vector3.new(-9, 0, 0), Vector3.new(0, 0, 9), Vector3.new(0, 0, -9) } do
			local spot = Vector3.new(floor.Position.X, top + 3.3, floor.Position.Z) + offset
			if #workspace:GetPartBoundsInBox(CFrame.new(spot + Vector3.new(0, 0.3, 0)), Vector3.new(4, 5, 4), params) > 0 then
				continue
			end
			local score = 1000
			for _, body in friends do
				local position = body:GetPivot().Position
				score = math.min(score, (position - spot).Magnitude)
				if Sight.clear(position + Vector3.new(0, 1.5, 0), spot + Vector3.new(0, 1.5, 0)) then
					score -= 1000
				end
			end
			if score > bestScore then
				best, bestScore = CFrame.new(spot), score
			end
		end
	end
	return best
end

function Chase.isRunning(): boolean
	return running
end

-- Yields until the chase is over. Returns whether the Copycat got away.
function Chase.run(copycat: Player, seconds: number): boolean
	local body = Bodies.of(copycat)
	local humanoid = body and body:FindFirstChildOfClass("Humanoid")
	if not body or not humanoid then
		return false
	end
	running = true
	Jobs.setBlocked(copycat, true)
	Disguise.crack()
	local speed = humanoid.WalkSpeed
	humanoid.WalkSpeed = speed * SETTINGS.Speed
	pushAway(body:GetPivot().Position)

	local startedAt = os.clock()
	local touched = false
	local isGone = false
	while os.clock() - startedAt < seconds do
		task.wait()
		local phase = Round.phaseName()
		if Bodies.of(copycat) ~= body or humanoid.Health <= 0 or not (phase == "Main" or phase == "LightsOut") then
			isGone = true
			break
		end
		local friend = if os.clock() - startedAt >= SETTINGS.HeadStart then touchedBy(body) else nil
		if friend and Round.touchCopycat(friend) then
			touched = true
			Feats.report("Touch", friend)
			break
		end
	end

	humanoid.WalkSpeed = speed
	if not touched and not isGone then
		body:PivotTo(hidingPlace())
		Disguise.recover()
	end
	Jobs.setBlocked(copycat, false)
	running = false
	return not touched
end

return Chase
