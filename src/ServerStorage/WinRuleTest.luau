--!strict
-- WinRuleTest: checks rule D against the tables in the design document. Not used by the game.
-- Run it on the server during a playtest: return require(game.ServerStorage.WinRuleTest)()
-- The expected numbers are typed in from the design document, not calculated.

local Modules = game:GetService("ServerScriptService").Modules
local Roles = require(Modules.Roles)
local WinRule = require(Modules.WinRule)

-- starting players = { friends, must escape, catches the Copycat needs }
local TABLE = {
	[4] = { 3, 2, 2 },
	[5] = { 4, 3, 2 },
	[6] = { 5, 3, 3 },
	[7] = { 6, 4, 3 },
	[8] = { 7, 4, 4 },
	[9] = { 8, 5, 4 },
	[10] = { 9, 5, 5 },
}

return function()
	local checks, failures = 0, {}
	local function check(name: string, actual: any, expected: any)
		checks += 1
		if actual ~= expected then
			table.insert(failures, `{name}: expected {expected}, got {actual}`)
		end
	end

	local function newRound(size: number)
		local names = {}
		for i = 1, size do
			names[i] = `P{i}`
		end
		local roster = Roles.new(names, Random.new(size))
		local friends = {}
		for _, name in names do
			if name ~= roster.copycat then
				table.insert(friends, name)
			end
		end
		return roster, friends
	end
	local function reason(roster, timeUp: boolean?, finishing: boolean?): string
		local result = WinRule.decide(roster:situation(timeUp == true, finishing == true))
		return if result then `{result.winner}/{result.reason}` else "goes on"
	end

	for size, row in TABLE do
		local friendCount, mustEscape, catches = row[1], row[2], row[3]

		local roster, friends = newRound(size)
		check(`{size}: friends`, #friends, friendCount)
		check(`{size}: must escape`, roster:required(), mustEscape)
		check(`{size}: start`, reason(roster), "goes on")

		-- escaping: one short goes on, the last one wins
		for i = 1, mustEscape - 1 do
			roster:escape(friends[i])
		end
		check(`{size}: one escape short`, reason(roster), "goes on")
		check(`{size}: one escape short, time up`, reason(roster, true), "Copycat/TimeUp")
		roster:escape(friends[mustEscape])
		check(`{size}: enough escapes`, reason(roster), "Friends/Escaped")
		check(`{size}: enough escapes as time runs out`, reason(roster, true), "Friends/Escaped")

		-- catching: one short goes on, the last one wins
		roster, friends = newRound(size)
		for i = 1, catches - 1 do
			roster:catch(friends[i])
		end
		check(`{size}: one catch short`, reason(roster), "goes on")
		roster:catch(friends[catches])
		check(`{size}: enough catches`, reason(roster), "Copycat/TooFewLeft")

		-- one active friend leaves: one escape fewer, same number of catches
		roster, friends = newRound(size)
		roster:leave(friends[#friends])
		check(`{size}: must escape after a friend left`, roster:required(), mustEscape - 1)
		check(`{size}: goes on after a friend left`, reason(roster), "goes on")
		for i = 1, catches - 1 do
			roster:catch(friends[i])
		end
		check(`{size}: friend left, one catch short`, reason(roster), "goes on")
		roster:catch(friends[catches])
		check(`{size}: friend left, enough catches`, reason(roster), "Copycat/TooFewLeft")

		-- an Echo leaves: nothing changes
		roster, friends = newRound(size)
		roster:catch(friends[1])
		roster:leave(friends[1])
		check(`{size}: must escape after an Echo left`, roster:required(), mustEscape)

		-- an escaped friend leaves: still counts as escaped
		roster, friends = newRound(size)
		roster:escape(friends[1])
		roster:leave(friends[1])
		check(`{size}: escaped friend left, must escape`, roster:required(), mustEscape)
		for i = 2, mustEscape do
			roster:escape(friends[i])
		end
		check(`{size}: escaped friend who left counts`, reason(roster), "Friends/Escaped")

		-- the Copycat leaves
		roster, friends = newRound(size)
		roster:leave(roster.copycat)
		check(`{size}: Copycat left`, reason(roster), "Nobody/CopycatLeft")

		-- everyone but one friend leaves: the number stops at 1 and that friend can still win
		roster, friends = newRound(size)
		for i = 2, #friends do
			roster:leave(friends[i])
		end
		check(`{size}: number never drops below 1`, roster:required(), 1)
		check(`{size}: last friend goes on`, reason(roster), "goes on")
		roster:leave(friends[1])
		check(`{size}: all friends left`, reason(roster), "Copycat/TooFewLeft")
	end

	-- who may do what
	local roster, friends = newRound(8)
	check("Copycat can't escape", roster:escape(roster.copycat), false)
	check("Copycat can't be caught", roster:catch(roster.copycat), false)
	roster:catch(friends[1])
	check("Echo can't escape", roster:escape(friends[1]), false)
	check("Echo can't be caught twice", roster:catch(friends[1]), false)
	check("Echo can't end a chase", roster:touchCopycat(friends[1]), false)
	roster:escape(friends[2])
	check("can't escape twice", roster:escape(friends[2]), false)
	check("escaped friend can't be caught", roster:catch(friends[2]), false)
	roster:leave(friends[3])
	roster:leave(friends[3])
	check("leaving counts once", roster:required(), 3)
	check("someone who left can't escape", roster:escape(friends[3]), false)
	check("stranger isn't in the round", roster:groupOf("Stranger"), nil)

	-- time and chases
	roster, friends = newRound(8)
	check("time up waits for a chase", reason(roster, true, true), "goes on")
	check("time up after the chase", reason(roster, true, false), "Copycat/TimeUp")
	roster:touchCopycat(friends[1])
	check("touch after time ran out", reason(roster, true, true), "Friends/Caught")
	for i = 2, 5 do
		roster:catch(friends[i])
	end
	check("touch comes before the catches", reason(roster), "Friends/Caught")

	return { checks = checks, failed = #failures, failures = failures }
end
