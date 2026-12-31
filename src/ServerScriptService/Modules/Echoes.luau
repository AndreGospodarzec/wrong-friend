--!strict
-- Echoes: what a caught friend can still do. An Echo is a pale figure with the white mask.
--   Decoy: look like anyone who is still playing, for a few seconds
--   Flicker: dim the shop it stands in
-- An Echo distracts and deceives. It can't catch, mark, check, do jobs or escape, because those
-- modules only accept the groups Active and Copycat. It is never told who the Copycat is.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local Bodies = require(script.Parent.Bodies)
local Disguise = require(script.Parent.Disguise)
local People = require(script.Parent.People)
local Round = require(script.Parent.Round)
local Feats = require(script.Parent.Feats)
local Inventory = require(script.Parent.Inventory)
local Twists = require(script.Parent.Twists)

local echoEvent = ReplicatedStorage.Shared.EchoEvent
local roleGiven = ReplicatedStorage.Shared.RoleGiven
local SETTINGS = GameSettings.Echoes
local PALE = Color3.fromRGB(214, 214, 240)
local MASK_SLOT = "Echo" -- the body has a folder WornEcho while it looks like an Echo

type State = "Ready" | "Changing" | "Decoy" | "Ending" | "Cooldown"
type Echo = {
	state: State,
	endsAt: number,
	target: Player?,
	ownLook: HumanoidDescription,
	flickerAt: number, -- when it may flicker again
	fooled: number,
	held: boolean, -- in the spotlight of a Memory Check
	popped: boolean,
	told: string,
}

local echoes: { [Player]: Echo } = {}
local dimUntil: { [string]: number } = {}
local paleLook = Instance.new("HumanoidDescription")
for _, part in { "HeadColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor", "TorsoColor" } do
	(paleLook :: any)[part] = PALE
end

local Echoes = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function isPlaying(): boolean
	local phase = Round.phaseName()
	return phase == "Main" or phase == "LightsOut"
end

local function livingBody(player: Player): Model?
	local body = Bodies.of(player)
	local humanoid = body and body.Parent and body:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then body else nil
end

-- Anyone who is still playing. The Copycat is one of them: leaving it out would tell Echoes who it is.
local function isLiving(player: Player): boolean
	local group = Round.groupOf(player)
	return People.isHere(player) and (group == "Active" or group == "Copycat")
end

local function decoysNow(): number
	local count = 0
	for _, echo in echoes do
		if echo.state == "Changing" or echo.state == "Decoy" then
			count += 1
		end
	end
	return count
end

local function limit(): number
	local normal = if Round.startingPlayers() <= SETTINGS.SmallGameMax then SETTINGS.DecoysSmallGame else SETTINGS.DecoysLargeGame
	return normal + Twists.value("Echoes", "ExtraDecoys")
end

local function setState(echo: Echo, state: State, duration: number)
	echo.state = state
	echo.endsAt = now() + duration
end

