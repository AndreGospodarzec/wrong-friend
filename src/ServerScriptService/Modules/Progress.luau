--!strict
-- Progress: pays coins and XP for a round, and keeps count for levels, achievements and goals.
-- It listens to what the server itself saw (Feats). A device can't report anything here except two
-- harmless wishes: its sound settings, and a guess who the Copycat is after escaping.
-- Everything is paid at the Reveal. During the round the notes stay on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progression = require(ReplicatedStorage.Shared.Progression)
local Analytics = require(script.Parent.Analytics)
local Bodies = require(script.Parent.Bodies)
local Feats = require(script.Parent.Feats)
local Inventory = require(script.Parent.Inventory)
local People = require(script.Parent.People)
local PlayerData = require(script.Parent.PlayerData)
local Round = require(script.Parent.Round)
local Twists = require(script.Parent.Twists)

local progressEvent = ReplicatedStorage.Shared.ProgressEvent
local roundState = ReplicatedStorage.Shared.RoundState
local REWARDS = Progression.Rewards
-- Which count of a round adds to which lifetime number.
local STATS = { Job = "Jobs", Mark = "Marks", Escape = "Escapes", Catch = "Catches", RightName = "RightNames", Touch = "Touches", Fool = "Fools" }
local PAID = { "Job", "Escape", "RightName", "Touch", "Catch", "Fool", "Guess" }

type Record = { role: string, counts: { [string]: number }, walked: number, place: Vector3?, guess: Player?, startedAt: number }
type Line = { Text: string, Coins: number, Xp: number }
export type Result = {
	Won: boolean,
	Active: boolean,
	Lines: { Line },
	Coins: number,
	Xp: number,
	XpBefore: number,
	XpAfter: number,
	Achievements: { string },
	Goals: { string },
}

local records: { [Player]: Record } = {}

local Progress = {}

local function add(numbers: { [string]: number }, name: string, amount: number)
	numbers[name] = (numbers[name] or 0) + amount
end

-- Puts today's and this week's goals in place. Old progress is thrown away without any punishment.
local function refreshGoals(profile: PlayerData.Profile, time: number)
	local day, week = Progression.dayOf(time), Progression.weekOf(time)
	if profile.Daily.Number ~= day then
		profile.Daily = { Number = day, Progress = {}, Done = {} }
	end
	if profile.Weekly.Number ~= week then
		profile.Weekly = { Number = week, Progress = {}, Done = {} }
	end
end

local function publicFacts(player: Player, profile: PlayerData.Profile)
	-- For the list of players. Nothing here says anything about a running round.
	player:SetAttribute("Level", (Progression.levelOf(profile.Xp)))
	player:SetAttribute("Wins", profile.Stats.Wins or 0)
	player:SetAttribute("Rounds", profile.Stats.Rounds or 0)
end

-- Tells a device its own progress.
function Progress.tell(player: Player)
	local profile = PlayerData.of(player)
	if profile and player.Parent == Players then
		refreshGoals(profile, os.time())
		progressEvent:FireClient(player, "State", {
			Xp = profile.Xp,
			Stats = profile.Stats,
			Achievements = profile.Achievements,
			Daily = profile.Daily,
			Weekly = profile.Weekly,
			Settings = profile.Settings,
			Saving = PlayerData.statusOf(player),
		})
	end
end

