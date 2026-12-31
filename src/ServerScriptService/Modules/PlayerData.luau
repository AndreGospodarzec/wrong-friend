--!strict
-- PlayerData: loads, keeps and saves what belongs to a player between visits.
--
-- How it stays safe:
--   One key for each player, "User_<id>", as Roblox recommends.
--   Only one server at a time may hold someone's data (the Lock). A second server waits, so two
--   servers can never overwrite each other. A lock that isn't renewed (a crashed server) runs out.
--   If loading fails, nothing is ever saved over the old data. It tries again in the background, and
--   everything earned meanwhile is added once the data is there (see whenReady).
--   Every write uses UpdateAsync and checks the lock first.
--
-- In a place that isn't on Roblox there are no data stores. Then the same code runs with a copy in
-- memory that is gone when the server stops, and the player is told that nothing is saved.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

export type Period = { Number: number, Progress: { [string]: number }, Done: { [string]: boolean } }
export type Profile = {
	Version: number,
	Coins: number,
	Xp: number,
	Owned: { [string]: boolean },
	Equipped: { [string]: string },
	Stats: { [string]: number },
	Achievements: { [string]: number }, -- when it was reached
	Daily: Period,
	Weekly: Period,
	LastDay: number,
	Settings: { [string]: any },
	Lock: { Server: string, At: number }?,
}
type Session = {
	profile: Profile?,
	status: "Loading" | "Ready" | "Lost",
	waiting: { (Profile) -> () },
	saving: boolean,
	savedAt: number,
	changed: boolean,
	leaving: boolean,
	planned: boolean, -- a save is already waiting for its turn
}
type Store = { UpdateAsync: (self: any, key: string, change: (any) -> any) -> any }

local STORE = "PlayerData"
local VERSION = 1
local AUTOSAVE = 180
local LOCK_LASTS = 600 -- longer than three autosaves
local TRIES = 5

local PlayerData = {}
PlayerData.isTemporary = false -- true: nothing is really saved
PlayerData.retryWait = 8 -- between tries when another server still holds the data
PlayerData.saveGap = 20 -- the shortest time between two early saves of one player

local serverId = HttpService:GenerateGUID(false)
local sessions: { [Player]: Session } = {}
local readyListeners: { (Player, Profile) -> () } = {}
local store: Store

-- Works like a data store, but only in this server's memory. Copies everything, like the real one.
function PlayerData.memoryStore(): any
	local values: { [string]: string } = {}
	local memory = { failures = 0, values = values }
	function memory.UpdateAsync(self: any, key: string, change: (any) -> any): any
		task.wait(0.05)
		if self.failures > 0 then
			self.failures -= 1
			error("Memory store: a failure for testing")
		end
		local result = change(if values[key] then HttpService:JSONDecode(values[key]) else nil)
		if result ~= nil then
			values[key] = HttpService:JSONEncode(result)
			return HttpService:JSONDecode(values[key])
		end
		return nil
	end
	return memory
end

---- What a profile looks like

local function newProfile(): Profile
	return {
		Version = VERSION,
		Coins = 0,
		Xp = 0,
		Owned = {},
		Equipped = {},
		Stats = {},
		Achievements = {},
		Daily = { Number = 0, Progress = {}, Done = {} },
		Weekly = { Number = 0, Progress = {}, Done = {} },
		LastDay = 0,
		Settings = {},
		Lock = nil,
	}
end

-- UPGRADES[1] turns a version 1 profile into version 2, and so on. Add one when the shape changes.
local UPGRADES: { (any) -> () } = {}

-- Brings old data up to date and fills in what is missing. Things this version doesn't know are kept.
function PlayerData.repair(data: any): Profile
	local result = if type(data) == "table" then data else {}
	while (tonumber(result.Version) or VERSION) < VERSION and UPGRADES[result.Version] do
		UPGRADES[result.Version](result)
		result.Version += 1
	end
	for name, normal in newProfile() :: any do
		if type(result[name]) ~= type(normal) then
			result[name] = normal
		end
	end
	for _, name in { "Coins", "Xp" } do
		local value = result[name]
		if value ~= value or value < 0 or value == math.huge then
			result[name] = 0
		end
		result[name] = math.floor(result[name])
	end
	for _, name in { "Daily", "Weekly" } do
		for field, normal in { Number = 0, Progress = {}, Done = {} } :: any do
			if type(result[name][field]) ~= type(normal) then
				result[name][field] = normal
			end
		end
	end
	return result
end

---- Loading and saving

-- "Ready" with the profile, "Locked" when another server holds it, "Newer" or "Failed".
local function tryLoad(player: Player): (string, Profile?)
	local answer = "Failed"
	local ok, result = pcall(function()
		return store:UpdateAsync(`User_{player.UserId}`, function(old: any)
			local lock = old and old.Lock
			if type(lock) == "table" and lock.Server ~= serverId and os.time() - (tonumber(lock.At) or 0) < LOCK_LASTS then
				answer = "Locked"
				return nil -- changes nothing
			elseif old and (tonumber(old.Version) or 0) > VERSION then
				answer = "Newer"
				return nil
			end
			answer = "Ready"
			local profile = PlayerData.repair(old)
			profile.Lock = { Server = serverId, At = os.time() }
			return profile, { player.UserId }
		end)
	end)
	if not ok then
		return "Failed", nil
	end
	return answer, if answer == "Ready" then result else nil
end

