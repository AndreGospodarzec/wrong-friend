--!strict
-- Bots: simple test players, so one person in Studio can play a whole round. Never in a published game.
--
-- They play fair. A bot knows only what a player could know: the people it can see, the names above
-- their heads, and the messages its own device would get. It acts through People.ask, so every rule
-- that stops a player also stops a bot. They are simple on purpose: they prove that a round works,
-- not that it is fun.

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local JobList = require(ReplicatedStorage.Shared.JobList)
local Sight = require(ReplicatedStorage.Shared.Sight)
local Bodies = require(script.Parent.Bodies)
local People = require(script.Parent.People)

local Shared = ReplicatedStorage.Shared
local roundState = Shared.RoundState
local NAMES = { "Bot Ava", "Bot Ben", "Bot Cleo", "Bot Dan", "Bot Eli", "Bot Finn", "Bot Gia", "Bot Hugo", "Bot Ivy" }
local SKINS = { "f2c9a0", "8d5a3b", "e0a878", "5c3a28", "ffdcc0", "b97a50", "dcb08c", "704a34", "f0c8b0" }
local SHIRTS = { "e64e9b", "3d8bff", "f2b01e", "43b05c", "9a5cff", "ff7a2f", "22b8b0", "7d8698", "c03a4c" }
local TROUSERS = { "2a2f45", "5a4632", "39424f", "1f3b2c", "3a2a55", "46505e", "21364d", "2d2d2d", "4b3a3a" }
local SEE_DISTANCE = 60

type Seen = { body: Model, name: string?, position: Vector3 }
type Memory = { position: Vector3, at: number }
type Bot = {
	person: Player,
	role: string,
	visible: { Seen },
	memory: { [string]: Memory }, -- where each name was last seen
	suspect: { name: string, body: Model, at: number }?,
	shadow: { body: Model, at: number }?, -- the red shadow of a chase
	danger: Vector3?, -- run away from here
	dangerUntil: number,
	interrupt: number, -- goes up when something urgent happens, so a walk stops
	nextMark: number,
	job: { number: number, answers: { number } }?,
	jobsDone: { [string]: boolean },
	checks: number,
	checkSince: number,
	nextCheck: number,
	help: string, -- the notes shown while being tested
	copy: any, -- the last status of the Copycat's own screen
	catch: { name: string?, readyAt: number },
	echo: any, -- the last status of the Echo's own screen
}

local random = Random.new()
local bots: { [Player]: Bot } = {}

local Bots = {}

local function isEcho(seen: Seen): boolean
	return seen.name ~= nil and seen.name:find("^Echo of ") ~= nil
end

local function chance(share: number): boolean
	return random:NextNumber() < share
end

local function flat(a: Vector3, b: Vector3): number
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function phase(): string
	return roundState:GetAttribute("Phase")
end

local function isPlaying(): boolean
	return phase() == "Main" or phase() == "LightsOut"
end

local function humanoidOf(bot: Bot): (Humanoid?, Model?)
	local body = Bodies.of(bot.person)
	local humanoid = body and body.Parent and body:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid, body
	end
	return nil, nil
end

local function positionOf(bot: Bot): Vector3?
	local _, body = humanoidOf(bot)
	return if body then body:GetPivot().Position else nil
end

local function newBot(person: Player): Bot
	return {
		person = person,
		role = "",
		visible = {},
		memory = {},
		suspect = nil,
		shadow = nil,
		danger = nil,
		dangerUntil = 0,
		interrupt = 0,
		nextMark = 0,
		job = nil,
		jobsDone = {},
		checks = 0,
		checkSince = 0,
		nextCheck = 0,
		help = "",
		copy = nil,
		catch = { name = nil, readyAt = 0 },
		echo = nil,
	}
end

---- Walking

