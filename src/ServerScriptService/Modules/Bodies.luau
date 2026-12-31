--!strict
-- Bodies: makes, finds and removes every player's body.
-- Player.Character stays empty on the server, because Roblox would send it to everyone.
-- Always ask Bodies.of(player) instead. Only a player's own device is told which body is theirs.

local HttpService = game:GetService("HttpService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BodyControl = require(ReplicatedStorage.Shared.BodyControl)
local People = require(script.Parent.People)

local bodyGiven = ReplicatedStorage.Shared.BodyGiven

-- Everyone moves with the same animations (BodyMotion adds the rest). An avatar's own walk would be a
-- way to tell a disguise from the real friend, whenever Roblox is slow to swap it.
local SAME_FOR_ALL = { "ClimbAnimation", "FallAnimation", "IdleAnimation", "JumpAnimation", "RunAnimation", "SwimAnimation", "WalkAnimation" }

local GROUP = "Bodies" -- people walk through each other, so nobody can block a door

local bodies: { [Player]: Model } = {}
local looks: { [Player]: HumanoidDescription } = {}
local folder: Folder
local givenListeners: { (Player) -> () } = {}
local requests: { [Player]: number } = {} -- the newest wish for a body, so a slow older one is dropped

local Bodies = {}

function Bodies.of(player: Player): Model?
	return bodies[player]
end

-- The player's Roblox avatar. Yields the first time.
function Bodies.lookOf(player: Player): HumanoidDescription
	if People.isBot(player) then
		return People.lookOf(player)
	end
	if not looks[player] then
		local ok, result = false, nil :: any
		for try = 1, if player.UserId > 0 then 3 else 1 do -- test players have no avatar to wait for
			ok, result = pcall(function()
				return Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId)
			end)
			if ok or not People.isHere(player) then
				break
			end
			task.wait(try * 0.5)
		end
		if not ok then
			warn(`[Wrong Friend] Couldn't load an avatar, using a plain one: {result}`)
		end
		local look = if ok then result else Instance.new("HumanoidDescription")
		if not People.isHere(player) then
			return look
		end
		for _, name in SAME_FOR_ALL do
			(look :: any)[name] = 0
		end
		looks[player] = look
	end
	return looks[player]
end

-- The same for everyone. If only Echoes could be walked through, touching a decoy would expose it.
local function letThrough(body: Model)
	local function add(part: Instance)
		if part:IsA("BasePart") then
			part.CollisionGroup = GROUP
		end
	end
	for _, part in body:GetDescendants() do
		add(part)
	end
	body.DescendantAdded:Connect(add)
end

function Bodies.remove(player: Player)
	local body = bodies[player]
	bodies[player] = nil
	BodyControl.set(player, nil)
	if body then
		body:Destroy()
	end
end

-- Roblox can fail to build an avatar. Then this tries again, from the third time on with a plain look,
-- because someone without a body couldn't play the round at all.
local function build(player: Player, request: number): Model?
	local try = 0
	while People.isHere(player) and requests[player] == request do
		try += 1
		local look = if try <= 2 then Bodies.lookOf(player) else Instance.new("HumanoidDescription")
		local ok, result = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(look, Enum.HumanoidRigType.R15)
		end)
		if ok then
			return result
		end
		warn(`[Wrong Friend] Couldn't build a body, trying again: {result}`)
		task.wait(math.min(try * 0.5, 5))
	end
	return nil
end

-- Gives a new body, in place of an old one. Yields. onDied runs once if this body dies.
function Bodies.give(player: Player, position: CFrame, onDied: (Model) -> ()): Model?
	local request = (requests[player] or 0) + 1
	requests[player] = request
	local body = build(player, request)
	if not body then
		return nil
	elseif not People.isHere(player) or requests[player] ~= request then
		body:Destroy()
		return nil
	end
	Bodies.remove(player)
	-- A random name, so the name says nothing about the owner.
	body.Name = HttpService:GenerateGUID(false)
	body.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local humanoid = body:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayName = player.DisplayName
	humanoid.Died:Once(function()
		onDied(body)
	end)
	letThrough(body)
	body:PivotTo(position)
	bodies[player] = body
	body.Parent = folder
	BodyControl.set(player, body)
	People.send(bodyGiven, player, body.Name)
	for _, listener in givenListeners do
		task.spawn(listener, player)
	end
	return body
end

-- Names the pose that everyone sees on this body (module BodyMotion), or nil for none.
-- Only for things others may know: a pose must never tell who the Copycat is.
function Bodies.setPose(player: Player, pose: string?)
	local body = bodies[player]
	if body then
		body:SetAttribute("Pose", pose)
	end
end

-- Calls the function with the player every time someone gets a new body.
function Bodies.onGiven(listener: (Player) -> ())
	table.insert(givenListeners, listener)
end

function Bodies.Start()
	PhysicsService:RegisterCollisionGroup(GROUP)
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
	folder = Instance.new("Folder")
	folder.Name = "Bodies"
	folder.Parent = workspace
	BodyControl.Start()

	-- Everyone's mall loads round the same spot. A spot per player would tell others who is where.
	local function onPlayerAdded(player: Player)
		player.ReplicationFocus = workspace.Mall.Fountain:FindFirstChildWhichIsA("BasePart", true)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	People.onRemoving(function(player)
		Bodies.remove(player)
		looks[player] = nil
		requests[player] = nil
	end)
end

return Bodies