-- Tells every Echo what its screen needs, but only when something changed.
local function tellEchoes()
	local faces = {}
	local key = {}
	for _, player in People.list() do
		if isLiving(player) then
			table.insert(faces, { player = player, name = player.DisplayName })
			table.insert(key, player.DisplayName)
		end
	end
	table.sort(faces, function(a, b)
		return a.name:lower() < b.name:lower()
	end)
	local full = decoysNow() >= limit()
	for player, echo in echoes do
		local wearing = if echo.target then echo.target.DisplayName else ""
		local told = table.concat({ echo.state, echo.endsAt // 0.5, echo.flickerAt, echo.fooled, tostring(full), wearing, table.concat(key, ",") }, " ")
		if told ~= echo.told and People.isHere(player) then
			echo.told = told
			People.send(echoEvent, player, "State", {
				faces = faces,
				state = echo.state,
				endsAt = echo.endsAt,
				wearing = wearing,
				full = full,
				flickerAt = echo.flickerAt,
				fooled = echo.fooled,
			})
		end
	end
end

local function becomePale(player: Player, body: Model)
	Disguise.wear(body, paleLook, `Echo of {player.DisplayName}`)
	Wardrobe.addPieces(body, MASK_SLOT, "white_mask")
end

local function puff(body: Model)
	local root = body:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Puff"
	emitter.Rate = 110
	emitter.Color = ColorSequence.new(PALE, Color3.fromRGB(150, 95, 255))
	emitter.LightEmission = 0.6
	emitter.Lifetime = NumberRange.new(0.5, 1)
	emitter.Speed = NumberRange.new(6, 12)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.7, 0)
	emitter.Parent = root
	task.delay(0.25, function()
		emitter.Enabled = false
	end)
	task.delay(1.4, emitter.Destroy, emitter)
end

-- The effect of being caught that this player bought. It belongs to the person who is caught, and
-- everyone near sees who that is anyway, so it says nothing about the Copycat.
local CAUGHT_LOOKS: { [string]: { [string]: any } } = {
	bubble_burst = {
		Color = ColorSequence.new(Color3.fromRGB(110, 225, 255), Color3.new(1, 1, 1)),
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(3, 9), Acceleration = Vector3.new(0, 7, 0),
		Size = NumberSequence.new(0.5, 1.3), Transparency = NumberSequence.new(0.1, 1),
	},
	glitch_out = {
		Color = ColorSequence.new(Color3.fromRGB(255, 90, 205), Color3.fromRGB(80, 230, 255)),
		Lifetime = NumberRange.new(0.25, 0.7), Speed = NumberRange.new(16, 30), Drag = 7,
		Size = NumberSequence.new(0.9, 0.2), Rotation = NumberRange.new(0, 90), Squash = NumberSequence.new(-1.4, 0.6),
	},
}

local function caughtEffect(player: Player, body: Model)
	local look = CAUGHT_LOOKS[Inventory.wornBy(player, "Caught") or ""]
	local root = body:FindFirstChild("HumanoidRootPart")
	if not look or not root then
		return
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "CaughtEffect"
	emitter.Rate = 70
	emitter.LightEmission = 1
	emitter.SpreadAngle = Vector2.new(180, 180)
	for name, value in look do
		(emitter :: any)[name] = value
	end
	emitter.Parent = root
	task.delay(0.6, function()
		emitter.Enabled = false
	end)
	task.delay(3, emitter.Destroy, emitter)
end

-- A decoy fooled someone. Only the Echo hears about it, and not who it was.
function Echoes.fooled(player: Player, how: string)
	local echo = echoes[player]
	if echo then
		echo.fooled += 1
		Feats.report("Fool", player)
		People.send(echoEvent, player, "Fooled", how)
	end
end

local function crowdAt(body: Model): boolean
	local count = 0
	for _, player in People.list() do
		local other = if isLiving(player) then livingBody(player) else nil
		if other and (other:GetPivot().Position - body:GetPivot().Position).Magnitude <= SETTINGS.CrowdDistance then
			count += 1
		end
	end
	return count >= SETTINGS.CrowdSize
end

local function runDecoy(player: Player, echo: Echo, body: Model, target: Player, look: HumanoidDescription)
	local function isValid(): boolean
		return echoes[player] == echo and isPlaying() and livingBody(player) == body and isLiving(target) and not echo.popped
	end
	echo.popped = false
	echo.target = target
	setState(echo, "Changing", GameSettings.Copycat.ChangeTime)
	Disguise.showEffect(body, true)
	while isValid() and now() < echo.endsAt do
		task.wait()
	end
	if isValid() then
		Wardrobe.removePieces(body, MASK_SLOT)
		Disguise.wear(body, look, target.DisplayName)
	end
	if isValid() then
		Disguise.showEffect(body, false)
		setState(echo, "Decoy", SETTINGS.DecoyTime)
		local hadCrowd = false
		while isValid() and now() < echo.endsAt do
			local elapsed = task.wait()
			if echo.held then
				echo.endsAt += elapsed -- the clock stands still in the spotlight
			end
			if not hadCrowd and crowdAt(body) then
				hadCrowd = true
				Echoes.fooled(player, "Crowd")
			end
		end
	end
	if echoes[player] ~= echo then
		return -- the round is over, and stopAll has already given the own look back
	end
	setState(echo, "Ending", 0)
	if livingBody(player) == body then
		Disguise.showEffect(body, true)
		puff(body)
		becomePale(player, body)
		if echoes[player] ~= echo then
			Wardrobe.removePieces(body, MASK_SLOT)
			Disguise.wear(body, echo.ownLook, player.DisplayName)
		end
		Disguise.showEffect(body, false)
	end
	echo.target = nil
	setState(echo, "Cooldown", Twists.value("Echoes", "DecoyCooldown"))
end

local function flicker(player: Player, echo: Echo, areaOf: (Vector3) -> string)
	local body = livingBody(player)
	if not body or now() < echo.flickerAt then
		return
	end
	local area = areaOf(body:GetPivot().Position)
	if not workspace.Mall.Rooms:FindFirstChild(area) then
		People.send(echoEvent, player, "Refused", "Stand in a shop to dim it")
		return
	end
	if now() < (dimUntil[area] or 0) then
		return
	end
	dimUntil[area] = now() + SETTINGS.FlickerTime + 0.5
	echo.flickerAt = now() + SETTINGS.FlickerCooldown
	-- Nobody is told which Echo did it.
	for _, other in People.list() do
		if Round.groupOf(other) then
			People.send(echoEvent, other, "Dim", area)
		end
	end
end

local function onRequest(player: Player, what: any, target: any)
	local echo = echoes[player]
	if not echo or not isPlaying() or echo.held then
		return
	end
	if what == "Flicker" then
		flicker(player, echo, (require :: any)(script.Parent.Sightings).areaOf)
	elseif what == "Decoy" and echo.state == "Ready" then
		if not People.isPerson(target) or not isLiving(target) then
			return
		end
		local body, look = livingBody(player), Disguise.lookOf(target)
		if not body or not look then
			return
		end
		if decoysNow() >= limit() then
			People.send(echoEvent, player, "Refused", "Another Echo is a decoy right now")
			return
		end
		task.spawn(runDecoy, player, echo, body, target, look)
	end
end

local function stopAll()
	local old = echoes
	echoes, dimUntil = {}, {}
	for player, echo in old do
		if People.isHere(player) then
			People.send(echoEvent, player, "State", nil)
			local body = livingBody(player)
			-- While ending, runDecoy itself gives the own look back.
			if body and echo.state ~= "Ending" then
				task.spawn(function()
					Wardrobe.removePieces(body, MASK_SLOT)
					Disguise.wear(body, echo.ownLook, player.DisplayName)
					Disguise.showEffect(body, false)
				end)
			end
		end
	end
end

-- Turns a friend who has just been caught into an Echo.
function Echoes.make(player: Player)
	local echo: Echo = {
		state = "Ending",
		endsAt = 0,
		target = nil,
		ownLook = Disguise.lookOf(player) or Bodies.lookOf(player),
		flickerAt = 0,
		fooled = 0,
		held = false,
		popped = false,
		told = "",
	}
	echoes[player] = echo
	People.send(roleGiven, player, "Echo")
	local body = livingBody(player)
	if body then
		Bodies.setPose(player, "Caught")
		task.delay(1.4, function()
			if body:GetAttribute("Pose") == "Caught" then
				body:SetAttribute("Pose", nil)
			end
		end)
		Disguise.showEffect(body, true)
		puff(body)
		caughtEffect(player, body)
		becomePale(player, body)
		if echoes[player] ~= echo then -- the round ended meanwhile
			Wardrobe.removePieces(body, MASK_SLOT)
			Disguise.wear(body, echo.ownLook, player.DisplayName)
		end
		Disguise.showEffect(body, false)
	end
	setState(echo, "Ready", 0)
end

-- Whom any player's body looks like right now, for marks and Checks.
-- An Echo that is no decoy looks like nobody who is still playing, so it returns the Echo itself.
function Echoes.looksLike(player: Player): Player?
	local echo = echoes[player]
	if not echo then
		return Disguise.looksLike(player)
	end
	if echo.state == "Decoy" then
		return echo.target
	end
	return if echo.state == "Ready" or echo.state == "Cooldown" then player else nil
end

function Echoes.isDecoy(player: Player): boolean
	local echo = echoes[player]
	return echo ~= nil and echo.state == "Decoy"
end

function Echoes.setHeld(player: Player, isHeld: boolean)
	local echo = echoes[player]
	if echo then
		echo.held = isHeld
	end
end

-- Ends a decoy at once, after a Memory Check.
function Echoes.pop(player: Player)
	local echo = echoes[player]
	if echo then
		echo.popped = true
	end
end

function Echoes.Start()
	People.listen(echoEvent, onRequest)
	Bodies.onGiven(function(player)
		local echo = echoes[player]
		local body = livingBody(player)
		if echo and body then
			becomePale(player, body) -- an Echo that fell out of the mall comes back as an Echo
		end
	end)
	People.onRemoving(function(player)
		echoes[player] = nil
	end)
	Round.onPhase(function(phase)
		if phase ~= "Main" and phase ~= "LightsOut" then
			stopAll()
		end
	end)
	RunService.Heartbeat:Connect(function()
		for _, echo in echoes do
			if echo.state == "Cooldown" and now() >= echo.endsAt then
				setState(echo, "Ready", 0)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			tellEchoes()
		end
	end)
end

return Echoes