-- Walks until it is near the goal. The goal may move. Returns whether it got there.
-- Stops early when something urgent happens, the time is over, or stop says so.
local function walk(bot: Bot, goalOf: () -> Vector3?, near: number, seconds: number, stop: (() -> boolean)?): boolean
	local endsAt = os.clock() + seconds
	local interrupt, startPhase = bot.interrupt, phase()
	local function isOver(): boolean
		return os.clock() >= endsAt
			or bot.interrupt ~= interrupt
			or phase() ~= startPhase
			or not People.isBot(bot.person)
			or (stop ~= nil and stop())
	end
	local function halt(result: boolean): boolean
		local humanoid = humanoidOf(bot)
		if humanoid then
			humanoid:Move(Vector3.zero)
		end
		return result
	end

	while not isOver() do
		local goal, position = goalOf(), positionOf(bot)
		if not goal or not position then
			return halt(false)
		end
		if flat(goal, position) <= near and math.abs(goal.Y - position.Y) < 8 then
			return halt(true)
		end
		local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = false })
		local ok = pcall(function()
			path:ComputeAsync(position, goal)
		end)
		if not ok or path.Status ~= Enum.PathStatus.Success then
			return halt(false)
		end
		local again = false
		for index, point in path:GetWaypoints() do
			if index == 1 then
				continue
			end
			local lastPosition, lastAt = position, os.clock()
			while true do
				local humanoid, body = humanoidOf(bot)
				local current = goalOf()
				if not humanoid or not body or not current or isOver() then
					return halt(false)
				end
				local here = body:GetPivot().Position
				if flat(current, here) <= near and math.abs(current.Y - here.Y) < 8 then
					return halt(true)
				elseif (current - goal).Magnitude > 6 then
					again = true
					break
				elseif flat(point.Position, here) < 1.5 then
					break
				end
				humanoid:MoveTo(point.Position)
				if (here - lastPosition).Magnitude > 1 or humanoid.WalkSpeed < 1 then
					lastPosition, lastAt = here, os.clock()
				elseif os.clock() - lastAt > 1.2 then
					-- Stuck on a corner: a step in any direction, then a new way
					humanoid:MoveTo(here + Vector3.new(random:NextNumber(-6, 6), 0, random:NextNumber(-6, 6)))
					task.wait(0.4)
					again = true
					break
				end
				task.wait(0.1)
			end
			if again then
				break
			end
		end
		task.wait()
	end
	return halt(false)
end

local function walkTo(bot: Bot, goal: Vector3, near: number, seconds: number, stop: (() -> boolean)?): boolean
	return walk(bot, function()
		return goal
	end, near, seconds, stop)
end

-- Stands still, but wakes up when something urgent happens.
local function rest(bot: Bot, seconds: number)
	local endsAt, interrupt, startPhase = os.clock() + seconds, bot.interrupt, phase()
	while os.clock() < endsAt and bot.interrupt == interrupt and phase() == startPhase do
		task.wait(0.1)
	end
end

