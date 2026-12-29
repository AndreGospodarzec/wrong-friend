--!strict
-- Exits: during lights out, a friend who stands at an exit for 3 s is out.
-- Only the server measures it. The door never opens for the Copycat or an Echo, and only they
-- themselves are told so.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local Bodies = require(script.Parent.Bodies)
local People = require(script.Parent.People)
local Round = require(script.Parent.Round)
local Feats = require(script.Parent.Feats)

local exitEvent = ReplicatedStorage.Shared.ExitEvent
local roleGiven = ReplicatedStorage.Shared.RoleGiven
local SETTINGS = GameSettings.Escape

type Stand = { exit: Instance, since: number, shut: boolean }

local random = Random.new()
local standing: { [Player]: Stand } = {}
local outside: { [Player]: boolean } = {}

local Exits = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function exitAt(player: Player): Instance?
	local body = Bodies.of(player)
	local humanoid = body and body:FindFirstChildOfClass("Humanoid")
	if not body or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	for _, exit in workspace.Mall.Exits:GetChildren() do
		local offset = body:GetPivot().Position - ((exit :: Model).PrimaryPart :: BasePart).Position
		if (offset * Vector3.new(1, 0, 1)).Magnitude <= SETTINGS.ExitDistance and math.abs(offset.Y) < 8 then
			return exit
		end
	end
	return nil
end

local function moveOutside(player: Player)
	local body = Bodies.of(player)
	if body then
		local floor = workspace.Mall.Outside.Floor
		local spot = Vector3.new(random:NextNumber(-16, 16), floor.Size.Y / 2 + 3.3, random:NextNumber(-7, 7))
		body:PivotTo(floor.CFrame * CFrame.new(spot))
		outside[player] = true
	end
end

local function leave(player: Player)
	if standing[player] then
		standing[player] = nil
		if People.isHere(player) then
			People.send(exitEvent, player, "Left")
		end
	end
end

local function step(player: Player)
	local group = Round.groupOf(player)
	local canOpen = group == "Active"
	-- In the spotlight of a Memory Check nobody can escape, so the 3 s start again afterwards.
	local exit = if (canOpen or group == "Copycat" or group == "Echo") and not Round.isSafe(player) then exitAt(player) else nil
	local current = standing[player]
	if not exit then
		leave(player)
	elseif not current or current.exit ~= exit or current.shut ~= not canOpen then
		standing[player] = { exit = exit, since = now(), shut = not canOpen }
		People.send(exitEvent, player, if canOpen then "Standing" else "Shut", now() + SETTINGS.StandTime)
	elseif canOpen and now() - current.since >= SETTINGS.StandTime and Round.escape(player) then
		standing[player] = nil
		Feats.report("Escape", player)
		moveOutside(player)
		People.send(roleGiven, player, "Escaped")
		for _, other in People.list() do
			if Round.groupOf(other) then
				-- The list shows this to everyone anyway.
				People.send(exitEvent, other, "Escaped", player.DisplayName, other == player)
			end
		end
	end
end

function Exits.Start()
	Bodies.onGiven(function(player)
		if Round.groupOf(player) == "Escaped" then
			moveOutside(player)
		end
	end)
	-- After the round everyone waits in the mall again.
	Round.onPhase(function(phase)
		if phase == "Waiting" then
			for player in outside do
				local body = Bodies.of(player)
				if body then
					body:PivotTo(Round.spawnPlace())
				end
			end
			table.clear(outside)
		end
	end)
	People.onRemoving(function(player)
		standing[player] = nil
		outside[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			local isOpen = Round.phaseName() == "LightsOut" and now() < ReplicatedStorage.Shared.RoundState:GetAttribute("EndsAt")
			for _, player in People.list() do
				if isOpen then
					step(player)
				else
					leave(player)
				end
			end
		end
	end)
end

return Exits
