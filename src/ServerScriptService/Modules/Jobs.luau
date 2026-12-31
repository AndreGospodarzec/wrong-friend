--!strict
-- Jobs: which player is doing which job, whether it's right, and who has finished what.
-- The server makes every puzzle and checks every move. A device can't say "I'm finished".
-- The Copycat and the friends get exactly the same messages, so a job never gives a role away.
--
-- For the Memory Check: Jobs.finishedBy(player) counts, and Jobs.onFinished tells when it goes up.
-- Two jobs earn a Check (GameSettings.Checks.JobsToEarn). The module Checks listens for that.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local JobList = require(ReplicatedStorage.Shared.JobList)
local Bodies = require(script.Parent.Bodies)
local Notes = require(script.Parent.Notes)
local People = require(script.Parent.People)
local Round = require(script.Parent.Round)
local Feats = require(script.Parent.Feats)
local Souvenirs = require(script.Parent.Souvenirs)
local Puzzles = require(script.Puzzles)

local jobEvent = ReplicatedStorage.Shared.JobEvent
local SETTINGS = GameSettings.Jobs

type Session = {
	number: number, -- so a late message about an older try is ignored
	job: JobList.Job,
	station: Model,
	puzzle: Puzzles.Puzzle,
	solved: { [number]: boolean },
	solvedCount: number,
	startedAt: number,
}
-- What a player did this round. Exists only while they may do jobs.
type Worker = { finished: { [string]: boolean }, count: number, session: Session?, tries: number, closedAt: number }

local random = Random.new()
local workers: { [Player]: Worker } = {}
local listeners: { (Player, number) -> () } = {}
local blocked: { [Player]: boolean } = {} -- in a Memory Check or a chase
local jobs: { [string]: JobList.Job } = {}
for _, job in JobList do
	jobs[job.Id] = job
end

