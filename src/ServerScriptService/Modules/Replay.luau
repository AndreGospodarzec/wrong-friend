--!strict
-- Replay: remembers where the Copycat went and whose face it wore. Nothing leaves the server
-- before the Reveal. Then everyone gets the whole story at once.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bodies = require(script.Parent.Bodies)
local Chase = require(script.Parent.Chase)
local Disguise = require(script.Parent.Disguise)
local People = require(script.Parent.People)
local Round = require(script.Parent.Round)

local revealEvent = ReplicatedStorage.Shared.RevealEvent
local roundState = ReplicatedStorage.Shared.RoundState
local STEP = 0.5
local SHADOW = "*" -- stands for the red shadow of a chase

type Story = {
	step: number,
	x: { number },
	z: { number },
	face: { string }, -- whose face at every step. The Copycat's own name while not disguised.
	events: { { at: number, kind: string, name: string } }, -- at: which step
	caught: { string },
	escaped: { string },
	copycat: string,
	reason: string,
}

local story: Story? = nil
local groups: { [Player]: string } = {}

local Replay = {}

local function record(current: Story, copycat: Player)
	local body = Bodies.of(copycat)
	if body then
		local position = body:GetPivot().Position
		local worn = Disguise.looksLike(copycat)
		table.insert(current.x, math.round(position.X))
		table.insert(current.z, math.round(position.Z))
		table.insert(current.face, if Chase.isRunning() then SHADOW elseif worn then worn.DisplayName else current.face[#current.face] or copycat.DisplayName)
	end
end

local function watchGroups(current: Story)
	for _, player in People.list() do
		local group = Round.groupOf(player) :: string?
		if group and groups[player] ~= group then
			if group == "Echo" then
				table.insert(current.caught, player.DisplayName)
				table.insert(current.events, { at = math.max(1, #current.x), kind = "Caught", name = player.DisplayName })
			elseif group == "Escaped" then
				table.insert(current.escaped, player.DisplayName)
				table.insert(current.events, { at = math.max(1, #current.x), kind = "Escaped", name = player.DisplayName })
			end
			groups[player] = group
		end
	end
end

function Replay.Start()
	Round.onPhase(function(phase)
		local copycat = Round.copycat()
		if phase == "Main" and copycat then
			groups = {}
			story = {
				step = STEP,
				x = {},
				z = {},
				face = {},
				events = {},
				caught = {},
				escaped = {},
				copycat = copycat.DisplayName,
				reason = "",
			}
		elseif phase == "Reveal" and story then
			watchGroups(story)
			story.reason = roundState:GetAttribute("Reason")
			revealEvent:FireAllClients(story)
			story = nil
		end
	end)
	task.spawn(function()
		while true do
			task.wait(STEP)
			local copycat = Round.copycat()
			local phase = Round.phaseName()
			if story and copycat and (phase == "Main" or phase == "LightsOut") then
				record(story, copycat)
				watchGroups(story)
			end
		end
	end)
end

return Replay
