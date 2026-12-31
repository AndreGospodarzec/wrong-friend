--!strict
-- Round: runs the phases one after another and gives out the roles.
-- It never decides who won. It asks WinRule and stops when WinRule gives an answer.
--
-- Everyone can read ReplicatedStorage.Shared.RoundState, so only public facts go there.
-- A role is sent to its own player only.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local Bodies = require(script.Parent.Bodies)
local People = require(script.Parent.People)
local Roles = require(script.Parent.Roles)
local WinRule = require(script.Parent.WinRule)

local roundState = ReplicatedStorage.Shared.RoundState
local roleGiven = ReplicatedStorage.Shared.RoleGiven

-- The parts of a round that WinRule watches, in order.
local PLAYED_PHASES = { "Roles", "Fountain", "Main", "LightsOut" }
-- The longest a Memory Check with its chase can go on after the time is up. A safety net: whatever
-- goes wrong in a Check, the round still ends.
local MOST_OVERTIME = GameSettings.Checks.Duration + GameSettings.Chase.RightNameTime + 5
local RING_RADIUS = 18 -- players start in a circle round the fountain

local random = Random.new()
local phase = "Waiting"
local roster: Roles.Roster? = nil -- nil between rounds
local finishing = false
local safe: { [Player]: boolean } = {} -- can't be caught right now
local phaseListeners: { (string) -> () } = {}

local Round = {}

local function setPhase(name: string, duration: number)
	phase = name
	roundState:SetAttribute("EndsAt", workspace:GetServerTimeNow() + duration)
	roundState:SetAttribute("Phase", name)
	for _, listener in phaseListeners do
		task.spawn(listener, name)
	end
end

local function phaseIsOver(): boolean
	return workspace:GetServerTimeNow() >= roundState:GetAttribute("EndsAt")
end

local function publishEscapes()
	if roster then
		roundState:SetAttribute("MustEscape", roster:required())
		roundState:SetAttribute("Escaped", roster.escaped)
	end
end

-- Players whose game has finished loading, longest here first.
local function readyPlayers(): { Player }
	local ready = {}
	for _, player in People.list() do
		if People.isReady(player) then
			table.insert(ready, player)
		end
	end
	return ready
end

-- During a round only its starting players have a body. Others wait for the next lobby.
local function mayHaveBody(player: Player): boolean
	return People.isHere(player) and (roster == nil or roster:groupOf(player) ~= nil)
end

-- Next to the fountain
function Round.spawnPlace(): CFrame
	return CFrame.new(random:NextNumber(-5, 5), 3.5, 26 + random:NextNumber(-5, 5))
end

local function giveBody(player: Player, place: CFrame?)
	if not mayHaveBody(player) then
		return
	end
	Bodies.give(player, place or Round.spawnPlace(), function(deadBody)
		task.wait(Players.RespawnTime)
		if Bodies.of(player) == deadBody then
			giveBody(player)
		end
	end)
	-- A round may have started without this player while the body was loading.
	if not mayHaveBody(player) then
		Bodies.remove(player)
	end
end

local function placeAtFountain(player: Player, index: number, total: number)
	local angle = index / total * 2 * math.pi
	local position = Vector3.new(math.cos(angle) * RING_RADIUS, 3.5, math.sin(angle) * RING_RADIUS)
	giveBody(player, CFrame.lookAt(position, Vector3.new(0, 3.5, 0)))
end

-- Returns the starting players once the lobby countdown has finished with enough of them.
local function runLobby(): { Player }
	for _, player in readyPlayers() do
		if not Bodies.of(player) then
			task.spawn(giveBody, player)
		end
	end
	while true do
		setPhase("Waiting", 0)
		while #readyPlayers() < GameSettings.Players.Min do
			task.wait(0.2)
		end
		setPhase("Lobby", GameSettings.Phases.Lobby)
		while #readyPlayers() >= GameSettings.Players.Min do
			if phaseIsOver() then
				local starters = readyPlayers()
				for i = #starters, GameSettings.Players.Max + 1, -1 do
					starters[i] = nil
				end
				return starters
			end
			task.wait()
		end
	end
end

-- For testing alone: the role from GameSettings.Bots.MyRole. Never without bots, so never in a real game.
local function testCopycat(starters: { Player }): Player?
	local wanted = GameSettings.Bots.MyRole
	local real, bots = {}, {}
	for _, player in starters do
		table.insert(if People.isBot(player) then bots else real, player)
	end
	local from = if wanted == "Copycat" then real elseif wanted == "Friend" then bots else {}
	return if #bots > 0 and #from > 0 then from[random:NextInteger(1, #from)] else nil
end

-- Chance decides, but the longer someone hasn't been the Copycat, the more tickets they have.
-- Nobody is ever ruled out, so the last Copycat can't be crossed off the list.
local roundsWaited: { [Player]: number } = {}

