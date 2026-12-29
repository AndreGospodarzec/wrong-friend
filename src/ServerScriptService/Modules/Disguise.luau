--!strict
-- Disguise: the Copycat studies friends, wears their look and loses it again.
-- Everything is decided here on the server. Only the Copycat's own device gets status messages.
--
-- A disguise goes through these states:
--   Ready -> Changing -> Disguised -> ChangingBack -> Cooldown -> Ready
-- If the copied friend escapes or leaves, Fading takes the place of ChangingBack.
-- A failed Memory Check leads to Cracked (a red shadow without a name) and then to Cooldown.
-- "Applying" is the short moment in which Roblox swaps the look.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local Sight = require(ReplicatedStorage.Shared.Sight)
local Bodies = require(script.Parent.Bodies)
local Notes = require(script.Parent.Notes)
local People = require(script.Parent.People)
local Round = require(script.Parent.Round)

local disguiseEvent = ReplicatedStorage.Shared.DisguiseEvent
local SETTINGS = GameSettings.Copycat
local STEP = 0.1
local EFFECT_NAME = "ChangeEffect"
local SHADOW_NAME = "ShadowEffect"
local RED = Color3.fromRGB(255, 30, 50) -- red is only for the Copycat

type State = "Ready" | "Changing" | "Applying" | "Disguised" | "ChangingBack" | "Fading" | "Cracked" | "Cooldown"
type Session = {
	copycat: Player,
	studied: { [Player]: number }, -- seconds
	looks: { [Player]: HumanoidDescription }, -- saved early, so changing doesn't have to load anything
	state: State,
	endsAt: number,
	target: Player?,
	body: Model?, -- the body that is changing or disguised
	ended: boolean,
}

local session: Session? = nil -- exists only while copying is allowed
local held = false -- in the spotlight of a Memory Check

local Disguise = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function livingHumanoid(body: Model?): Humanoid?
	local humanoid = body and body.Parent and body:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then humanoid else nil
end

-- What the Copycat's screen needs. Sent to nobody else.
local function sendStatus(current: Session)
	if not People.isHere(current.copycat) then
		return
	end
	local faces = {}
	for _, player in People.list() do
		if Round.groupOf(player) == "Active" then
			table.insert(faces, {
				player = player,
				name = player.DisplayName,
				studied = math.min(1, (current.studied[player] or 0) / SETTINGS.StudyTime),
				notes = Notes.watchedText(player),
			})
		end
	end
	People.send(disguiseEvent, current.copycat, {
		faces = faces,
		state = current.state,
		endsAt = current.endsAt,
		wearing = if current.target then current.target.DisplayName else nil,
	})
end

local function setState(current: Session, state: State, duration: number)
	current.state = state
	current.endsAt = now() + duration
	if state == "Ready" or state == "Cooldown" then
		current.target = nil
		current.body = nil
	end
	sendStatus(current)
end

-- White glow that anyone nearby can see. The name is hidden while the look changes.
local function showEffect(body: Model, visible: boolean)
	local effect = body:FindFirstChild(EFFECT_NAME)
	if visible and not effect then
		local glow = Instance.new("Highlight")
		glow.Name = EFFECT_NAME
		glow.DepthMode = Enum.HighlightDepthMode.Occluded -- never visible through walls
		glow.FillColor = Color3.new(1, 1, 1)
		glow.FillTransparency = 0.2
		glow.Parent = body
	elseif not visible and effect then
		effect:Destroy()
	end
	local humanoid = body:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = if visible
			then Enum.HumanoidDisplayDistanceType.None
			else Enum.HumanoidDisplayDistanceType.Viewer
	end
end

-- Changes look and name together. Yields until Roblox has swapped the look.
function Disguise.wear(body: Model, look: HumanoidDescription, name: string)
	local humanoid = livingHumanoid(body)
	if not humanoid then
		return
	end
	local ok, problem = pcall(function()
		humanoid:ApplyDescriptionAsync(look)
	end)
	if ok then
		humanoid.DisplayName = name
	else
		warn(`[Wrong Friend] Couldn't change a look: {problem}`)
	end
end

local function wearLook(current: Session, body: Model, owner: Player)
	local look = current.looks[owner]
	if look then
		Disguise.wear(body, look, owner.DisplayName)
	end
end

local function removeShadow(body: Model)
	local shadow = body:FindFirstChild(SHADOW_NAME)
	if shadow then
		shadow:Destroy()
	end
end

local function returnToOwnLook(current: Session, body: Model)
	wearLook(current, body, current.copycat)
	removeShadow(body)
	showEffect(body, false)
end

-- Swaps the look, then goes to the next state unless something ended the disguise meanwhile.
local function startApplying(current: Session, owner: Player, nextState: State, nextDuration: number)
	local body = current.body :: Model
	current.state = "Applying"
	task.spawn(function()
		wearLook(current, body, owner)
		if current.ended then
			returnToOwnLook(current, body)
		elseif current.state == "Applying" and current.body == body then
			removeShadow(body)
			showEffect(body, false)
			setState(current, nextState, nextDuration)
		end
	end)
end

local function saveLooks(current: Session)
	for _, player in People.list() do
		local ownLookIsSafe = player ~= current.copycat or current.state == "Ready"
		if Round.groupOf(player) and ownLookIsSafe and not current.looks[player] then
			local humanoid = livingHumanoid(Bodies.of(player))
			if humanoid then
				current.looks[player] = humanoid:GetAppliedDescription()
			end
		end
	end
end