-- A free spot on the floor of a room, or next to the fountain
local function randomPlace(): Vector3
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Mall }
	local rooms = workspace.Mall.Rooms:GetChildren()
	if chance(0.8) then
		local floor = rooms[random:NextInteger(1, #rooms)].FloorColor :: BasePart
		for _ = 1, 10 do
			local spot = floor.Position + Vector3.new((random:NextNumber() - 0.5) * (floor.Size.X - 12), 3, (random:NextNumber() - 0.5) * (floor.Size.Z - 12))
			if #workspace:GetPartBoundsInBox(CFrame.new(spot + Vector3.new(0, 0.5, 0)), Vector3.new(4, 5, 4), params) == 0 then
				return spot
			end
		end
	end
	local angle = random:NextNumber(0, 2 * math.pi)
	return Vector3.new(math.cos(angle) * 36, 3, math.sin(angle) * 36)
end

local function wander(bot: Bot, stop: (() -> boolean)?)
	walkTo(bot, randomPlace(), 4, 25, stop)
	if not (stop and stop()) then
		rest(bot, random:NextNumber(0.5, 2.5))
	end
end

-- To the place that lies farthest away from the danger
local function runFrom(bot: Bot, danger: Vector3, seconds: number)
	local position = positionOf(bot)
	if not position then
		return
	end
	local away = (position - danger) * Vector3.new(1, 0, 1)
	local best, bestScore = randomPlace(), -math.huge
	for _ = 1, 8 do
		local place = randomPlace()
		local direction = (place - position) * Vector3.new(1, 0, 1)
		local score = if away.Magnitude > 0.1 and direction.Magnitude > 15 then away.Unit:Dot(direction.Unit) else -1
		if score > bestScore then
			best, bestScore = place, score
		end
	end
	walkTo(bot, best, 4, seconds)
end

---- Seeing

local function look(bot: Bot)
	local visible: { Seen } = {}
	local _, own = humanoidOf(bot)
	local folder = workspace:FindFirstChild("Bodies")
	if own and folder and isPlaying() then
		local clock = os.clock()
		local names: { [string]: Seen } = {}
		for _, body in folder:GetChildren() do
			local humanoid = body:FindFirstChildOfClass("Humanoid")
			if body == own or not humanoid or humanoid.Health <= 0 or not Sight.between(own, body :: Model, SEE_DISTANCE) then
				continue
			end
			local position = (body :: Model):GetPivot().Position
			local name = if humanoid.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then humanoid.DisplayName else nil
			local seen = { body = body :: Model, name = name, position = position }
			table.insert(visible, seen)
			if body:FindFirstChild("ShadowEffect") then
				if not bot.shadow and bot.role == "Friend" then
					bot.interrupt += 1
				end
				bot.shadow = { body = body :: Model, at = clock }
			end
			if name then
				-- Two with one name, or someone who can't have walked here so fast: one of them is a fake.
				local before = bot.memory[name]
				local farToo = before and flat(before.position, position) > 25 * (clock - before.at) + 12
				if names[name] or farToo or body:FindFirstChild("WornCatch") then
					bot.suspect = { name = name, body = body :: Model, at = clock }
				end
				names[name] = seen
				bot.memory[name] = { position = position, at = clock }
			end
		end
	end
	bot.visible = visible
	if bot.shadow and os.clock() - bot.shadow.at > 2 then
		bot.shadow = nil
	end
	if (bot.role == "Friend" or bot.role == "Copycat") and os.clock() > bot.nextMark and #visible > 0 then
		bot.nextMark = os.clock() + random:NextNumber(7, 20)
		local seen = visible[random:NextInteger(1, #visible)]
		if not isEcho(seen) then
			People.ask(bot.person, Shared.MarkPerson, seen.body)
		end
	end
end

-- The nearest visible person for whom the test says yes
local function nearest(bot: Bot, isWanted: (Seen) -> boolean): Seen?
	local position = positionOf(bot)
	local best, bestDistance = nil, math.huge
	for _, seen in bot.visible do
		local distance = if position then (seen.position - position).Magnitude else math.huge
		if distance < bestDistance and isWanted(seen) then
			best, bestDistance = seen, distance
		end
	end
	return best
end

local function follow(bot: Bot, body: Model, near: number, seconds: number, stop: (() -> boolean)?): boolean
	return walk(bot, function()
		return if body.Parent then body:GetPivot().Position else nil
	end, near, seconds, stop)
end

---- What they do

local function pickItems(bot: Bot)
	for _, kind in { "Souvenir", "Drink" } do
		local stands = {}
		for _, stand in workspace.Mall.Stands:GetChildren() do
			if stand:GetAttribute("Kind") == kind then
				table.insert(stands, stand)
			end
		end
		local stand = stands[random:NextInteger(1, #stands)] :: BasePart
		rest(bot, random:NextNumber(0.3, 2))
		local beside = stand.Position - (stand.Position * Vector3.new(1, 0, 1)).Unit * 5 -- not inside the stand
		if walkTo(bot, beside, 3, 12) then
			People.ask(bot.person, Shared.TakeItem, stand)
		end
	end
	while phase() == "Fountain" do
		task.wait(0.2)
	end
end

-- Returns whether there was a job left to do.
local function doJob(bot: Bot): boolean
	local left = {}
	for _, job in JobList do
		if not bot.jobsDone[job.Id] then
			table.insert(left, job)
		end
	end
	if #left == 0 or phase() ~= "Main" then
		return false
	end
	local job = left[random:NextInteger(1, #left)]
	local station = workspace.Mall.Jobs[job.Id].PrimaryPart.Position
	local spot = station - (station * Vector3.new(1, 0, 1)).Unit * 5
	if not walkTo(bot, Vector3.new(spot.X, 3, spot.Z), 3, 30) then
		return true
	end
	bot.job = nil
	People.ask(bot.person, Shared.JobEvent, "Start", job.Id)
	local interrupt = bot.interrupt
	rest(bot, random:NextNumber(8, 13)) -- about as long as a person needs
	local current = bot.job
	if current and bot.interrupt == interrupt then
		for slot, answer in current.answers do
			People.ask(bot.person, Shared.JobEvent, "Move", current.number, slot, answer)
			task.wait(0.15)
		end
	elseif current then
		People.ask(bot.person, Shared.JobEvent, "Stop")
	end
	bot.job = nil
	return true
end

local function checkSomeone(bot: Bot): boolean
	if bot.checks < 1 or os.clock() < bot.nextCheck then
		return false
	end
	local suspect = bot.suspect
	local body: Model? = nil
	if suspect and os.clock() - suspect.at < 20 then
		body = suspect.body
	elseif os.clock() - bot.checkSince > 30 then
		-- No clue, so anyone will do
		local seen = nearest(bot, function(seen)
			return seen.name ~= nil and not isEcho(seen)
		end)
		body = if seen then seen.body else nil
	end
	if not body or not follow(bot, body, GameSettings.Checks.Distance - 2, 12) then
		return false
	end
	bot.nextCheck = os.clock() + 8
	bot.suspect = nil
	People.ask(bot.person, Shared.CheckEvent, "Start", body, false) -- false: "I don't know"
	return true
end

local function nearestExit(bot: Bot): BasePart?
	local position = positionOf(bot)
	local best, bestDistance = nil, math.huge
	for _, exit in workspace.Mall.Exits:GetChildren() do
		local pad = (exit :: Model).PrimaryPart :: BasePart
		local distance = if position then flat(pad.Position, position) else math.huge
		if distance < bestDistance then
			best, bestDistance = pad, distance
		end
	end
	return best
end

local function friendTurn(bot: Bot)
	if bot.shadow then
		follow(bot, bot.shadow.body, 2, 4)
	elseif bot.danger and os.clock() < bot.dangerUntil then
		runFrom(bot, bot.danger, bot.dangerUntil - os.clock())
	elseif checkSomeone(bot) then
		return
	elseif phase() == "LightsOut" then
		local exit = nearestExit(bot)
		if exit then
			local spot = exit.Position + Vector3.new(random:NextNumber(-3, 3), 3, random:NextNumber(-3, 3))
			if walkTo(bot, spot, 3, 30) then
				rest(bot, 4)
			end
		end
	elseif not (chance(0.65) and doJob(bot)) then
		wander(bot)
	end
end

local function copycatTurn(bot: Bot)
	local status = bot.copy
	if not status then
		return
	end
	local function isPrey(seen: Seen): boolean
		return seen.name ~= nil and seen.name ~= status.wearing and not isEcho(seen)
	end
	local function seesPrey(): boolean
		return nearest(bot, isPrey) ~= nil
	end

	if status.state == "Cracked" then
		local friend = nearest(bot, isPrey)
		runFrom(bot, if friend then friend.position else Vector3.zero, 3)
	elseif status.state == "Disguised" then
		local prey = nearest(bot, isPrey)
		if not prey then
			local exit = if phase() == "LightsOut" then nearestExit(bot) else nil
			if exit then
				walkTo(bot, exit.Position + Vector3.new(0, 3, 0), 12, 20, seesPrey)
			else
				wander(bot, seesPrey)
			end
			return
		end
		if serverNow() < bot.catch.readyAt then
			-- Looks innocent until the mask is ready again
			walkTo(bot, randomPlace(), 4, math.min(6, bot.catch.readyAt - serverNow()))
			return
		end
		follow(bot, prey.body, 4, 6, function()
			return bot.catch.name ~= nil
		end)
		-- Rather with nobody watching, but not for ever
		if bot.catch.name and (#bot.visible <= 2 or chance(0.15)) then
			People.ask(bot.person, Shared.CatchEvent)
			follow(bot, prey.body, 2, GameSettings.Copycat.CatchTime + 0.2)
			rest(bot, 0.3)
		end
	elseif status.state == "Ready" then
		local known = {}
		for _, face in status.faces do
			if face.studied >= 1 then
				table.insert(known, face)
			end
		end
		if #known >= 2 or (#known == 1 and chance(0.3)) then
			if #bot.visible > 0 then
				wander(bot, function()
					return #bot.visible == 0
				end)
			end
			if #bot.visible == 0 or chance(0.2) then
				People.ask(bot.person, Shared.DisguiseEvent, known[random:NextInteger(1, #known)].player)
				rest(bot, GameSettings.Copycat.ChangeTime + 0.5)
			end
			return
		end
		local unknown = {}
		for _, face in status.faces do
			unknown[face.name] = face.studied < 1
		end
		local model = nearest(bot, function(seen)
			return seen.name ~= nil and unknown[seen.name] == true
		end)
		if model then
			follow(bot, model.body, 10, 4)
			rest(bot, 1)
		else
			wander(bot, seesPrey)
		end
	elseif status.state == "Cooldown" then
		if not (chance(0.5) and doJob(bot)) then
			wander(bot)
		end
	end
end

local function echoTurn(bot: Bot)
	local status = bot.echo
	if status and status.state == "Ready" and #status.faces > 0 and not status.full and chance(0.5) then
		People.ask(bot.person, Shared.EchoEvent, "Decoy", status.faces[random:NextInteger(1, #status.faces)].player)
	end
	wander(bot)
	if status and serverNow() > status.flickerAt and chance(0.4) then
		People.ask(bot.person, Shared.EchoEvent, "Flicker")
	end
end

local function turn(bot: Bot)
	if not humanoidOf(bot) then
		return
	end
	if phase() == "Fountain" and bot.role ~= "" then
		pickItems(bot)
	elseif isPlaying() then
		if bot.role == "Friend" then
			friendTurn(bot)
		elseif bot.role == "Copycat" then
			copycatTurn(bot)
		elseif bot.role == "Echo" then
			echoTurn(bot)
		end
	end
end

---- What they are told, the same as a player's device

local function onTold(person: Player, remote: RemoteEvent, what: any, a: any, b: any, c: any, d: any)
	local bot = bots[person]
	if not bot then
		return
	end
	if remote == Shared.RoleGiven then
		if what == "Friend" or what == "Copycat" then
			bot = newBot(person) -- a new round: forget everything
			bots[person] = bot
		end
		bot.role = what
		bot.interrupt += 1
	elseif remote == Shared.JobEvent then
		if what == "Started" then
			bot.job = { number = a, answers = d }
		elseif what == "Finished" then
			bot.jobsDone[b] = true
		elseif what == "Stopped" then
			bot.job = nil
		end
	elseif remote == Shared.CheckEvent then
		if what == "Wallet" then
			if a > bot.checks then
				bot.checkSince = os.clock()
			end
			bot.checks = a
		elseif what == "Tested" then
			bot.help = c
		elseif what == "Question" then
			task.wait(random:NextNumber(1.2, 3))
			local options = d
			local choice = random:NextInteger(1, #options)
			for index, option in options do
				if bot.help:find(option, 1, true) then
					choice = index
				end
			end
			People.ask(person, remote, "Answer", a, choice)
		end
	elseif remote == Shared.CatchEvent then
		if what == "Target" then
			bot.catch = { name = a, readyAt = b }
		elseif what == "Danger" then
			-- Not everyone is quick enough
			local position = positionOf(bot)
			local mask = nearest(bot, function(seen)
				return seen.body:FindFirstChild("WornCatch") ~= nil
			end) or nearest(bot, function()
				return true
			end)
			task.wait(random:NextNumber(0.3, 1.2))
			bot.danger = if mask then mask.position else position
			bot.dangerUntil = os.clock() + 3
			bot.interrupt += 1
		end
	elseif remote == Shared.DisguiseEvent then
		if what and bot.copy and what.state == "Cracked" and bot.copy.state ~= "Cracked" then
			bot.interrupt += 1
		end
		bot.copy = what
	elseif remote == Shared.EchoEvent and what == "State" then
		bot.echo = a
	end
end

---- Coming and going

local function makeLook(index: number): HumanoidDescription
	local description = Instance.new("HumanoidDescription")
	for _, part in { "HeadColor", "LeftArmColor", "RightArmColor" } do
		(description :: any)[part] = Color3.fromHex(SKINS[index])
	end
	description.TorsoColor = Color3.fromHex(SHIRTS[index])
	description.LeftLegColor = Color3.fromHex(TROUSERS[index])
	description.RightLegColor = Color3.fromHex(TROUSERS[index])
	return description
end

local function live(person: Player)
	task.spawn(function()
		while bots[person] do
			look(bots[person])
			task.wait(0.25)
		end
	end)
	while bots[person] do
		local ok, problem = xpcall(turn, debug.traceback, bots[person])
		if not ok then
			warn(`[Wrong Friend] {person.Name}: {problem}`)
			task.wait(1)
		end
		task.wait(0.1)
	end
end

-- Only between rounds, so nobody appears or disappears during one.
local function fill()
	local ready = 0
	for _, player in Players:GetPlayers() do
		if People.isReady(player) then
			ready += 1
		end
	end
	local wanted = if ready > 0 then math.clamp(math.min(GameSettings.Bots.FillTo, GameSettings.Players.Max) - ready, 0, #NAMES) else 0
	for index, name in NAMES do
		local person: Player? = nil
		for candidate in bots do
			if candidate.Name == name then
				person = candidate
			end
		end
		if index <= wanted and not person then
			local new = People.addBot(name, makeLook(index))
			bots[new] = newBot(new)
			task.spawn(live, new)
		elseif index > wanted and person then
			bots[person] = nil
			People.removeBot(person)
		end
	end
end

function Bots.Start()
	if not RunService:IsStudio() or GameSettings.Bots.FillTo <= 0 then
		return
	end
	People.onBotTold(onTold)
	task.spawn(function()
		while true do
			if phase() == "Waiting" or phase() == "Lobby" then
				fill()
			end
			task.wait(0.5)
		end
	end)
end

return Bots
