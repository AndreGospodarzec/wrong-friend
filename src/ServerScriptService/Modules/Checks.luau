--!strict
-- Checks: the Memory Check. Someone who finished two jobs tests a suspect, who gets two questions
-- about the person they look like. A real player always passes (rule C). A Copycat with a wrong or
-- missing answer loses the mask, and the chase begins.
--
-- What each device is told:
--   the suspect: the questions, the possible answers, and after each answer whether it was right
--   the checker: only the name they picked themselves
--   everyone: that a Check is running, on which name, and after the full time "passed" or "cracked"
-- An Echo's decoy gets no questions. It pops after the full time, and the Check is used up.
-- Nobody is told who the checker is, whether the name was right, or that "passed" came from a fake.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local Sight = require(ReplicatedStorage.Shared.Sight)
local Bodies = require(script.Parent.Bodies)
local Catching = require(script.Parent.Catching)
local Chase = require(script.Parent.Chase)
local Disguise = require(script.Parent.Disguise)
local Echoes = require(script.Parent.Echoes)
local Jobs = require(script.Parent.Jobs)
local Notes = require(script.Parent.Notes)
local People = require(script.Parent.People)
local Round = require(script.Parent.Round)
local Sightings = require(script.Parent.Sightings)
local Feats = require(script.Parent.Feats)
local Twists = require(script.Parent.Twists)
local Questions = require(script.Questions)

local checkEvent = ReplicatedStorage.Shared.CheckEvent
local roundState = ReplicatedStorage.Shared.RoundState
local SETTINGS = GameSettings.Checks

local CYAN = Color3.fromRGB(80, 230, 255)
local GREEN = Color3.fromRGB(90, 235, 150)
local RED = Color3.fromRGB(255, 30, 50)

type Check = {
	checker: Player, -- never told to anyone
	suspect: Player,
	shown: Player, -- whom the suspect looks like
	named: Player?, -- nil means "I don't know"
	body: Model,
	isDecoy: boolean, -- the suspect is an Echo
	questions: { Questions.Question },
	right: { [number]: boolean }, -- the answers given so far
	endsAt: number,
}
-- Checks earned and spent this round. Jobs are only counted in the module Jobs.
type Wallet = { earned: number, spent: number, told: string }

local random = Random.new()
local wallets: { [Player]: Wallet } = {}
local asked: { [Player]: { [string]: boolean } } = {} -- which questions there have been about someone
local running: Check? = nil
local busy = false -- a Check or its chase is going on
local waitUntil = 0 -- the whole group waits between Checks

local Checks = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function isPlaying(): boolean
	local phase = Round.phaseName()
	return phase == "Main" or phase == "LightsOut"
end

local function mayCheck(player: Player): boolean
	local group = Round.groupOf(player)
	return People.isHere(player) and isPlaying() and (group == "Active" or group == "Copycat")
end

local function livingHumanoid(body: Model?): Humanoid?
	local humanoid = body and body.Parent and body:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then humanoid else nil
end

local function heldBy(player: Player): number
	local wallet = wallets[player]
	if not wallet or not mayCheck(player) then
		return 0
	end
	-- Someone with four jobs gets the second Check after using the first.
	return math.min(SETTINGS.MaxHeld, wallet.earned - wallet.spent)
end

local function tellEveryone(...: any)
	for _, player in People.list() do
		if Round.groupOf(player) then
			People.send(checkEvent, player, ...)
		end
	end
end

local function ownerOf(body: any): Player?
	for _, player in People.list() do
		if Bodies.of(player) == body then
			return player
		end
	end
	return nil
end

-- Returns who can be tested through this body, or a reason that may be shown to the checker.
-- The reason never depends on whether the suspect is real.
local function findSuspect(checker: Player, body: any, distance: number): (Player?, Player?, string?)
	if heldBy(checker) < 1 then
		return nil, nil, "Finish more jobs to earn a Memory Check"
	elseif busy then
		return nil, nil, "Another Memory Check is running"
	elseif now() < waitUntil then
		return nil, nil, `Wait {math.ceil(waitUntil - now())} s for the next Memory Check`
	elseif now() >= roundState:GetAttribute("EndsAt") then
		return nil, nil, "Time is up"
	end
	local ownBody = Bodies.of(checker)
	local suspect = if typeof(body) == "Instance" then ownerOf(body) else nil
	if not suspect or suspect == checker or not livingHumanoid(ownBody) or not livingHumanoid(body) then
		return nil, nil, "You can't check them right now"
	end
	if not Sight.between(ownBody :: Model, body, distance) then
		return nil, nil, "They are too far away"
	end
	local shown = Echoes.looksLike(suspect)
	local group = shown and Round.groupOf(shown)
	if not shown or not (group == "Active" or group == "Copycat") then
		return nil, nil, "You can't check them right now"
	end
	return suspect, shown, nil