-- Works out everything one round gives, and puts it in the profile. Doesn't wait and sends nothing.
-- round: won, sideWon ("Friends" or "Copycat" or nil), seconds
function Progress.settle(profile: PlayerData.Profile, record: any, round: { won: boolean, seconds: number }, time: number): Result
	refreshGoals(profile, time)
	local counts = record.counts
	local acted = 0
	for _, count in counts do
		acted += count
	end
	local result: Result = {
		Won = round.won,
		Active = acted > 0 or record.walked >= Progression.ActiveDistance,
		Lines = {},
		Coins = 0,
		Xp = 0,
		XpBefore = profile.Xp,
		XpAfter = profile.Xp,
		Achievements = {},
		Goals = {},
	}
	if not result.Active then
		return result
	end
	local function pay(text: string, coins: number, xp: number)
		table.insert(result.Lines, { Text = text, Coins = coins, Xp = xp })
		result.Coins += coins
		result.Xp += xp
		profile.Coins += coins
		profile.Xp += xp
	end

	-- What happened in the round
	local share = if round.seconds < Progression.ShortRound then 0.5 else 1
	pay(REWARDS.Finish.Text, REWARDS.Finish.Coins * share, REWARDS.Finish.Xp * share)
	if round.won then
		pay(REWARDS.Win.Text, REWARDS.Win.Coins, REWARDS.Win.Xp)
	end
	for _, kind in PAID do
		local count = counts[kind] or 0
		if kind == "Fool" then
			count = math.min(count, Progression.MostFools)
		end
		if count > 0 then
			local reward = (REWARDS :: any)[kind]
			pay(if count > 1 then `{reward.Text} x{count}` else reward.Text, reward.Coins * count, reward.Xp * count)
		end
	end
	local gained: { [string]: number } = { Rounds = 1, RoundXp = result.Xp }
	for kind, stat in STATS do
		gained[stat] = counts[kind]
	end
	if (counts.Job or 0) >= 4 then
		gained.AllJobs = 1
	end
	if round.won then
		gained.Wins = 1
		gained[if record.role == "Copycat" then "CopycatWins" else "FriendWins"] = 1
		if record.role == "Copycat" and (counts.Cracked or 0) == 0 then
			gained.CleanWins = 1
		end
	end
	local today = Progression.dayOf(time)
	if profile.LastDay ~= today then
		profile.LastDay = today
		gained.Days = 1
		pay(REWARDS.FirstOfDay.Text, REWARDS.FirstOfDay.Coins, REWARDS.FirstOfDay.Xp)
	end
	for stat, amount in gained do
		add(profile.Stats, stat, amount)
	end
	if (profile.Stats.CopycatWins or 0) > 0 and (profile.Stats.FriendWins or 0) > 0 then
		profile.Stats.BothSides = 1
	end

	-- Goals
	for _, period in {
		{ own = profile.Daily, goals = Progression.dailyGoals(profile.Daily.Number), text = "Daily goal" },
		{ own = profile.Weekly, goals = Progression.weeklyGoals(profile.Weekly.Number), text = "Weekly goal" },
	} do
		for _, goal in period.goals do
			add(period.own.Progress, goal.Id, gained[goal.Stat] or 0)
			if not period.own.Done[goal.Id] and period.own.Progress[goal.Id] >= goal.Amount then
				period.own.Done[goal.Id] = true
				pay(`{period.text}: {goal.Text}`, goal.Coins, goal.Xp)
				table.insert(result.Goals, goal.Text)
			end
		end
	end

	-- Achievements, each once in a lifetime
	for _, achievement in Progression.Achievements do
		if not profile.Achievements[achievement.Id] and (profile.Stats[achievement.Stat] or 0) >= achievement.Amount then
			profile.Achievements[achievement.Id] = time
			pay(`Achievement: {achievement.Name}`, achievement.Coins, 0)
			table.insert(result.Achievements, achievement.Id)
		end
	end

	-- Levels last, because everything above gives XP
	local before, after = Progression.levelOf(result.XpBefore), Progression.levelOf(profile.Xp)
	if after > before then
		pay(`Level {after}`, REWARDS.Level.Coins * (after - before), 0)
	end
	profile.Stats.Level = after
	result.XpAfter = profile.Xp
	return result
end

