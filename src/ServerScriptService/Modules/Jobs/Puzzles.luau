--!strict
-- Puzzles: makes a new random puzzle for a job.
-- The answers are sent to the player's device too, because they are what the mini-game shows
-- (the lights to repeat, the order to prepare). That way right and wrong can be shown at once.
-- The server still checks every move itself.

export type Puzzle = {
	Answers: { number },
	Tolerance: number, -- how far off an answer may be
	Ordered: boolean, -- whether the answers must come one after another
	Parts: { number }, -- how many answers come before each part of the puzzle
	BackOnMistake: boolean, -- a mistake goes back to the start of the part
	MinTime: number, -- in seconds, less than the mini-game's own animations take
	Show: any, -- what else the mini-game needs
}

local function shuffled(count: number, random: Random): { number }
	local list = table.create(count, 0)
	for index = 1, count do
		list[index] = index
	end
	random:Shuffle(list)
	return list
end

local Makers: { [string]: (Random) -> Puzzle } = {}

-- Three lights, then the same three and a fourth.
function Makers.ArcadeMachine(random)
	local lights = {}
	for index = 1, 4 do
		repeat
			lights[index] = random:NextInteger(1, 4)
		until lights[index] ~= lights[index - 1]
	end
	local answers = {}
	for _, length in { 3, 4 } do
		for index = 1, length do
			table.insert(answers, lights[index])
		end
	end
	return {
		Answers = answers,
		Tolerance = 0,
		Ordered = true,
		Parts = { 0, 3 },
		BackOnMistake = true,
		MinTime = 4,
		Show = { Lengths = { 3, 4 } },
	}
end

-- Three needles from 0 to 24. Every one starts well away from its place.
function Makers.Guitar(random)
	local answers, starts = {}, {}
	for index = 1, 3 do
		answers[index] = random:NextInteger(3, 21)
		repeat
			starts[index] = random:NextInteger(0, 24)
		until math.abs(starts[index] - answers[index]) >= 7
	end
	return {
		Answers = answers,
		Tolerance = 1,
		Ordered = false,
		Parts = { 0 },
		BackOnMistake = false,
		MinTime = 1,
		Show = { Starts = starts, Max = 24 },
	}
end

-- Four of the six ingredients.
function Makers.FoodOrder(random)
	local order = shuffled(6, random)
	return {
		Answers = { order[1], order[2], order[3], order[4] },
		Tolerance = 0,
		Ordered = true,
		Parts = { 0 },
		BackOnMistake = false,
		MinTime = 1,
		Show = {},
	}
end

-- Six pieces of clothing for three boxes. Every box gets two. Colours mean nothing.
function Makers.LostClothes(random)
	local patterns = shuffled(4, random)
	local answers = { 1, 1, 2, 2, 3, 3 }
	random:Shuffle(answers)
	local colors = {}
	for index = 1, #answers do
		colors[index] = random:NextInteger(1, 5)
	end
	return {
		Answers = answers,
		Tolerance = 0,
		Ordered = true,
		Parts = { 0 },
		BackOnMistake = false,
		MinTime = 2,
		Show = { Boxes = { patterns[1], patterns[2], patterns[3] }, Colors = colors },
	}
end

local Puzzles = {}

function Puzzles.make(jobId: string, random: Random): Puzzle
	return Makers[jobId](random)
end

return Puzzles
