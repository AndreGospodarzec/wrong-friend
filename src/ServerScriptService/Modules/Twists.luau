--!strict
-- Twists: now and then a round has one special rule. Times, roles and the win rule never change.
--
-- To add one: add an entry to LIST. "Values" replaces numbers from GameSettings for that round, and the
-- modules that use such a number ask Twists.value for it. "PowerCuts" are seconds after the shops open.
-- Each twist should help one side only a little, and the other twists should help the other side.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local People = require(script.Parent.People)
local PlayerData = require(script.Parent.PlayerData)
local Round = require(script.Parent.Round)

local roundState = ReplicatedStorage.Shared.RoundState
local SETTINGS = GameSettings.Twists

type Twist = { Id: string, Name: string, Text: string, Values: { [string]: number }?, PowerCuts: { number }? }

local LIST: { Twist } = {
	{ Id = "RushHour", Name = "Rush hour", Text = "One job is enough for a Memory Check", Values = { ["Checks.JobsToEarn"] = 1 } },
	{ Id = "Cameras", Name = "Security cameras", Text = "Marks are on the list almost at once", Values = { ["Sightings.AppearDelay"] = 1, ["Sightings.MarkCooldown"] = 1.5 } },
	{ Id = "ShortMemory", Name = "Short memory", Text = "The list keeps only the newest place", Values = { ["Sightings.KeptPerName"] = 1 } },
	{ Id = "DoubleTrouble", Name = "Double trouble", Text = "Echoes can send out more decoys", Values = { ["Echoes.ExtraDecoys"] = 1, ["Echoes.DecoyCooldown"] = 12 } },
	{ Id = "PowerCuts", Name = "Power cuts", Text = "The lights will fail twice for a moment", PowerCuts = { 35, 90 } },
}
local MYSTERY = { Name = "Mystery round", Text = "One rule is different. Find out which!" }

local random = Random.new()
local current: Twist? = nil
local last: string? = nil
local isMystery = false

local Twists = {}

-- A number from GameSettings, or the one of this round's twist.
function Twists.value(group: string, name: string): number
	local values = current and current.Values
	local own = values and values[`{group}.{name}`]
	return own or (GameSettings :: any)[group][name] or 0
end

function Twists.id(): string
	return if current then current.Id else "None"
end

-- Someone's first round has no extra rule to learn.
local function hasNewPlayer(): boolean
	for _, player in People.list() do
		if Round.groupOf(player) and not People.isBot(player) then
			local profile = PlayerData.of(player)
			if not profile or (profile.Stats.Rounds or 0) < 1 then
				return true
			end
		end
	end
	return false
end

local function choose()
	current, isMystery = nil, false
	local forced = SETTINGS.Test
	if forced == "" and (hasNewPlayer() or random:NextNumber() >= SETTINGS.Chance) then
		return
	end
	local possible = {}
	for _, twist in LIST do
		if twist.Id == forced or (forced == "" and twist.Id ~= last) then
			table.insert(possible, twist)
		end
	end
	if #possible > 0 then
		local chosen = possible[random:NextInteger(1, #possible)]
		current, last = chosen, chosen.Id
		isMystery = forced == "" and random:NextNumber() < SETTINGS.MysteryShare
	end
end

local function publish(open: boolean)
	local shown = if isMystery and not open then MYSTERY else current
	roundState:SetAttribute("TwistName", if shown then shown.Name else nil)
	roundState:SetAttribute("TwistText", if shown then shown.Text else nil)
end

local function runPowerCuts(cuts: { number }, twist: Twist)
	local startedAt = os.clock()
	for _, at in cuts do
		while os.clock() - startedAt < at do
			task.wait(0.2)
		end
		if current ~= twist or Round.phaseName() ~= "Main" then
			return
		end
		roundState:SetAttribute("PowerCut", true)
		local endsAt = os.clock() + SETTINGS.PowerCutTime
		while os.clock() < endsAt and Round.phaseName() == "Main" do
			task.wait(0.1)
		end
		roundState:SetAttribute("PowerCut", nil)
	end
end

function Twists.Start()
	Round.onPhase(function(phase)
		if phase == "Roles" then
			choose()
			publish(false)
		elseif phase == "Main" and current and current.PowerCuts then
			runPowerCuts(current.PowerCuts, current)
		elseif phase == "Reveal" then
			publish(true)
		elseif phase == "Lobby" or phase == "Waiting" then
			current, isMystery = nil, false
			publish(false)
		end
	end)
end

return Twists
