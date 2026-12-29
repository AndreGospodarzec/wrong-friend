--!strict
-- Roles: picks the Copycat and remembers which group every starting player is in.
-- Everyone is always in exactly one group: Active, Escaped, Echo, Copycat or Left.
-- This stays on the server. Players' devices never receive this list.

local WinRule = require(script.Parent.WinRule)

export type Group = "Active" | "Escaped" | "Echo" | "Copycat" | "Left"

local Roles = {}
Roles.__index = Roles

-- chosen: who becomes the Copycat. Only used for testing with bots; normally chance decides.
function Roles.new(startingPlayers: { any }, random: Random, chosen: any?)
	local self = setmetatable({
		copycat = chosen or startingPlayers[random:NextInteger(1, #startingPlayers)],
		starting = #startingPlayers,
		groups = {} :: { [any]: Group },
		escaped = 0, -- never goes down, so an escaped friend who leaves still counts
		activeFriendsWhoLeft = 0,
		copycatTouched = false,
	}, Roles)
	for _, player in startingPlayers do
		self.groups[player] = if player == self.copycat then "Copycat" else "Active"
	end
	return self
end

export type Roster = typeof(Roles.new({}, Random.new()))

-- nil means: not part of this round.
function Roles.groupOf(self: Roster, player: any): Group?
	return self.groups[player]
end

-- Only an active friend can escape. Returns whether it happened.
function Roles.escape(self: Roster, player: any): boolean
	if self.groups[player] ~= "Active" then
		return false
	end
	self.groups[player] = "Escaped"
	self.escaped += 1
	return true
end

-- Only an active friend can be caught, and stays an Echo for the rest of the round.
function Roles.catch(self: Roster, player: any): boolean
	if self.groups[player] ~= "Active" then
		return false
	end
	self.groups[player] = "Echo"
	return true
end

-- The touch that ends a chase. Only an active friend can do it.
function Roles.touchCopycat(self: Roster, player: any): boolean
	if self.groups[player] ~= "Active" then
		return false
	end
	self.copycatTouched = true
	return true
end

function Roles.leave(self: Roster, player: any)
	local group = self.groups[player]
	if group == nil or group == "Left" then
		return
	end
	if group == "Active" then
		self.activeFriendsWhoLeft += 1
	end
	self.groups[player] = "Left"
end

function Roles.required(self: Roster): number
	return WinRule.required(self.starting, self.activeFriendsWhoLeft)
end

-- Everything WinRule needs to know.
function Roles.situation(self: Roster, timeUp: boolean, finishing: boolean): WinRule.Situation
	local active = 0
	for _, group in self.groups do
		if group == "Active" then
			active += 1
		end
	end
	return {
		active = active,
		escaped = self.escaped,
		required = self:required(),
		copycatTouched = self.copycatTouched,
		copycatLeft = self.groups[self.copycat] == "Left",
		timeUp = timeUp,
		finishing = finishing,
	}
end

return Roles