local function awardRound()
	local winner, reason = roundState:GetAttribute("Winner"), roundState:GetAttribute("Reason")
	local copycat = Round.copycat()
	local twist = Twists.id()
	local finished = records
	records = {}
	for player, record in finished do
		local group = Round.groupOf(player)
		if player.Parent ~= Players or not group or group == "Left" then
			continue
		end
		if record.guess and record.guess == copycat then
			add(record.counts, "Guess", 1)
		end
		local round = {
			won = winner == (if record.role == "Copycat" then "Copycat" else "Friends"),
			seconds = os.clock() - record.startedAt,
		}
		PlayerData.whenReady(player, function(profile)
			local result = Progress.settle(profile, record, round, os.time())
			if player.Parent ~= Players then
				return
			end
			progressEvent:FireClient(player, "Result", result)
			Progress.tell(player)
			Inventory.tell(player)
			publicFacts(player, profile)
			if result.Active then
				Analytics.coins(player, result.Coins, profile.Coins, "Gameplay")
				Analytics.round(player, record.role, reason, twist, record.counts.Job or 0)
				Analytics.firstStep(player, if profile.Stats.Rounds == 1 then "First round finished" elseif profile.Stats.Rounds == 2 then "Second round finished" else "")
			end
		end)
		PlayerData.saveSoon(player)
	end
end

local function startRecords()
	records = {}
	local names = {}
	for _, person in People.list() do
		if Round.groupOf(person) then
			table.insert(names, person.DisplayName)
		end
	end
	for _, player in Players:GetPlayers() do
		local group = Round.groupOf(player)
		if group then
			records[player] = {
				role = if group == "Copycat" then "Copycat" else "Friend",
				counts = {},
				walked = 0,
				place = nil,
				guess = nil,
				startedAt = os.clock(),
			}
			progressEvent:FireClient(player, "Names", names) -- everyone who started, in the order they joined
			Analytics.firstStep(player, "First round started")
		end
	end
end

-- How far everyone walked, so that being away from the keyboard pays nothing.
local function measureWalks()
	for player, record in records do
		local body = Bodies.of(player)
		local place = if body then body:GetPivot().Position else nil
		if place and record.place then
			local step = ((place - record.place) * Vector3.new(1, 0, 1)).Magnitude
			if step < 40 then -- more than that was the game moving you
				record.walked += step
			end
		end
		record.place = place
	end
end

local SETTINGS: { [string]: (any) -> boolean } = {
	Music = function(value)
		return type(value) == "number" and value >= 0 and value <= 1
	end,
	Effects = function(value)
		return type(value) == "number" and value >= 0 and value <= 1
	end,
	Calm = function(value)
		return type(value) == "boolean"
	end,
}

local function onRequest(player: Player, what: any, name: any, value: any)
	if what == "Setting" and type(name) == "string" and SETTINGS[name] and SETTINGS[name](value) then
		PlayerData.whenReady(player, function(profile)
			profile.Settings[name] = value
		end)
	elseif what == "Guess" and type(name) == "string" then
		local record = records[player]
		if not record or record.guess or Round.groupOf(player) ~= "Escaped" or Round.phaseName() ~= "LightsOut" then
			return
		end
		for _, person in People.list() do
			if person ~= player and person.DisplayName == name and Round.groupOf(person) then
				record.guess = person
				progressEvent:FireClient(player, "Guessed", name)
				break
			end
		end
	elseif what == "State" then
		Progress.tell(player)
	end
end

function Progress.Start()
	Feats.listen(function(kind, player)
		local record = records[player]
		if record then
			add(record.counts, kind, 1)
			if kind == "Pick" then
				Analytics.firstStep(player, "First souvenir")
			elseif kind == "Job" then
				Analytics.firstStep(player, "First job")
			end
		end
	end)
	Round.onPhase(function(phase)
		if phase == "Roles" then
			startRecords()
		elseif phase == "Reveal" then
			awardRound()
		end
	end)
	PlayerData.onReady(function(player, profile)
		profile.Stats.Level = (Progression.levelOf(profile.Xp))
		publicFacts(player, profile)
		Progress.tell(player)
		Inventory.tell(player)
		Analytics.firstStep(player, "Joined")
	end)
	Players.PlayerRemoving:Connect(function(player)
		records[player] = nil
	end)
	People.listen(progressEvent, onRequest)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local phase = Round.phaseName()
			if phase == "Fountain" or phase == "Main" or phase == "LightsOut" then
				measureWalks()
			end
		end
	end)
end

return Progress
