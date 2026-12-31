--!strict
-- Unstuck: helps someone who can't get out of a gap. Roblox's Reset button is hidden, because a new
-- body would be a way to flee. This moves you a few studs, to the nearest free spot in the same area,
-- so it can't save anyone from the Copycat. It works the same for everyone.
--
-- Somebody is stuck when they have tried to walk for 6 s, in different directions, and are still on
-- the same spot. Leaning against a wall in one direction doesn't count.

local Bodies = require(script.Parent.Bodies)
local People = require(script.Parent.People)
local Round = require(script.Parent.Round)
local Sightings = require(script.Parent.Sightings)

local STEP = 0.5
local TRIES = 12 -- steps of trying to walk
local SAME_SPOT = 2 -- in studs
local ONE_WAY = 0.6 -- the average of all directions: 1 is always the same way, 0 is all ways alike

type Try = { body: Model, place: Vector3, sum: Vector3, count: number }

local tries: { [Player]: Try } = {}
local random = Random.new()

local Unstuck = {}

-- The nearest spot in the same area where a body fits, or nil.
function Unstuck.freeSpot(position: Vector3): Vector3?
	local area = Sightings.areaOf(position)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances = { workspace.Mall }
	rayParams.RespectCanCollide = true
	local boxParams = OverlapParams.new()
	boxParams.FilterType = Enum.RaycastFilterType.Include
	boxParams.FilterDescendantsInstances = { workspace.Mall }
	boxParams.RespectCanCollide = true
	local turn = random:NextNumber(0, 2 * math.pi) -- so a second try doesn't end in the same place
	for _, radius in { 4, 6, 8, 10 } do
		for index = 1, 12 do
			local angle = turn + index / 12 * 2 * math.pi
			local above = position + Vector3.new(math.cos(angle) * radius, 1.5, math.sin(angle) * radius)
			local floor = workspace:Raycast(above, Vector3.new(0, -8, 0), rayParams)
			if floor and floor.Normal.Y > 0.9 and math.abs(floor.Position.Y - (position.Y - 3)) < 2.5 then
				local spot = floor.Position + Vector3.new(0, 3.2, 0)
				if Sightings.areaOf(spot) == area and #workspace:GetPartBoundsInBox(CFrame.new(spot + Vector3.new(0, 0.3, 0)), Vector3.new(4, 5.6, 4), boxParams) == 0 then
					return spot
				end
			end
		end
	end
	return nil
end

local function watch(player: Player)
	local body = Bodies.of(player)
	local humanoid = body and body:FindFirstChildOfClass("Humanoid")
	if not body or not humanoid or humanoid.Health <= 0 or humanoid.WalkSpeed < 1 or Round.isSafe(player) then
		tries[player] = nil -- held in a Memory Check, or no body right now
		return
	end
	local place = body:GetPivot().Position
	local own = tries[player]
	if not own or own.body ~= body or (place - own.place).Magnitude > SAME_SPOT then
		tries[player] = { body = body, place = place, sum = Vector3.zero, count = 0 }
		return
	end
	local direction = humanoid.MoveDirection
	if direction.Magnitude < 0.3 then
		return
	end
	own.sum += direction.Unit
	own.count += 1
	if own.count < TRIES then
		return
	end
	tries[player] = nil
	if own.sum.Magnitude / own.count < ONE_WAY then
		local spot = Unstuck.freeSpot(place)
		if spot then
			body:PivotTo(CFrame.new(spot) * body:GetPivot().Rotation)
		end
	end
end

function Unstuck.Start()
	People.onRemoving(function(player)
		tries[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(STEP)
			for _, player in People.list() do
				if not People.isBot(player) then -- bots find their way by themselves
					watch(player)
				end
			end
		end
	end)
end

return Unstuck
