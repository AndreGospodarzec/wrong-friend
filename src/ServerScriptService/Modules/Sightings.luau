--!strict
-- Sightings: the shared "Who is missing?" list (rule A).
-- It says where someone WAS, by area name only. Positions never leave the server, a new mark
-- waits 5 s before anyone hears about it, and nobody is told who made it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local Sight = require(ReplicatedStorage.Shared.Sight)
local Bodies = require(script.Parent.Bodies)
local Echoes = require(script.Parent.Echoes)
local People = require(script.Parent.People)
local Round = require(script.Parent.Round)

local markPerson = ReplicatedStorage.Shared.MarkPerson
local sightingsList = ReplicatedStorage.Shared.SightingsList
local Feats = require(script.Parent.Feats)
local Twists = require(script.Parent.Twists)
local SETTINGS = GameSettings.Sightings
local STATUS = { Echo = "Caught", Escaped = "Escaped", Left = "Left" } -- never the Copycat

type Place = { area: string, at: number }
type Entry = { player: Player, name: string, places: { Place }, status: string? }

local entries: { Entry }? = nil -- only from the main part until the end of the round
local since = 0
local lastMark: { [Player]: number } = {}

local Sightings = {}

function Sightings.areaOf(position: Vector3): string
	for _, room in workspace.Mall.Rooms:GetChildren() do
		local floor = room:FindFirstChild("FloorColor") :: BasePart
		local offset = floor.CFrame:PointToObjectSpace(position)
		local sideways = floor.CFrame:VectorToWorldSpace(offset)
		local size = floor.CFrame:VectorToWorldSpace(floor.Size)
		if math.abs(sideways.X) <= math.abs(size.X) / 2 + 1 and math.abs(sideways.Z) <= math.abs(size.Z) / 2 + 1 then
			return room.Name
		end
	end
	return if position.Y > 15 then "Balcony" else "Fountain"
end

local function publish()
	local list = nil
	if entries then
		list = {}
		for _, entry in entries do
			table.insert(list :: any, { name = entry.name, places = entry.places, status = entry.status })
		end
	end
	for _, player in People.list() do
		if list == nil or Round.groupOf(player) then
			People.send(sightingsList, player, list, since)
		end
	end
end

local function startList()
	local new: { Entry } = {}
	for _, player in People.list() do
		if Round.groupOf(player) then
			table.insert(new, { player = player, name = player.DisplayName, places = {}, status = nil })
		end
	end
	table.sort(new, function(a, b)
		return a.name:lower() < b.name:lower()
	end)
	entries, since, lastMark = new, workspace:GetServerTimeNow(), {}
	publish()
end

-- Seeing someone in the same area again only makes that line newer. Otherwise marking twice in one
-- place would push out the older place, and the list couldn't show a contradiction any more.
local function addPlace(entry: Entry, place: Place)
	local newest = entry.places[1]
	if newest and newest.area == place.area then
		newest.at = math.max(newest.at, place.at)
		return
	end
	table.insert(entry.places, 1, place)
	for index = #entry.places, Twists.value("Sightings", "KeptPerName") + 1, -1 do
		entry.places[index] = nil
	end
end

local function ownerOf(body: Instance): Player?
	for _, player in People.list() do
		if Bodies.of(player) == body then
			return player
		end
	end
	return nil
end

-- The answer to the marker must not depend on whether the marked person is real.
local function onMark(player: Player, body: any)
	local list = entries
	local phase = Round.phaseName()
	local group = Round.groupOf(player)
	if not list or not (phase == "Main" or phase == "LightsOut") or not (group == "Active" or group == "Copycat") then
		return
	end
	local ownBody = Bodies.of(player)
	local humanoid = ownBody and ownBody:FindFirstChildOfClass("Humanoid")
	if typeof(body) ~= "Instance" or not ownBody or not humanoid or humanoid.Health <= 0 or body == ownBody then
		return
	end
	local now = workspace:GetServerTimeNow()
	if now - (lastMark[player] or 0) < Twists.value("Sightings", "MarkCooldown") then
		People.send(markPerson, player, false, "Wait a moment before the next mark")
		return
	end
	local owner = ownerOf(body)
	if not owner or not Sight.between(ownBody, body :: Model, SETTINGS.MarkDistance) then
		People.send(markPerson, player, false, "You can't see them clearly")
		return
	end
	local shown = Echoes.looksLike(owner)
	local shownGroup = shown and Round.groupOf(shown)
	if not shown or not (shownGroup == "Active" or shownGroup == "Copycat") then
		People.send(markPerson, player, false, "You can't mark them right now")
		return
	end

	lastMark[player] = now
	if Echoes.isDecoy(owner) then
		Echoes.fooled(owner, "Mark")
	end
	local place = { area = Sightings.areaOf((body :: Model):GetPivot().Position), at = now }
	local delay = Twists.value("Sightings", "AppearDelay")
	People.send(markPerson, player, true, shown.DisplayName, delay)
	Feats.report("Mark", player)
	task.delay(delay, function()
		if entries ~= list then
			return
		end
		for _, entry in list do
			if entry.player == shown then
				addPlace(entry, place)
			end
		end
		publish()
	end)
end

-- What the shared list says about this name, newest first.
function Sightings.placesOf(player: Player): { Place }
	for _, entry in entries or {} do
		if entry.player == player then
			return entry.places
		end
	end
	return {}
end

local function updateStatus()
	local changed = false
	for _, entry in entries or {} do
		local status = STATUS[Round.groupOf(entry.player) :: any]
		if status ~= entry.status then
			entry.status = status
			changed = true
		end
	end
	if changed then
		publish()
	end
end

function Sightings.Start()
	People.listen(markPerson, onMark)
	Round.onPhase(function(phase)
		if phase == "Main" then
			startList()
		elseif phase == "Lobby" or phase == "Waiting" or phase == "Roles" then
			entries = nil
			publish()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			local phase = Round.phaseName()
			if phase == "Main" or phase == "LightsOut" then
				updateStatus()
			end
		end
	end)
end

return Sightings