local Jobs = { count = #JobList }

local function mayWork(player: Player): boolean
	local group = Round.groupOf(player)
	return People.isHere(player) and Round.phaseName() == "Main" and (group == "Active" or group == "Copycat")
end

local function isNear(player: Player, station: Model, distance: number): boolean
	local body = Bodies.of(player)
	local humanoid = body and body:FindFirstChildOfClass("Humanoid")
	if not body or not humanoid or humanoid.Health <= 0 then
		return false
	end
	local offset = body:GetPivot().Position - (station.PrimaryPart :: BasePart).Position
	return (offset * Vector3.new(1, 0, 1)).Magnitude <= distance and math.abs(offset.Y) < 8
end

-- The station lights up while anyone uses it. It never says who.
local function changeUsers(station: Model, by: number)
	station:SetAttribute("Users", math.max(0, (station:GetAttribute("Users") or 0) + by))
end

-- Stops the current job without counting it.
local function stop(player: Player, worker: Worker, reason: string?)
	local session = worker.session
	if not session then
		return
	end
	worker.session = nil
	worker.closedAt = os.clock()
	changeUsers(session.station, -1)
	Bodies.setPose(player, nil)
	if People.isHere(player) then
		People.send(jobEvent, player, "Stopped", session.number, reason)
	end
end

local function start(player: Player, worker: Worker, jobId: any)
	local job = if type(jobId) == "string" then jobs[jobId] else nil
	local station = job and workspace.Mall.Jobs:FindFirstChild(job.Id) :: Model?
	if not job or not station or worker.session or worker.finished[job.Id] or blocked[player] then
		return
	end
	if os.clock() - worker.closedAt < SETTINGS.ReopenDelay or not isNear(player, station, SETTINGS.Distance + 1) then
		return
	end
	worker.tries += 1
	local puzzle = Puzzles.make(job.Id, random)
	worker.session = {
		number = worker.tries,
		job = job,
		station = station,
		puzzle = puzzle,
		solved = {},
		solvedCount = 0,
		startedAt = os.clock(),
	}
	changeUsers(station, 1)
	Bodies.setPose(player, "Work") -- the same for the Copycat
	People.send(jobEvent, player, "Started", worker.tries, job.Id, puzzle.Show, puzzle.Answers, puzzle.Tolerance)
end

local function finish(player: Player, worker: Worker, session: Session)
	worker.session = nil
	worker.closedAt = os.clock()
	worker.finished[session.job.Id] = true
	worker.count += 1
	changeUsers(session.station, -1)
	Bodies.setPose(player, nil)
	session.station:SetAttribute("Finishes", (session.station:GetAttribute("Finishes") or 0) + 1)
	People.send(jobEvent, player, "Finished", session.number, session.job.Id, worker.count)
	Souvenirs.showItem(player, session.job.Note)
	Notes.add(player, "Job", session.job.Note, SETTINGS.ShownTime)
	Feats.report("Job", player)
	for _, listener in listeners do
		task.spawn(listener, player, worker.count)
	end
end

local function move(player: Player, worker: Worker, number: any, slot: any, value: any)
	local session = worker.session
	if not session or number ~= session.number then
		return -- about an older try
	end
	local puzzle = session.puzzle
	local answer = if type(slot) == "number" then puzzle.Answers[slot] else nil
	local isNext = not puzzle.Ordered or slot == session.solvedCount + 1
	if not answer or type(value) ~= "number" or session.solved[slot] or not isNext then
		stop(player, worker, "Something went wrong. Try again.") -- the game's own screen never sends this
		return
	end
	if not (math.abs(value - answer) <= puzzle.Tolerance) then
		-- A mistake. Some puzzles go back to the start of the part you're in.
		local from = 0
		for _, partStart in puzzle.Parts do
			if partStart <= session.solvedCount then
				from = partStart
			end
		end
		for done = from + 1, #puzzle.Answers do
			if puzzle.Ordered and puzzle.BackOnMistake and session.solved[done] then
				session.solved[done] = nil :: any
				session.solvedCount -= 1
			end
		end
		return
	end
	session.solved[slot] = true
	session.solvedCount += 1
	if session.solvedCount == #puzzle.Answers then
		if os.clock() - session.startedAt < puzzle.MinTime then
			stop(player, worker, "That was too fast. Try again.") -- no person can be this quick
		else
			finish(player, worker, session)
		end
	end
end

local function onRequest(player: Player, what: any, ...: any)
	local worker = workers[player]
	if not worker or not mayWork(player) then
		return
	end
	if what == "Start" then
		start(player, worker, (...))
	elseif what == "Move" then
		local session = worker.session
		if session and isNear(player, session.station, SETTINGS.WalkAwayDistance + 1) then
			move(player, worker, ...)
		end
	elseif what == "Stop" then
		stop(player, worker, nil)
	end
end

local function update()
	for player, worker in workers do
		if not mayWork(player) then
			stop(player, worker, if Round.phaseName() == "Main" then nil else "The shops are closed")
			workers[player] = nil
			if People.isHere(player) then
				People.send(jobEvent, player, "Closed")
			end
		elseif worker.session and not isNear(player, worker.session.station, SETTINGS.WalkAwayDistance) then
			stop(player, worker, "You walked away")
		end
	end
end

-- How many jobs this player has finished in this round.
function Jobs.finishedBy(player: Player): number
	local worker = workers[player]
	return if worker then worker.count else 0
end

-- Stops the current job and refuses new ones until it's set back.
function Jobs.setBlocked(player: Player, isBlocked: boolean)
	blocked[player] = isBlocked or nil :: any
	local worker = workers[player]
	if isBlocked and worker then
		stop(player, worker, nil)
	end
end

-- Calls the function with the player and their new total every time someone finishes a job.
function Jobs.onFinished(listener: (Player, number) -> ())
	table.insert(listeners, listener)
end

function Jobs.Start()
	People.listen(jobEvent, onRequest)
	Round.onPhase(function(phase)
		update()
		if phase == "Main" then
			for _, player in People.list() do
				if mayWork(player) then
					workers[player] = { finished = {}, count = 0, session = nil, tries = 0, closedAt = 0 }
					People.send(jobEvent, player, "Opened")
				end
			end
		end
	end)
	People.onRemoving(function(player)
		blocked[player] = nil
		local worker = workers[player]
		if worker then
			stop(player, worker, nil)
			workers[player] = nil
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			update()
		end
	end)
end

return Jobs
