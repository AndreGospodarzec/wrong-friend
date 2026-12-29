--!strict
-- GameSettings: every number that shapes a round of Wrong Friend, in one place.
-- Source: Game Design Document version 0.2. All values are first guesses for the greybox test.
-- Times are in seconds. Values that the design document hasn't decided yet (distances, speeds)
-- are added in the step that needs them.
-- Players' devices can read this file, so never put anything secret about a running round here.

local GameSettings = {
	Players = table.freeze({
		Min = 4,
		Target = 8,
		Max = 10,
	}),

	-- Test bots, only inside Roblox Studio. Published games never have any.
	Bots = table.freeze({
		FillTo = 6, -- bots join until this many take part. 0 means no bots, 10 is the most.
		MyRole = "Random", -- "Random", "Copycat" or "Friend": what you are when you test with bots
	}),

	-- Special rounds. The list is in the server's module Twists.
	Twists = table.freeze({
		Chance = 0.4, -- share of the rounds with a special rule. Never in someone's first round.
		MysteryShare = 0.2, -- share of those in which nobody is told the rule before the Reveal
		PowerCutTime = 10,
		Test = "", -- the Id of one twist, to always get it while testing. Empty in the real game.
	}),

	-- Length of each part of a round, in the order they happen.
	Phases = table.freeze({
		Lobby = 20,
		Roles = 10,
		Fountain = 20,
		Main = 140,
		LightsOut = 40,
		Reveal = 15,
	}),

	-- Rule D: required escapes = starting players x share, rounded up.
	Escape = table.freeze({
		RequiredShare = 0.5,
		MinRequired = 1, -- the number never drops below this when friends leave the game
		Exits = 2,
		StandTime = 3,
		ExitDistance = 7, -- in studs, how near an exit you must stand. First guess.
	}),

	-- Picking at the fountain. Everyone takes one souvenir and one drink.
	Fountain = table.freeze({
		TakeDistance = 9, -- in studs, how near a stand you must be. First guess.
		ItemShownTime = 4, -- how long the item is shown above your head (owner, 2026-12-28)
		WatchDistance = 60, -- in studs, from how far away it can be read. First guess.
	}),

	-- Rule A: the shared sightings list.
	Sightings = table.freeze({
		AppearDelay = 5,
		KeptPerName = 2,
		MarkCooldown = 3, -- per player
		MarkDistance = 100, -- in studs. First guess. Names above heads are readable this far too.
		NotSeenAfter = 45,
	}),

	-- Jobs: small mini-games in the shops. Only in the main part, and each job counts once per round.
	Jobs = table.freeze({
		Distance = 9, -- in studs, how near a station you must be. First guess.
		WalkAwayDistance = 12, -- in studs. Going farther than this stops the job.
		ReopenDelay = 0.5,
		ShownTime = 4, -- how long the finished job is shown above the head, like a souvenir
	}),

	-- Rules B and C: the Memory Check.
	Checks = table.freeze({
		JobsToEarn = 2,
		Distance = 12, -- in studs, how near a suspect you must be. First guess.
		NamingDistance = 30, -- in studs. They may walk a little while you pick a name.
		MaxHeld = 1,
		GroupCooldown = 15,
		Duration = 10,
		Questions = 2,
		AnswersPerQuestion = 4,
		MinFactAge = 10,
		MaxFountainQuestions = 1, -- only when a newer fact exists
	}),

	-- After a mask cracks.
	Chase = table.freeze({
		RightNameTime = 12,
		OtherwiseTime = 6, -- wrong name or "I don't know"
		NoCopyAfter = 15,
		HeadStart = 1, -- seconds in which a touch doesn't count yet, because the checker stands close
		Speed = 1.2, -- times the normal walking speed. First guess.
		PushDistance = 14, -- in studs
		PushSpeed = 45, -- in studs per second
		TouchDistance = 5, -- in studs
	}),

	Copycat = table.freeze({
		StudyTime = 5, -- total time near a player to unlock that face
		StudyDistance = 20, -- in studs. First guess, not from the design document.
		DisguiseTime = 45,
		DisguiseCooldown = 15,
		ChangeTime = 1.5,
		FadeTime = 3, -- when the copied friend escapes or leaves the game
		CatchTime = 1, -- how long the mask is raised
		CatchCooldown = 12,
		CatchDistance = 7, -- in studs, how near a friend must be to raise the mask. First guess.
		CatchReach = 9, -- in studs, how near they must still be when that time is over
		CatchSpeed = 0.5, -- times the normal speed while the mask is raised, so a friend can run
		CatchMissWait = 4, -- seconds to wait after a miss
	}),

	Echoes = table.freeze({
		DecoyTime = 8,
		DecoyCooldown = 20,
		FlickerTime = 3,
		FlickerCooldown = 20, -- first guess
		CrowdSize = 3, -- a decoy with this many people near it "draws a crowd"
		CrowdDistance = 20, -- in studs
		DecoysSmallGame = 1, -- decoys at the same time, up to SmallGameMax starting players
		DecoysLargeGame = 2,
		SmallGameMax = 6,
	}),
}

-- Frozen, so no other script can change a number by accident while the game runs.
return table.freeze(GameSettings)
