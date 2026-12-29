--!strict
-- Questions: picks the two questions of a Memory Check and keeps the right answers.
-- It only knows whom the suspect looks like, never whether they are real. So the choice of
-- questions can't give anything away.
--
-- What it asks about: souvenir, drink, first and last job, and the places on the shared list.
-- Others could have seen all of these. To add a kind of question, add an entry in `make`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local JobList = require(ReplicatedStorage.Shared.JobList)
local Notes = require(script.Parent.Parent.Notes)
local Sightings = require(script.Parent.Parent.Sightings)

local SETTINGS = GameSettings.Checks

export type Question = { Kind: string, Text: string, Options: { string }, Right: number }
type Fact = { kind: string, topic: string, text: string, answer: string, wrong: { string } }

local Questions = {}

local function stands(kind: string): { string }
	local items = {}
	for _, stand in workspace.Mall.Stands:GetChildren() do
		if stand:GetAttribute("Kind") == kind then
			table.insert(items, stand:GetAttribute("Item") :: string)
		end
	end
	return items
end

local function jobNotes(): { string }
	local names = {}
	for _, job in JobList do
		table.insert(names, job.Note)
	end
	return names
end

local function areas(): { string }
	local names = { "Fountain", "Balcony" }
	for _, room in workspace.Mall.Rooms:GetChildren() do
		table.insert(names, room.Name)
	end
	return names
end

local function toQuestion(fact: Fact, random: Random): Question
	local wrong = {}
	for _, value in fact.wrong do
		if value ~= fact.answer then
			table.insert(wrong, value)
		end
	end
	random:Shuffle(wrong)
	local options = { fact.answer }
	for index = 1, SETTINGS.AnswersPerQuestion - 1 do
		options[index + 1] = wrong[index]
	end
	random:Shuffle(options)
	return { Kind = fact.kind, Text = fact.text, Options = options, Right = table.find(options, fact.answer) :: number }
end

-- shown: whom the suspect looks like. area: where they stand now. asked: kinds used about them before.
function Questions.make(shown: Player, area: string, asked: { [string]: boolean }, random: Random): { Question }
	local now = workspace:GetServerTimeNow()
	local function isOld(at: number): boolean
		return now - at >= SETTINGS.MinFactAge
	end

	local fountain: { Fact }, newer: { Fact } = {}, {}
	local jobs: { Notes.Note } = {}
	for _, note in Notes.of(shown) do
		if note.kind == "Job" then
			table.insert(jobs, note)
		elseif isOld(note.at) then
			table.insert(fountain, {
				kind = note.kind,
				topic = note.kind,
				text = `Which {note.kind:lower()} did you take at the fountain?`,
				answer = note.value,
				wrong = stands(note.kind),
			})
		end
	end
	local first, last = jobs[1], jobs[#jobs]
	if last and isOld(last.at) then
		table.insert(newer, { kind = "LastJob", topic = "Job", text = "Which job did you finish last?", answer = last.value, wrong = jobNotes() })
	end
	if #jobs >= 2 and isOld(first.at) then
		table.insert(newer, { kind = "FirstJob", topic = "Job", text = "Which job did you finish first?", answer = first.value, wrong = jobNotes() })
	end
	-- Not when they stand in that area right now, because then everyone could read off the answer.
	local places = Sightings.placesOf(shown)
	local newest, before = places[1], places[2]
	if newest and isOld(newest.at) and newest.area ~= area then
		table.insert(newer, { kind = "LastPlace", topic = "Place", text = "Where did the list last show you?", answer = newest.area, wrong = areas() })
	end
	-- Not when both are the same area, because then the question would name its own answer.
	if before and before.area ~= area and before.area ~= newest.area then
		local others = areas()
		table.remove(others, table.find(others, newest.area)) -- it's in the question
		table.insert(newer, { kind = "PlaceBefore", topic = "Place", text = `Where did the list show you before the {newest.area}?`, answer = before.area, wrong = others })
	end

	-- Kinds that weren't used about this person yet go first.
	local function pick(pool: { Fact }): Fact?
		local fresh = {}
		for _, fact in pool do
			if not asked[fact.kind] then
				table.insert(fresh, fact)
			end
		end
		local from = if #fresh > 0 then fresh else pool
		return if #from > 0 then from[random:NextInteger(1, #from)] else nil
	end

	-- Newer facts first, and at most one fountain question if there is something newer.
	local questions: { Question } = {}
	local usedTopics: { [string]: boolean } = {}
	local fountainUsed = 0
	local fountainLimit = if #newer > 0 then SETTINGS.MaxFountainQuestions else SETTINGS.Questions
	for index = 1, SETTINGS.Questions do
		local pool: { Fact } = {}
		for _, fact in newer do
			if not usedTopics[fact.topic] then
				table.insert(pool, fact)
			end
		end
		if fountainUsed < fountainLimit and (index > 1 or #pool == 0) then
			for _, fact in fountain do
				if not usedTopics[fact.topic] then
					table.insert(pool, fact)
				end
			end
		end
		local fact = pick(pool)
		if fact then
			usedTopics[fact.topic] = true
			asked[fact.kind] = true
			if fact.topic == "Souvenir" or fact.topic == "Drink" then
				fountainUsed += 1
			end
			table.insert(questions, toQuestion(fact, random))
		end
	end
	return questions
end

return Questions
