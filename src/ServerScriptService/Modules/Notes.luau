--!strict
-- Notes: remembers what every player chose to do this round, for the Memory Check.
-- A player is told their own notes. The Copycat is also told the notes it really saw happen.
-- Nobody else ever receives someone's notes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local Sight = require(ReplicatedStorage.Shared.Sight)
local Bodies = require(script.Parent.Bodies)
local People = require(script.Parent.People)
local Round = require(script.Parent.Round)

local noteAdded = ReplicatedStorage.Shared.NoteAdded

export type Note = { kind: string, value: string, at: number, watched: boolean }

local notes: { [Player]: { Note } } = {}

local Notes = {}

-- Is this body on the player's screen, near enough to read, with nothing in between?
local function isWatching(watcher: Player, seen: Player): boolean
	local ownBody, body = Bodies.of(watcher), Bodies.of(seen)
	local head = body and body:FindFirstChild("Head") :: BasePart?
	if not ownBody or not body or not head then
		return false
	end
	local view, angle, size
	if People.isBot(watcher) then
		view, angle, size = (ownBody:FindFirstChild("Head") :: BasePart).CFrame, 70, Vector2.new(16, 9)
	else
		local camera = watcher:GetCameraState()
		view, angle, size = camera.CFrame, camera.FieldOfView, camera.ViewportSize
	end
	local point = view:PointToObjectSpace(head.Position)
	local tall = math.tan(math.rad(angle) / 2)
	local wide = tall * (if size.Y > 0 then size.X / size.Y else 1)
	local onScreen = point.Z < 0 and math.abs(point.Y) < -point.Z * tall and math.abs(point.X) < -point.Z * wide
	return onScreen and Sight.between(ownBody, body, GameSettings.Fountain.WatchDistance)
end

-- shownFor: how long others can see it happen. The Copycat gets the note if it looks in that time.
function Notes.add(owner: Player, kind: string, value: string, shownFor: number)
	local own = notes[owner]
	if not own then
		return
	end
	local note: Note = { kind = kind, value = value, at = workspace:GetServerTimeNow(), watched = false }
	table.insert(own, note)
	People.send(noteAdded, owner, nil, kind, value)

	local copycat = Round.copycat()
	if not copycat or copycat == owner then
		return
	end
	task.spawn(function()
		while workspace:GetServerTimeNow() - note.at < shownFor and notes[owner] == own do
			if not People.isHere(copycat) or not People.isHere(owner) then
				return
			end
			if isWatching(copycat, owner) then
				note.watched = true
				People.send(noteAdded, copycat, owner.DisplayName, kind, value)
				return
			end
			task.wait(0.1)
		end
	end)
end

function Notes.of(player: Player): { Note }
	return notes[player] or {}
end

-- Only for the Copycat's own screen.
function Notes.watchedText(player: Player): string
	local seen = {}
	for _, note in Notes.of(player) do
		if note.watched then
			table.insert(seen, note.value)
		end
	end
	return table.concat(seen, ", ")
end

function Notes.Start()
	Round.onPhase(function(phase)
		if phase == "Roles" or phase == "Lobby" or phase == "Waiting" then
			notes = {}
		end
		if phase == "Roles" then
			for _, player in People.list() do
				if Round.groupOf(player) then
					notes[player] = {}
				end
			end
		end
	end)
end

return Notes
