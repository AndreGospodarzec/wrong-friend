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

local GROUP = "Bodies" -- people walk through each other, so nobody can block a door

local bodies: { [Player]: Model } = {}
local looks: { [Player]: HumanoidDescription } = {}
local folder: Folder
local givenListeners: { (Player) -> () } = {}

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
		local ok, result = pcall(function()
			return Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId)
		end)
		if not ok then
			warn(`[Wrong Friend] Couldn't load an avatar, using a plain one: {result}`)
		end
		local look = if ok then result else Instance.new("HumanoidDescription")
		if not People.isHere(player) then
			return look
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

-- Gives a new body, in place of an old one. Yields. onDied runs once if this body dies.
function Bodies.give(player: Player, position: CFrame, onDied: (Model) -> ()): Model?
	local body = Players:CreateHumanoidModelFromDescriptionAsync(Bodies.lookOf(player), Enum.HumanoidRigType.R15)
	if not People.isHere(player) then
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
	end)
end

return Bodies