-- Writes the profile. Returns whether it worked. release: another server may have it from now on.
local function write(player: Player, session: Session, release: boolean): boolean
	local profile = session.profile
	if not profile or session.status ~= "Ready" then
		return false
	end
	while session.saving do
		task.wait() -- one write at a time, in order
	end
	session.saving = true
	session.changed = false
	local lost = false
	local worked = false
	for try = 1, TRIES do
		local ok = pcall(function()
			store:UpdateAsync(`User_{player.UserId}`, function(old: any)
				local lock = old and old.Lock
				if old and (type(lock) ~= "table" or lock.Server ~= serverId) then
					lost = true -- another server took over. Its data is newer than ours.
					return nil
				end
				lost = false
				profile.Lock = if release then nil else { Server = serverId, At = os.time() }
				return profile, { player.UserId }
			end)
		end)
		if ok then
			worked = not lost
			break
		elseif try < TRIES then
			task.wait(2 ^ (try - 1) * (0.5 + math.random() * 0.5))
		end
	end
	session.saving = false
	session.savedAt = os.clock()
	if lost then
		session.status = "Lost"
		warn(`[Wrong Friend] Another server holds the data of {player.UserId}, so this server stops saving it`)
	elseif not worked then
		session.changed = true
		warn(`[Wrong Friend] Couldn't save the data of {player.UserId}`)
	end
	return worked
end

local function load(player: Player)
	local session: Session = { profile = nil, status = "Loading", waiting = {}, saving = false, savedAt = 0, changed = false, leaving = false, planned = false }
	sessions[player] = session
	local tries = 0
	while player.Parent == Players and not session.leaving do
		local answer, profile = tryLoad(player)
		if profile then
			session.profile, session.status, session.savedAt = profile, "Ready", os.clock()
			for _, change in session.waiting do
				change(profile)
				session.changed = true
			end
			table.clear(session.waiting)
			for _, listener in readyListeners do
				task.spawn(listener, player, profile)
			end
			if session.leaving or player.Parent ~= Players then
				write(player, session, true) -- left while it was loading: give the lock back
			end
			return
		elseif answer == "Newer" then
			warn(`[Wrong Friend] The data of {player.UserId} is from a newer version of the game`)
			return
		end
		tries += 1
		task.wait(if answer == "Locked" then PlayerData.retryWait else math.min(30, 2 ^ tries) * (0.75 + math.random() * 0.5))
	end
end

local function leave(player: Player)
	local session = sessions[player]
	if session and not session.leaving then -- leaving and a closing server can both ask for this
		session.leaving = true
		write(player, session, true)
		if sessions[player] == session then
			sessions[player] = nil
		end
	end
end

---- For the other modules

-- The player's data, or nil while it isn't loaded. Change it only in PlayerData.change.
function PlayerData.of(player: Player): Profile?
	local session = sessions[player]
	return if session then session.profile else nil
end

-- Runs the function with the data now, or as soon as it's loaded. It must not wait.
function PlayerData.whenReady(player: Player, change: (Profile) -> ())
	local session = sessions[player]
	if not session then
		return
	elseif session.profile then
		change(session.profile)
		session.changed = true
	else
		table.insert(session.waiting, change)
	end
end

-- Calls the function with the player and the data every time someone's data has arrived.
function PlayerData.onReady(listener: (Player, Profile) -> ())
	table.insert(readyListeners, listener)
	for player, session in sessions do
		if session.profile then
			task.spawn(listener, player, session.profile)
		end
	end
end

-- Saves soon after something important, but not more often than every saveGap seconds. A save that
-- comes too early waits for its turn and then takes everything that changed meanwhile with it.
function PlayerData.saveSoon(player: Player)
	local session = sessions[player]
	if not session or not session.profile or session.planned then
		return
	end
	local early = PlayerData.saveGap - (os.clock() - session.savedAt)
	if early <= 0 then
		task.spawn(write, player, session, false)
		return
	end
	session.planned = true
	task.delay(early, function()
		session.planned = false
		if sessions[player] == session and not session.leaving and session.changed then
			write(player, session, false)
		end
	end)
end

-- "Saved", "NotSaved" (no data stores here) or "Trying"
function PlayerData.statusOf(player: Player): string
	local session = sessions[player]
	if PlayerData.isTemporary then
		return "NotSaved"
	end
	return if session and session.status == "Ready" then "Saved" else "Trying"
end

-- Only for tests: another store, and the inner functions.
PlayerData.testing = {
	setStore = function(new: any, newServerId: string?)
		store = new
		serverId = newServerId or serverId
	end,
	load = load,
	leave = leave,
	write = write,
	sessions = sessions,
}

function PlayerData.Start()
	local ok, result = pcall(function()
		assert(game.GameId ~= 0, "this place isn't on Roblox")
		return DataStoreService:GetDataStore(STORE)
	end)
	if ok then
		store = result :: any
	else
		store = PlayerData.memoryStore()
		PlayerData.isTemporary = true
		print("[Wrong Friend] Progress isn't saved here, because this place isn't on Roblox")
	end

	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerRemoving:Connect(leave)
	game:BindToClose(function()
		for player in table.clone(sessions) do
			task.spawn(leave, player)
		end
		-- Also waits for the ones that were already being saved.
		local startedAt = os.clock()
		while next(sessions) ~= nil and os.clock() - startedAt < 25 do
			task.wait()
		end
	end)
	task.spawn(function()
		task.wait(math.random() * 20)
		while true do
			task.wait(5)
			for player, session in sessions do
				-- Also without changes, because this renews the lock.
				if session.status == "Ready" and not session.saving and os.clock() - session.savedAt > AUTOSAVE then
					task.spawn(write, player, session, false)
				end
			end
		end
	end)
end

return PlayerData