local function drawCopycat(starters: { Player }): Player
	local total = 0
	local tickets = {}
	for index, player in starters do
		tickets[index] = 1 + math.min(roundsWaited[player] or 1, 4)
		total += tickets[index]
	end
	local ticket = random:NextNumber(0, total)
	local drawn = starters[#starters]
	for index, player in starters do
		ticket -= tickets[index]
		if ticket <= 0 then
			drawn = player
			break
		end
	end
	return drawn
end

local function clearRound()
	roster = nil
	finishing = false
	table.clear(safe)
	for _, name in { "Winner", "Reason", "CopycatName", "MustEscape", "Escaped" } do
		roundState:SetAttribute(name, nil)
	end
end

local function runRound(starters: { Player })
	table.clear(safe)
	local current = Roles.new(starters, random, testCopycat(starters) or drawCopycat(starters))
	for _, player in starters do
		roundsWaited[player] = if player == current.copycat then 0 else (roundsWaited[player] or 1) + 1
	end
	roster = current
	finishing = false
	local copycatName = current.copycat.DisplayName

	publishEscapes()
	-- Roles go out before the phase, so nobody's screen thinks they are only waiting.
	for _, player in starters do
		People.send(roleGiven, player, if player == current.copycat then "Copycat" else "Friend")
	end
	setPhase("Roles", GameSettings.Phases.Roles)
	for index, player in starters do
		task.spawn(placeAtFountain, player, index, #starters)
	end
	for _, player in People.list() do
		if not current:groupOf(player) then
			Bodies.remove(player)
		end
	end

	local result: WinRule.Result? = nil
	for _, name in PLAYED_PHASES do
		if name ~= "Roles" then
			setPhase(name, (GameSettings.Phases :: any)[name])
		end
		repeat
			task.wait()
			result = WinRule.decide(current:situation(false, finishing))
		until result or phaseIsOver()
		if result then
			break
		end
	end
	local latest = workspace:GetServerTimeNow() + MOST_OVERTIME
	while not result do
		result = WinRule.decide(current:situation(true, finishing and workspace:GetServerTimeNow() < latest))
		if not result then
			task.wait() -- a Check or chase is still running
		end
	end

	roundState:SetAttribute("Winner", result.winner)
	roundState:SetAttribute("Reason", result.reason)
	roundState:SetAttribute("CopycatName", copycatName)
	setPhase("Reveal", GameSettings.Phases.Reveal)
	task.wait(GameSettings.Phases.Reveal)
	clearRound()
end

local function onPlayerAdded(player: Player)
	while People.isHere(player) and not People.isReady(player) do
		player:GetPropertyChangedSignal("Presence"):Wait()
	end
	if not Bodies.of(player) then
		giveBody(player)
	end
end

-- The functions below are for the systems of later steps. They return whether it was allowed.

local function catchingAllowed(): boolean
	return phase == "Main" or phase == "LightsOut"
end

function Round.escape(player: Player): boolean
	if not roster or phase ~= "LightsOut" or phaseIsOver() or safe[player] or not roster:escape(player) then
		return false
	end
	publishEscapes()
	return true
end

function Round.catch(player: Player): boolean
	return roster ~= nil and catchingAllowed() and not safe[player] and roster:catch(player)
end

-- A person in the spotlight of a Memory Check can't be caught.
function Round.setSafe(player: Player, isSafe: boolean)
	safe[player] = isSafe or nil :: any
end

function Round.touchCopycat(player: Player): boolean
	return roster ~= nil and catchingAllowed() and roster:touchCopycat(player)
end

-- Calls the function with the phase's name every time a new phase starts.
function Round.onPhase(listener: (string) -> ())
	table.insert(phaseListeners, listener)
end

function Round.isSafe(player: Player): boolean
	return safe[player] == true
end

function Round.startingPlayers(): number
	return if roster then roster.starting else 0
end

function Round.phaseName(): string
	return phase
end

-- Never send this to a player's device.
function Round.copycat(): Player?
	return if roster then roster.copycat else nil
end

-- While true, running out of time doesn't end the round yet.
function Round.setFinishing(isRunning: boolean)
	finishing = isRunning
end

function Round.groupOf(player: Player): Roles.Group?
	return if roster then roster:groupOf(player) else nil
end

function Round.Start()
	People.onRemoving(function(player)
		roundsWaited[player] = nil
		if roster and phase ~= "Reveal" then
			roster:leave(player)
			publishEscapes()
		end
	end)
	People.onAdded(onPlayerAdded)
	for _, player in People.list() do
		task.spawn(onPlayerAdded, player)
	end
	task.spawn(function()
		while true do
			-- One mistake in a script must not end all rounds of this server. It goes back to the lobby.
			local ok, problem = xpcall(function()
				runRound(runLobby())
			end, debug.traceback)
			if not ok then
				warn(`[Wrong Friend] A round stopped because of an error: {problem}`)
				clearRound()
				task.wait(2)
			end
		end
	end)
end

return Round
