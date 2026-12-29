--!strict
-- People: everyone who can take part in a round, real players and test bots alike.
-- The rules never ask which of the two someone is. A bot sends the same requests as a player's
-- device, through the same checks, and is told only what that device would be told.
--
-- A bot is a Humanoid in ReplicatedStorage.Bots without a body around it, only because that has a
-- Name, a DisplayName and can be sent to devices, like a Player. The module Bots makes them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

type Handler = (Player, ...any) -> ()

local bots: { Player } = {}
local looks: { [Player]: HumanoidDescription } = {}
local handlers: { [RemoteEvent]: Handler } = {}
local addedListeners: { (Player) -> () } = {}
local removingListeners: { (Player) -> () } = {}
local toldListener: ((Player, RemoteEvent, ...any) -> ())? = nil
local folder: Folder? = nil

local People = {}

function People.list(): { Player }
	local everyone = Players:GetPlayers()
	table.move(bots, 1, #bots, #everyone + 1, everyone)
	return everyone
end

function People.isBot(person: any): boolean
	return looks[person] ~= nil
end

-- Still in the game, not left.
function People.isHere(person: Player): boolean
	return person.Parent == Players or People.isBot(person)
end

-- Has their game finished loading?
function People.isReady(person: Player): boolean
	return People.isBot(person) or person.Presence == Enum.PlayerPresence.Connected
end

-- Use this for anything a device sends as "a person".
function People.isPerson(value: any): boolean
	return typeof(value) == "Instance" and (value:IsA("Player") or People.isBot(value))
end

-- The avatar of a bot
function People.lookOf(bot: Player): HumanoidDescription
	return looks[bot]
end

function People.onAdded(listener: (Player) -> ())
	table.insert(addedListeners, listener)
	Players.PlayerAdded:Connect(listener)
end

function People.onRemoving(listener: (Player) -> ())
	table.insert(removingListeners, listener)
	Players.PlayerRemoving:Connect(listener)
end

-- Sends a message to one person.
function People.send(remote: RemoteEvent, person: Player, ...: any)
	if not People.isBot(person) then
		remote:FireClient(person, ...)
	elseif toldListener then
		task.spawn(toldListener, person, remote, ...)
	end
end

-- Each device may send a short burst, and then a steady stream, through each remote. A person never
-- comes near this. A cheat that floods the server is simply not heard.
local BURST, PER_SECOND = 40, 15
local budgets: { [Player]: { [RemoteEvent]: { left: number, at: number } } } = {}

local function mayAsk(person: Player, remote: RemoteEvent): boolean
	local own = budgets[person] or {}
	budgets[person] = own
	local now = os.clock()
	local budget = own[remote] or { left = BURST, at = now }
	own[remote] = budget
	budget.left = math.min(BURST, budget.left + (now - budget.at) * PER_SECOND)
	budget.at = now
	if budget.left < 1 then
		return false
	end
	budget.left -= 1
	return true
end

Players.PlayerRemoving:Connect(function(player)
	budgets[player] = nil
end)

-- Listens to what people ask through this remote.
function People.listen(remote: RemoteEvent, handler: Handler)
	handlers[remote] = handler
	remote.OnServerEvent:Connect(function(player, ...)
		if player.Parent == Players and mayAsk(player, remote) then
			handler(player, ...)
		end
	end)
end

-- A bot asks for something, just like a device with FireServer.
function People.ask(bot: Player, remote: RemoteEvent, ...: any)
	local handler = handlers[remote]
	if handler and People.isBot(bot) then
		task.spawn(handler, bot, ...)
	end
end

-- Calls the function with the bot, the remote and the message for everything a bot is told.
function People.onBotTold(listener: (Player, RemoteEvent, ...any) -> ())
	toldListener = listener
end

function People.addBot(name: string, look: HumanoidDescription): Player
	if not folder then
		local new = Instance.new("Folder")
		new.Name = "Bots"
		new.Parent = ReplicatedStorage
		folder = new
	end
	local bot = Instance.new("Humanoid")
	bot.Name = name
	bot.DisplayName = name
	bot.Parent = folder
	local person = (bot :: any) :: Player
	looks[person] = look
	table.insert(bots, person)
	for _, listener in addedListeners do
		task.spawn(listener, person)
	end
	return person
end

function People.removeBot(bot: Player)
	local index = table.find(bots, bot)
	if not index then
		return
	end
	table.remove(bots, index)
	for _, listener in removingListeners do
		listener(bot)
	end
	looks[bot] = nil
	bot:Destroy()
end

return People