end

-- Everyone who could be under the mask: not caught, escaped or gone, not you, and not the name you see.
local function choicesFor(checker: Player, shown: Player): { Player }
	local choices = {}
	for _, player in People.list() do
		local group = Round.groupOf(player)
		if player ~= checker and player ~= shown and (group == "Active" or group == "Copycat") then
			table.insert(choices, player)
		end
	end
	table.sort(choices, function(a, b)
		return a.DisplayName:lower() < b.DisplayName:lower()
	end)
	return choices
end

-- The light round the suspect, for everyone to see.
local function addLight(body: Model): Model
	local position = body:GetPivot().Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Mall }
	local floor = workspace:Raycast(position, Vector3.new(0, -30, 0), params)
	local ground = if floor then floor.Position else position - Vector3.new(0, 3, 0)

	local light = Instance.new("Model")
	light.Name = "CheckLight"
	for _, shape in { { "Ring", 0.15, 9, 0.35 }, { "Beam", 14, 8, 0.86 } } do
		local part = Instance.new("Part")
		part.Name = shape[1] :: string
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(shape[2] :: number, shape[3] :: number, shape[3] :: number)
		part.CFrame = CFrame.new(ground + Vector3.new(0, (shape[2] :: number) / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = CYAN
		part.Transparency = shape[4] :: number
		part.Parent = light
	end
	light.Parent = workspace
	return light
end

local function removeLight(light: Model, color: Color3)
	for _, part in light:GetChildren() do
		(part :: BasePart).Color = color
		TweenService:Create(part, TweenInfo.new(1.4), { Transparency = 1 }):Play()
	end
	task.delay(1.5, light.Destroy, light)
end

-- Keeps the suspect in place and safe. Returns the function that lets go again.
local function hold(check: Check): () -> ()
	local suspect = check.suspect
	local isCopycat = suspect == Round.copycat()
	if isCopycat then
		Catching.cancel() -- first, because a raised mask also changes the speed
	end
	local humanoid = check.body:FindFirstChildOfClass("Humanoid") :: Humanoid
	local speed, height, power = humanoid.WalkSpeed, humanoid.JumpHeight, humanoid.JumpPower
	humanoid.WalkSpeed, humanoid.JumpHeight, humanoid.JumpPower = 0, 0, 0
	Round.setSafe(suspect, true)
	Jobs.setBlocked(suspect, true)
	Echoes.setHeld(suspect, true)
	Bodies.setPose(suspect, "Think")
	if isCopycat then
		Disguise.setHeld(true)
	end
	return function()
		humanoid.WalkSpeed, humanoid.JumpHeight, humanoid.JumpPower = speed, height, power
		Round.setSafe(suspect, false)
		Jobs.setBlocked(suspect, false)
		Echoes.setHeld(suspect, false)
		Bodies.setPose(suspect, nil)
		if isCopycat then
			Disguise.setHeld(false)
		end
	end
end

-- What the suspect may see while answering. Real players see all their own notes.
-- A fake sees only the notes it really watched. It isn't told which ones are missing.
local function helpFor(suspect: Player, shown: Player): string
	if suspect ~= shown then
		return Notes.watchedText(shown)
	end
	local values = {}
	for _, note in Notes.of(shown) do
		table.insert(values, note.value)
	end
	local places = {}
	for _, place in Sightings.placesOf(shown) do
		table.insert(places, place.area)
	end
	local text = table.concat(values, ", ")
	return if #places > 0 then `{text}. On the list: {table.concat(places, ", before that ")}` else text
end

local function sendQuestion(check: Check)
	local index = #check.right + 1
	local question = check.questions[index]
	if question then
		-- The right answer stays here. Only the text and the possible answers are sent.
		People.send(checkEvent, check.suspect, "Question", index, #check.questions, question.Text, question.Options)
	end
end

local function run(check: Check)
	busy, running = true, check
	Round.setFinishing(true)
	local letGo = hold(check)
	local light = addLight(check.body)
	local name = check.shown.DisplayName
	for _, player in People.list() do
		if player ~= check.suspect and Round.groupOf(player) then
			People.send(checkEvent, player, "Began", name, check.endsAt)
		end
	end
	if check.isDecoy then
		People.send(checkEvent, check.suspect, "DecoyTested", name, check.endsAt)
	else
		People.send(checkEvent, check.suspect, "Tested", name, check.endsAt, helpFor(check.suspect, check.shown))
		sendQuestion(check)
	end

	-- Always the full time, so the length says nothing about the answers.
	local finished = true
	while now() < check.endsAt do
		task.wait()
		if not isPlaying() or not People.isHere(check.suspect) or Bodies.of(check.suspect) ~= check.body or not livingHumanoid(check.body) then
			finished = false
			break
		end
	end
	running = nil
	letGo()

	local allRight = true
	for index = 1, #check.questions do
		allRight = allRight and check.right[index] == true
	end
	local cracked = finished and not check.isDecoy and check.suspect ~= check.shown and not allRight
	removeLight(light, if cracked then RED elseif finished then GREEN else CYAN)
	if cracked then
		local rightName = check.named == check.suspect
		tellEveryone("Cracked")
		Feats.report("Cracked", check.suspect)
		if rightName then
			Feats.report("RightName", check.checker)
		end
		local gotAway = Chase.run(check.suspect, if rightName then GameSettings.Chase.RightNameTime else GameSettings.Chase.OtherwiseTime)
		if gotAway and isPlaying() then
			tellEveryone("GotAway")
		end
	elseif finished and check.isDecoy then
		Echoes.pop(check.suspect)
		Echoes.fooled(check.suspect, "Check")
		tellEveryone("Popped", name)
	elseif finished then
		tellEveryone("Passed", name)
	else
		tellEveryone("Stopped")
	end
	waitUntil = now() + SETTINGS.GroupCooldown
	busy = false
	Round.setFinishing(false)
	if isPlaying() then
		tellEveryone("Wait", waitUntil)
	end
	return finished
end

local function start(checker: Player, body: any, choice: any)
	local suspect, shown, reason = findSuspect(checker, body, SETTINGS.NamingDistance)
	if not suspect or not shown then
		People.send(checkEvent, checker, "Refused", reason)
		return
	end
	-- false means "I don't know". Anything else must be one of the names on offer.
	if choice ~= false and not table.find(choicesFor(checker, shown), choice) then
		People.send(checkEvent, checker, "Refused", "That name isn't possible any more")
		return
	end
	asked[shown] = asked[shown] or {}
	local area = Sightings.areaOf((body :: Model):GetPivot().Position)
	local isDecoy = Echoes.isDecoy(suspect)
	local questions = if isDecoy then {} else Questions.make(shown, area, asked[shown], random)
	local wallet = wallets[checker]
	wallet.spent += 1
	local finished = run({
		checker = checker,
		suspect = suspect,
		shown = shown,
		named = if choice then choice else nil,
		body = body,
		isDecoy = isDecoy,
		questions = questions,
		right = {},
		endsAt = now() + SETTINGS.Duration,
	})
	if not finished and wallets[checker] == wallet then
		wallet.spent -= 1 -- the suspect left or fell out of the round, so the Check comes back
	end
end

local function answer(player: Player, index: any, option: any)
	local check = running
	if not check or player ~= check.suspect or index ~= #check.right + 1 or type(option) ~= "number" then
		return
	end
	local question = check.questions[index]
	if not question or not question.Options[option] then
		return
	end
	check.right[index] = option == question.Right
	People.send(checkEvent, player, "Answered", index, check.right[index])
	sendQuestion(check)
end

local function onRequest(player: Player, what: any, a: any, b: any)
	if not mayCheck(player) then
		return
	end
	if what == "Open" then
		local suspect, shown, reason = findSuspect(player, a, SETTINGS.Distance + 2)
		if not suspect or not shown then
			People.send(checkEvent, player, "Refused", reason)
			return
		end
		People.send(checkEvent, player, "Names", a, shown.DisplayName, choicesFor(player, shown))
	elseif what == "Start" then
		start(player, a, b)
	elseif what == "Answer" then
		answer(player, a, b)
	end
end

-- Tells each player what they hold, but only when it changed.
local function updateWallets()
	for player, wallet in wallets do
		if not People.isHere(player) then
			wallets[player] = nil
			continue
		end
		local held = heldBy(player)
		local done = Jobs.finishedBy(player)
		local toEarn = Twists.value("Checks", "JobsToEarn")
		local jobsLeft = toEarn - done % toEarn
		local canEarn = Round.phaseName() == "Main" and mayCheck(player) and done + jobsLeft <= Jobs.count
		local state = `{held} {jobsLeft} {canEarn}`
		if state ~= wallet.told then
			wallet.told = state
			People.send(checkEvent, player, "Wallet", held, if canEarn then jobsLeft else nil)
		end
	end
end

function Checks.Start()
	People.listen(checkEvent, onRequest)
	Jobs.onFinished(function(player, total)
		local wallet = wallets[player]
		if wallet and total % Twists.value("Checks", "JobsToEarn") == 0 then
			wallet.earned += 1
		end
	end)
	Round.onPhase(function(phase)
		if phase == "Roles" then
			wallets, asked, waitUntil = {}, {}, 0
			busy, running = false, nil -- only matters if a Check broke off with an error
			for _, player in People.list() do
				if Round.groupOf(player) then
					wallets[player] = { earned = 0, spent = 0, told = "" }
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			updateWallets()
		end
	end)
end

return Checks
