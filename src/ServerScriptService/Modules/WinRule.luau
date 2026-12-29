--!strict
-- WinRule: the only code that may decide that a round is over (rule D).
-- It only looks at numbers, so every case can be tested without players or timers.

local GameSettings = require(game:GetService("ReplicatedStorage").Shared.GameSettings)

export type Situation = {
	active: number, -- friends who can still escape
	escaped: number, -- friends who got out, also if they left the game afterwards
	required: number, -- friends who must escape
	copycatTouched: boolean, -- a friend touched the unmasked Copycat
	copycatLeft: boolean, -- the Copycat left the game
	timeUp: boolean,
	finishing: boolean, -- a Check or chase is still running
}

export type Result = {
	winner: "Friends" | "Copycat" | "Nobody",
	reason: "Caught" | "Escaped" | "TooFewLeft" | "TimeUp" | "CopycatLeft",
}

local WinRule = {}

-- Half of the starting players, rounded up. One less for every active friend who left the game.
function WinRule.required(startingPlayers: number, activeFriendsWhoLeft: number): number
	local atStart = math.ceil(startingPlayers * GameSettings.Escape.RequiredShare)
	return math.max(GameSettings.Escape.MinRequired, atStart - activeFriendsWhoLeft)
end

-- Returns nil while the round goes on. The order is the order in the design document.
function WinRule.decide(now: Situation): Result?
	if now.copycatTouched then
		return { winner = "Friends", reason = "Caught" }
	elseif now.escaped >= now.required then
		return { winner = "Friends", reason = "Escaped" }
	elseif now.escaped + now.active < now.required then
		return { winner = "Copycat", reason = "TooFewLeft" }
	elseif now.timeUp and not now.finishing then
		return { winner = "Copycat", reason = "TimeUp" }
	elseif now.copycatLeft then
		return { winner = "Nobody", reason = "CopycatLeft" }
	end
	return nil
end

return WinRule
