--!strict
-- Catching: the Copycat raises the white mask next to a friend. Whoever is still near when the time
-- is over becomes an Echo. The server picks the friend and decides everything. A device only says
-- "now". Everyone near can see the raised mask, so a catch in public gives the disguise away.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local Sight = require(ReplicatedStorage.Shared.Sight)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local Bodies = require(script.Parent.Bodies)
local Disguise = require(script.Parent.Disguise)
local Echoes = require(script.Parent.Echoes)
local People = require(script.Parent.People)
local Round = require(script.Parent.Round)
local Feats = require(script.Parent.Feats)

local catchEvent = ReplicatedStorage.Shared.CatchEvent
local SETTINGS = GameSettings.Copycat
local MASK_SLOT = "Catch"
local RED = Color3.fromRGB(255, 30, 50) -- red is only for the Copycat

type Raise = { copycat: Player, body: Model, speed: number, glow: Highlight, ended: boolean }

local raise: Raise? = nil
local readyAt = 0
local told = ""

local Catching = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function livingHumanoid(body: Model?): Humanoid?
	local humanoid = body and body.Parent and body:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then humanoid else nil
end

local function isNear(copycat: Player, friend: Player, distance: number): boolean
	local own, other = Bodies.of(copycat), Bodies.of(friend)
	return own ~= nil and other ~= nil and livingHumanoid(own) ~= nil and livingHumanoid(other) ~= nil and Sight.between(own, other, distance)
end

-- Not the friend whose face it wears: the list would say Alex was caught while "Alex" walks around.
local function mayCatch(friend: Player, worn: Player): boolean
	return friend ~= worn and Round.groupOf(friend) == "Active" and not Round.isSafe(friend)
end

local function nearestFriend(copycat: Player): Player?
	local worn = Disguise.wornForCatch()
	local own = Bodies.of(copycat)
	if not worn or not own then
		return nil
	end
	local best, bestDistance = nil, math.huge
	for _, friend in People.list() do
		if mayCatch(friend, worn) and isNear(copycat, friend, SETTINGS.CatchDistance) then
			local distance = ((Bodies.of(friend) :: Model):GetPivot().Position - own:GetPivot().Position).Magnitude
			if distance < bestDistance then
				best, bestDistance = friend, distance
			end
		end
	end
	return best
end

local function lower(current: Raise)
	if current.ended then
		return
	end
	current.ended = true
	raise = nil
	Wardrobe.removePieces(current.body, MASK_SLOT)
	current.glow:Destroy()
	local humanoid = current.body:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = current.speed
	end
end

-- The disguise flickers for a moment after a catch.
local function flickerDisguise(body: Model)
	for _ = 1, 4 do
		local glow = Instance.new("Highlight")
		glow.Name = "CatchFlicker"
		glow.DepthMode = Enum.HighlightDepthMode.Occluded -- never visible through walls
		glow.FillColor = Color3.new(1, 1, 1)
		glow.FillTransparency = 0.25
		glow.Parent = body
		task.wait(0.1)
		glow:Destroy()
		task.wait(0.12)
	end
end

local function start(copycat: Player)
	local friend = nearestFriend(copycat)
	local body = Bodies.of(copycat)
	local humanoid = livingHumanoid(body)
	if raise or now() < readyAt or not friend or not body or not humanoid then
		return
	end
	local glow = Instance.new("Highlight")
	glow.Name = "CatchGlow"
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.FillTransparency = 0.75
	glow.FillColor = RED
	glow.OutlineColor = RED
	glow.Parent = body
	local current: Raise = { copycat = copycat, body = body, speed = humanoid.WalkSpeed, glow = glow, ended = false }
	raise = current
	Wardrobe.addPieces(body, MASK_SLOT, "white_mask")
	humanoid.WalkSpeed *= SETTINGS.CatchSpeed
	local endsAt = now() + SETTINGS.CatchTime
	readyAt = endsAt + SETTINGS.CatchMissWait -- becomes longer after a catch
	People.send(catchEvent, copycat, "Raised", friend.DisplayName, endsAt)
	People.send(catchEvent, friend, "Danger", endsAt)

	local worn: Player? = nil
	while now() < endsAt do
		task.wait()
		worn = Disguise.wornForCatch()
		if current.ended or not worn or Bodies.of(copycat) ~= body or not livingHumanoid(body) then
			lower(current)
			return
		end
	end
	lower(current)
	if worn and mayCatch(friend, worn) and isNear(copycat, friend, SETTINGS.CatchReach) and Round.catch(friend) then
		readyAt = now() + SETTINGS.CatchCooldown
		Feats.report("Catch", copycat)
		for _, player in People.list() do
			if Round.groupOf(player) then
				-- The list shows this to everyone anyway. Where it happened stays secret.
				People.send(catchEvent, player, "Caught", friend.DisplayName, player == friend)
			end
		end
		task.spawn(flickerDisguise, body)
		Echoes.make(friend)
	elseif People.isHere(copycat) then
		People.send(catchEvent, copycat, "Missed", friend.DisplayName)
	end
end

-- Lowers the mask without a catch, for example when a Memory Check begins.
function Catching.cancel()
	if raise then
		lower(raise)
	end
end

-- Only the Copycat hears whom it could catch. An Echo's decoy is never offered.
local function tellCopycat()
	local copycat = Round.copycat()
	if not copycat or not People.isHere(copycat) then
		told = ""
		return
	end
	local friend = if raise then nil else nearestFriend(copycat)
	local name = if friend then friend.DisplayName else ""
	local state = `{name} {readyAt} {copycat.Name}`
	if state ~= told then
		told = state
		People.send(catchEvent, copycat, "Target", if friend then name else nil, readyAt)
	end
end

function Catching.Start()
	People.listen(catchEvent, function(player)
		if player == Round.copycat() then
			start(player)
		end
	end)
	Round.onPhase(function(phase)
		if phase == "Roles" then
			readyAt, told = 0, ""
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			tellCopycat()
		end
	end)
end

return Catching