local function study(current: Session, elapsed: number)
	local ownBody = Bodies.of(current.copycat)
	if not ownBody or not livingHumanoid(ownBody) then
		return
	end
	local changed = false
	for _, player in People.list() do
		local soFar = current.studied[player] or 0
		local body = Bodies.of(player)
		if Round.groupOf(player) == "Active" and soFar < SETTINGS.StudyTime and body and livingHumanoid(body) then
			if Sight.between(ownBody, body, SETTINGS.StudyDistance) then
				current.studied[player] = soFar + elapsed
				changed = true
			end
		end
	end
	if changed then
		sendStatus(current)
	end
end

local function startChanging(current: Session, state: State, duration: number)
	showEffect(current.body :: Model, true)
	setState(current, state, duration)
end

local function updateDisguise(current: Session)
	local body = current.body
	if body and (body ~= Bodies.of(current.copycat) or not livingHumanoid(body)) then
		-- The body died. The next one already has the Copycat's own look.
		setState(current, "Cooldown", SETTINGS.DisguiseCooldown)
		return
	end

	-- The clock stands still in the spotlight. Otherwise a disguise could end there by itself,
	-- and the Check would show something that no answer did.
	if held and current.state == "Disguised" then
		current.endsAt += STEP
		return
	end

	local target = current.target
	local targetIsActive = target ~= nil and Round.groupOf(target) == "Active"
	local timeIsOver = now() >= current.endsAt

	if current.state == "Changing" then
		if not targetIsActive then
			showEffect(body :: Model, false)
			setState(current, "Ready", 0)
		elseif timeIsOver then
			startApplying(current, target :: Player, "Disguised", SETTINGS.DisguiseTime)
		end
	elseif current.state == "Disguised" then
		if not targetIsActive then
			startChanging(current, "Fading", SETTINGS.FadeTime)
		elseif timeIsOver then
			startChanging(current, "ChangingBack", SETTINGS.ChangeTime)
		end
	elseif current.state == "ChangingBack" or current.state == "Fading" then
		if timeIsOver then
			startApplying(current, current.copycat, "Cooldown", SETTINGS.DisguiseCooldown)
		end
	elseif current.state == "Cooldown" and timeIsOver then
		setState(current, "Ready", 0)
	end
end

local function endSession(current: Session)
	current.ended = true
	session = nil
	-- While applying, startApplying itself returns to the own look.
	if current.body and current.state ~= "Applying" then
		task.spawn(returnToOwnLook, current, current.body)
	end
	if People.isHere(current.copycat) then
		People.send(disguiseEvent, current.copycat, nil)
	end
end

local function step(elapsed: number)
	local phase = Round.phaseName()
	local copycat = Round.copycat()
	local allowed = copycat ~= nil and People.isHere(copycat) and (phase == "Main" or phase == "LightsOut")

	if session and not (allowed and session.copycat == copycat) then
		endSession(session)
	end
	if allowed and not session then
		session = {
			copycat = copycat :: Player,
			studied = {},
			looks = {},
			state = "Ready",
			endsAt = 0,
			target = nil,
			body = nil,
			ended = false,
		} :: Session
		sendStatus(session :: Session)
	end
	if session then
		saveLooks(session)
		study(session, elapsed)
		updateDisguise(session)
	end
end

-- The Copycat asks for a face, or for nothing to drop the current one.
local function onRequest(player: Player, target: any)
	local current = session
	if not current or player ~= current.copycat then
		return
	end
	if target == nil then
		if current.state == "Disguised" and not held then
			startChanging(current, "ChangingBack", SETTINGS.ChangeTime)
		end
		return
	end
	local body = Bodies.of(player)
	if
		People.isPerson(target)
		and current.state == "Ready"
		and not held
		and Round.groupOf(target) == "Active"
		and (current.studied[target] or 0) >= SETTINGS.StudyTime
		and current.looks[target]
		and current.looks[player]
		and livingHumanoid(body)
	then
		current.target = target
		current.body = body
		startChanging(current, "Changing", SETTINGS.ChangeTime)
	end
end

-- Whom this player's body looks like right now. nil while a look is changing and the name is hidden.
function Disguise.looksLike(player: Player): Player?
	local current = session
	if not current or current.copycat ~= player or not current.target then
		return player
	end
	return if current.state == "Disguised" then current.target else nil
end

-- An Echo's decoy changes with exactly the same glow, so a change alone proves nothing.
Disguise.showEffect = showEffect

-- How this player really looks, for as long as copying is allowed.
function Disguise.lookOf(player: Player): HumanoidDescription?
	return if session then session.looks[player] else nil
end

-- Whom the Copycat is wearing, if it may raise its mask now.
function Disguise.wornForCatch(): Player?
	local current = session
	return if current and current.state == "Disguised" and not held then current.target else nil
end

-- While held, the disguise neither runs out nor changes.
function Disguise.setHeld(isHeld: boolean)
	held = isHeld
	if session then
		sendStatus(session)
	end
end

-- The mask cracks: a red shadow without a name.
function Disguise.crack()
	local current = session
	local body = current and current.body
	if not current or not body then
		return
	end
	local shadow = Instance.new("Highlight")
	shadow.Name = SHADOW_NAME
	shadow.DepthMode = Enum.HighlightDepthMode.Occluded -- never visible through walls
	shadow.FillColor = RED
	shadow.FillTransparency = 0
	shadow.OutlineColor = Color3.fromRGB(60, 0, 10)
	shadow.Parent = body
	local humanoid = body:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	setState(current, "Cracked", 0)
end

-- After a chase: the Copycat's own look again, and no copying for a while.
function Disguise.recover()
	local current = session
	if current and current.state == "Cracked" then
		startApplying(current, current.copycat, "Cooldown", GameSettings.Chase.NoCopyAfter)
	end
end

function Disguise.Start()
	People.listen(disguiseEvent, onRequest)
	task.spawn(function()
		while true do
			step(task.wait(STEP))
		end
	end)
end

return Disguise
