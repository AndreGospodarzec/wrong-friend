--!strict
-- Analytics: sends counts to Roblox's own dashboard, so we can see where new players stop
-- and how coins flow. Roblox records nothing from Studio, so this only does something once the game
-- is on Roblox. Other modules never call AnalyticsService themselves.

local AnalyticsService = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")

local FIELD = Enum.AnalyticsCustomFieldKeys
-- Never change the order: the dashboard compares these numbers over time.
local FIRST_STEPS = { "Joined", "First round started", "First souvenir", "First job", "First round finished", "Second round finished" }

local Analytics = {}

local isOn = game.GameId ~= 0 and not RunService:IsStudio()

local function send(method: string, ...: any)
	if isOn then
		local ok, problem = pcall((AnalyticsService :: any)[method], AnalyticsService, ...)
		if not ok then
			warn(`[Wrong Friend] Analytics: {problem}`)
		end
	end
end

-- How far a new player gets. Roblox counts every step only once for each player.
function Analytics.firstStep(player: Player, name: string)
	local step = table.find(FIRST_STEPS, name)
	if step then
		send("LogOnboardingFunnelStepEvent", player, step, name)
	end
end

-- amount: more than 0 is earned, less than 0 is spent. balance is what is left afterwards.
function Analytics.coins(player: Player, amount: number, balance: number, reason: string, item: string?)
	if amount ~= 0 then
		send("LogEconomyEvent", player,
			if amount > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
			"Coins", math.abs(amount), balance, reason, item)
	end
end

-- One event for each player and round, with how it ended. The value is the number of finished jobs.
function Analytics.round(player: Player, role: string, reason: string, twist: string, jobs: number)
	send("LogCustomEvent", player, "RoundFinished", jobs, {
		[FIELD.CustomField01.Name] = `Role - {role}`,
		[FIELD.CustomField02.Name] = `End - {reason}`,
		[FIELD.CustomField03.Name] = `Twist - {twist}`,
	})
end

return Analytics
