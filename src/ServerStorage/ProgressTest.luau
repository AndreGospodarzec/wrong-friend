--!strict
-- ProgressTest: checks saving and rewards without real data stores. Run it on the server in a playtest:
--   print(require(game.ServerStorage.ProgressTest)())
-- It uses its own store in memory and never touches anyone's real data.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

return function(): string
	local PlayerData = require(ServerScriptService.Modules.PlayerData) :: any
	local Progress = require(ServerScriptService.Modules.Progress) :: any
	local Progression = require(ReplicatedStorage.Shared.Progression)
	local T = PlayerData.testing
	local player = Players:GetPlayers()[1]
	local key = `User_{player.UserId}`
	local results, wrong = {}, 0
	local function check(name: string, ok: any)
		if not ok then
			wrong += 1
		end
		table.insert(results, `{if ok then "ok   " else "WRONG"} {name}`)
	end
	local store = PlayerData.memoryStore()
	local function saved(): any
		local value = store.values[key]
		return if value then game:GetService("HttpService"):JSONDecode(value) else nil
	end
	T.setStore(store, "A")
	PlayerData.retryWait = 0.3

	-- Loading, waiting changes, saving
	task.spawn(T.load, player)
	PlayerData.whenReady(player, function(profile)
		profile.Coins += 70
	end)
	check("nothing is there before loading is done", PlayerData.of(player) == nil)
	task.wait(0.3)
	check("a change made while loading is kept", PlayerData.of(player).Coins == 70)
	check("the lock belongs to this server", saved().Lock.Server == "A")
	T.leave(player)
	check("leaving saves", saved().Coins == 70)
	check("leaving gives the lock back", saved().Lock == nil)

	-- Another server holds the data
	store:UpdateAsync(key, function(old)
		old.Lock = { Server = "B", At = os.time() }
		return old
	end)
	task.spawn(T.load, player)
	task.wait(0.5)
	check("waits while another server holds the data", PlayerData.of(player) == nil)
	store:UpdateAsync(key, function(old)
		old.Lock, old.Coins = nil, 90
		return old
	end)
	task.wait(0.6)
	check("loads the newest data afterwards", PlayerData.of(player) and PlayerData.of(player).Coins == 90)

	-- Another server took over: this one must not write any more
	store:UpdateAsync(key, function(old)
		old.Lock, old.Coins = { Server = "B", At = os.time() }, 500
		return old
	end)
	PlayerData.of(player).Coins = 1
	T.leave(player)
	check("never writes over another server's data", saved().Coins == 500 and saved().Lock.Server == "B")

	-- A crashed server's lock runs out
	store:UpdateAsync(key, function(old)
		old.Lock.At = os.time() - 3600
		return old
	end)
	T.load(player)
	check("an old lock runs out", PlayerData.of(player).Coins == 500)

	-- Failures
	PlayerData.of(player).Coins = 510
	store.failures = 2
	T.leave(player)
	check("saving tries again after failures", saved().Coins == 510 and store.failures == 0)
	store.failures = 1
	task.spawn(T.load, player)
	task.wait(0.3)
	check("a failed load gives no empty data", PlayerData.of(player) == nil and saved().Coins == 510)
	task.wait(3)
	check("a failed load tries again", PlayerData.of(player) and PlayerData.of(player).Coins == 510)
	T.leave(player)

	-- Early saves wait for their turn instead of being skipped
	local gap = PlayerData.saveGap
	PlayerData.saveGap = 1
	T.load(player)
	for coins = 601, 603 do
		PlayerData.whenReady(player, function(profile)
			profile.Coins = coins
		end)
		PlayerData.saveSoon(player)
	end
	task.wait(0.3)
	check("an early save waits", saved().Coins == 510)
	task.wait(1.2)
	check("an early save isn't lost, also without leaving", saved().Coins == 603 and saved().Lock ~= nil)
	PlayerData.whenReady(player, function(profile)
		profile.Coins = 604
	end)
	PlayerData.saveSoon(player)
	T.leave(player)
	task.wait(1.3)
	check("a waiting save doesn't take the lock back after leaving", saved().Coins == 604 and saved().Lock == nil)
	PlayerData.saveGap = gap

	-- Old, broken and newer data
	local repaired = PlayerData.repair({ Coins = -5, Xp = 0 / 0, Owned = "x", Daily = {}, Extra = 7 })
	check("broken data is repaired", repaired.Coins == 0 and repaired.Xp == 0 and type(repaired.Owned) == "table" and type(repaired.Daily.Done) == "table" and repaired.Extra == 7)
	store:UpdateAsync(key, function(old)
		old.Version = 99
		return old
	end)
	T.load(player)
	check("data from a newer version isn't touched", PlayerData.of(player) == nil and saved().Version == 99)
	T.sessions[player] = nil

	-- Rewards
	local day = 20000 * 86400
	local function record(role: string, counts: any, walked: number?): any
		return { role = role, counts = counts, walked = walked or 200 }
	end
	local profile = PlayerData.repair(nil)
	local away = Progress.settle(profile, record("Friend", {}, 3), { won = true, seconds = 200 }, day)
	check("being away pays nothing", not away.Active and profile.Coins == 0 and profile.Xp == 0)
	local first = Progress.settle(profile, record("Friend", { Job = 4, Escape = 1 }), { won = true, seconds = 200 }, day)
	check("the lines add up to the total", (function()
		local coins, xp = 0, 0
		for _, line in first.Lines do
			coins += line.Coins
			xp += line.Xp
		end
		return coins == first.Coins and xp == first.Xp and profile.Coins == coins and profile.Xp == xp
	end)())
	check("achievements are found", table.find(first.Achievements, "first_win") and table.find(first.Achievements, "all_jobs"))
	local second = Progress.settle(profile, record("Copycat", { Fool = 50 }), { won = true, seconds = 200 }, day)
	check("achievements are paid only once", not table.find(second.Achievements, "first_win"))
	check("both sides and a clean win", table.find(second.Achievements, "both_sides") and table.find(second.Achievements, "no_cracks"))
	local fools, days = 0, 0
	for _, line in second.Lines do
		fools += if line.Text:find("Fooled", 1, true) then line.Coins else 0
		days += if line.Text:find("today", 1, true) then 1 else 0
	end
	check("fooling is limited", fools == Progression.Rewards.Fool.Coins * Progression.MostFools)
	check("first round of the day only once", days == 0)
	local daily = profile.Daily
	Progress.settle(profile, record("Friend", {}), { won = false, seconds = 200 }, day + 86400)
	check("goals are new on a new day", profile.Daily ~= daily and profile.Stats.Days == 2)
	local short = Progress.settle(PlayerData.repair(nil), record("Friend", {}), { won = false, seconds = 10 }, day)
	check("a very short round pays half", short.Lines[1].Coins == 20)
	local level, into, need = Progression.levelOf(100)
	check("levels", level == 2 and into == 0 and need == 125 and Progression.levelOf(99) == 1 and Progression.levelOf(1e9) == 100)

	return `{#results - wrong} of {#results} right\n` .. table.concat(results, "\n")
end
