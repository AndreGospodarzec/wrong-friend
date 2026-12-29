--!strict
-- Progression: levels, rewards, achievements and goals, all in one list.
-- The server reads it to decide, and players' devices read it to show it. All numbers are first guesses.
--
-- FAIR PLAY: nothing here helps anyone win. Coins buy looks, levels unlock looks and titles.
-- Every reward is paid at the Reveal. During a round "you earned..." could give a role away.

export type Achievement = { Id: string, Name: string, Text: string, Stat: string, Amount: number, Coins: number, BadgeId: number? }
export type Goal = { Id: string, Text: string, Stat: string, Amount: number, Coins: number, Xp: number }

local Progression = {}

Progression.MaxLevel = 100

-- XP to get from this level to the next: 100, 125, 150 ... and never more than 600.
function Progression.need(level: number): number
	return math.min(100 + (level - 1) * 25, 600)
end

-- Returns the level, the XP into that level, and the XP that level needs.
function Progression.levelOf(xp: number): (number, number, number)
	local level, left = 1, math.max(0, xp)
	while level < Progression.MaxLevel and left >= Progression.need(level) do
		left -= Progression.need(level)
		level += 1
	end
	return level, math.min(left, Progression.need(level)), Progression.need(level)
end

-- What a round pays. Coins as in the Monetization Plan (40, 25, 5, 50).
Progression.Rewards = table.freeze({
	Finish = { Text = "Round played", Coins = 40, Xp = 50 },
	Win = { Text = "Your side won", Coins = 25, Xp = 50 },
	Job = { Text = "Jobs", Coins = 5, Xp = 10 },
	Escape = { Text = "Escaped", Coins = 5, Xp = 15 },
	RightName = { Text = "Named the Copycat", Coins = 10, Xp = 25 },
	Touch = { Text = "Touched the shadow", Coins = 10, Xp = 30 },
	Catch = { Text = "Friends caught", Coins = 5, Xp = 10 },
	Fool = { Text = "Fooled someone", Coins = 2, Xp = 5 },
	Guess = { Text = "Guessed the Copycat", Coins = 5, Xp = 15 },
	FirstOfDay = { Text = "First round today", Coins = 50, Xp = 25 },
	Level = { Text = "New level", Coins = 25, Xp = 0 }, -- for each level reached
})
Progression.MostFools = 5 -- paid for each round

-- Against being away from the keyboard: without any action you must have walked this far (in studs).
Progression.ActiveDistance = 80
Progression.ShortRound = 45 -- in seconds. A shorter round pays half of "Round played".

Progression.Achievements = {
	{ Id = "first_round", Name = "Welcome to the mall", Text = "Play a round", Stat = "Rounds", Amount = 1, Coins = 50 },
	{ Id = "regular", Name = "Regular customer", Text = "Play 25 rounds", Stat = "Rounds", Amount = 25, Coins = 150 },
	{ Id = "first_win", Name = "On the winning side", Text = "Win a round", Stat = "Wins", Amount = 1, Coins = 50 },
	{ Id = "winner", Name = "Hard to beat", Text = "Win 25 rounds", Stat = "Wins", Amount = 25, Coins = 250 },
	{ Id = "handy", Name = "Handy", Text = "Finish 10 jobs", Stat = "Jobs", Amount = 10, Coins = 75 },
	{ Id = "employee", Name = "Employee of the month", Text = "Finish 100 jobs", Stat = "Jobs", Amount = 100, Coins = 250 },
	{ Id = "all_jobs", Name = "Overtime", Text = "Finish all four jobs in one round", Stat = "AllJobs", Amount = 1, Coins = 100 },
	{ Id = "way_out", Name = "The way out", Text = "Escape 10 times", Stat = "Escapes", Amount = 10, Coins = 150 },
	{ Id = "sharp_eye", Name = "Sharp eye", Text = "Mark 50 people", Stat = "Marks", Amount = 50, Coins = 100 },
	{ Id = "detective", Name = "Detective", Text = "Name the right person in a Memory Check", Stat = "RightNames", Amount = 1, Coins = 100 },
	{ Id = "shadow_hunter", Name = "Shadow hunter", Text = "Touch the red shadow", Stat = "Touches", Amount = 1, Coins = 100 },
	{ Id = "face_thief", Name = "Face thief", Text = "Catch 10 friends as the Copycat", Stat = "Catches", Amount = 10, Coins = 150 },
	{ Id = "no_cracks", Name = "Not a single crack", Text = "Win as the Copycat without your mask cracking", Stat = "CleanWins", Amount = 1, Coins = 150 },
	{ Id = "trickster", Name = "Trickster", Text = "Fool 10 people as an Echo", Stat = "Fools", Amount = 10, Coins = 150 },
	{ Id = "both_sides", Name = "Both sides", Text = "Win as the Copycat and as a friend", Stat = "BothSides", Amount = 1, Coins = 100 },
	{ Id = "five_days", Name = "Old friend", Text = "Play on 5 different days", Stat = "Days", Amount = 5, Coins = 200 },
} :: { Achievement }

-- Goals don't need a certain role, because nobody chooses their role.
local DAILY: { Goal } = {
	{ Id = "rounds", Text = "Play 3 rounds", Stat = "Rounds", Amount = 3, Coins = 40, Xp = 40 },
	{ Id = "jobs", Text = "Finish 5 jobs", Stat = "Jobs", Amount = 5, Coins = 40, Xp = 40 },
	{ Id = "marks", Text = "Mark 8 people", Stat = "Marks", Amount = 8, Coins = 30, Xp = 30 },
	{ Id = "win", Text = "Win a round", Stat = "Wins", Amount = 1, Coins = 50, Xp = 40 },
	{ Id = "xp", Text = "Earn 300 XP in rounds", Stat = "RoundXp", Amount = 300, Coins = 40, Xp = 30 },
}
local WEEKLY: { Goal } = {
	{ Id = "rounds", Text = "Play 15 rounds", Stat = "Rounds", Amount = 15, Coins = 200, Xp = 150 },
	{ Id = "jobs", Text = "Finish 25 jobs", Stat = "Jobs", Amount = 25, Coins = 200, Xp = 150 },
	{ Id = "wins", Text = "Win 5 rounds", Stat = "Wins", Amount = 5, Coins = 250, Xp = 150 },
	{ Id = "marks", Text = "Mark 40 people", Stat = "Marks", Amount = 40, Coins = 150, Xp = 150 },
}

local function pick(from: { Goal }, count: number, seed: number): { Goal }
	local left, chosen = table.clone(from), {}
	local random = Random.new(seed)
	for _ = 1, count do
		table.insert(chosen, table.remove(left, random:NextInteger(1, #left)) :: Goal)
	end
	return chosen
end

-- Days and weeks change at midnight UTC, so it's the same moment for the whole world.
function Progression.dayOf(time: number): number
	return time // 86400
end

function Progression.weekOf(time: number): number
	return (time // 86400 + 3) // 7 -- Monday to Sunday
end

-- Everyone gets the same goals, so friends can do them together.
function Progression.dailyGoals(day: number): { Goal }
	return pick(DAILY, 3, day)
end

function Progression.weeklyGoals(week: number): { Goal }
	return pick(WEEKLY, 2, week * 7919)
end

return Progression
