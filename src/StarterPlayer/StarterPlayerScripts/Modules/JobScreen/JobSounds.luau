--!strict
-- JobSounds: the sounds of the job window and of messages. Only the player doing the job hears them, so they never
-- tell others where someone is. All come from Roblox's own library (Roblox, Pro Sound Effects, APM).

local SoundService = game:GetService("SoundService")

local Options = require(script.Parent.Parent.Options)

local IDS = {
	Tone = "rbxassetid://9113867368",
	Click = "rbxassetid://15675059323",
	Whoosh = "rbxassetid://9113840530",
	GuitarTune = "rbxassetid://9044737933",
	Boom = "rbxassetid://9125484511",
	Heart = "rbxassetid://9043365842",
	FriendsWin = "rbxassetid://136010378542579",
	CopycatWins = "rbxassetid://82529636953463",
}

local JobSounds = {}

local sounds: { [string]: Sound } = {}

local function play(name: string, volume: number, speed: number, longest: number?)
	local sound = sounds[name]:Clone() -- a copy, so quick sounds don't cut each other off
	sound.Volume = volume
	sound.PlaybackSpeed = speed
	sound.PlayOnRemove = false
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound.Parent = SoundService
	sound:Play()
	task.delay(longest or 6, sound.Destroy, sound)
end

-- A note some half steps above the lowest one
function JobSounds.note(halfSteps: number, volume: number?)
	play("Tone", volume or 0.5, 0.6 * 2 ^ (halfSteps / 12))
end

function JobSounds.click()
	play("Click", 0.5, 1)
end

function JobSounds.whoosh()
	play("Whoosh", 0.6, 2.2)
end

-- A deep hit, for the big moments
function JobSounds.boom()
	play("Boom", 0.55, 1.15)
end

-- The short music when it is clear who won
function JobSounds.ending(friendsWon: boolean)
	play(if friendsWon then "FriendsWin" else "CopycatWins", 0.5, 1, 14)
end

-- A heartbeat for some seconds
function JobSounds.heart(seconds: number)
	local sound = sounds.Heart
	sound.Volume = 0.8
	sound.TimePosition = 0
	sound:Play()
	task.delay(seconds, sound.Stop, sound)
end

function JobSounds.wrong()
	JobSounds.note(-5, 0.45)
	task.delay(0.12, JobSounds.note, -8, 0.45)
end

function JobSounds.done(jobId: string)
	if jobId == "Guitar" then
		play("GuitarTune", 0.5, 1)
		return
	end
	for index, step in { 0, 4, 7, 12 } do
		task.delay((index - 1) * 0.09, JobSounds.note, step, 0.5)
	end
end

for name, id in IDS do
	local sound = Instance.new("Sound")
	sound.Name = `Job{name}`
	sound.SoundId = id
	sound.SoundGroup = Options.EffectsGroup
	sound.Parent = SoundService -- loads it now, so the first one isn't late
	sounds[name] = sound
end

return JobSounds
