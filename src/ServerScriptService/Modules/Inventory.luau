--!strict
-- Inventory: what every player owns and has equipped, and buying with coins. Only this module
-- changes it. A device can only ask to buy, put on or take off an item by its Id. It never says what
-- it owns, what something costs or how many coins it has. Everything is kept in PlayerData.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Analytics = require(script.Parent.Analytics)
local People = require(script.Parent.People)
local PlayerData = require(script.Parent.PlayerData)
local shopState = ReplicatedStorage.Shared.ShopState
local equipItem = ReplicatedStorage.Shared.EquipItem
local buyItem = ReplicatedStorage.Shared.BuyItem

local listeners: { (Player) -> () } = {}

local Inventory = {}

function Inventory.stateOf(player: Player): Catalog.PlayerState?
	local profile = PlayerData.of(player)
	return if profile
		then { Coins = profile.Coins, Owned = profile.Owned, Equipped = profile.Equipped, Stats = profile.Stats }
		else nil
end

-- Tells a device what its player has now.
function Inventory.tell(player: Player)
	local state = Inventory.stateOf(player)
	if state and People.isHere(player) and not People.isBot(player) then
		shopState:FireClient(player, state)
	end
end

-- The id of what is worn in a slot, if it's really allowed.
function Inventory.wornBy(player: Player, slot: string): string?
	local state = Inventory.stateOf(player)
	local id = state and state.Equipped[slot]
	local item = id and Catalog.get(id)
	return if state and item and Catalog.statusOf(item, state) == "Equipped" then id else nil
end

-- Calls the function with the player every time they put something on or take it off.
function Inventory.onEquipped(listener: (Player) -> ())
	table.insert(listeners, listener)
end

local function changed(player: Player)
	Inventory.tell(player)
	for _, listener in listeners do
		task.spawn(listener, player)
	end
end

-- Returns whether it was allowed.
function Inventory.setWorn(player: Player, itemId: any, wear: any): boolean
	local state = Inventory.stateOf(player)
	local item = if type(itemId) == "string" then Catalog.get(itemId) else nil
	local slot = item and Catalog.slotOf(item)
	if not state or not item or not slot or type(wear) ~= "boolean" then
		return false
	end
	local status = Catalog.statusOf(item, state)
	if status ~= (if wear then "Owned" else "Equipped") or (item.Default and not wear) then
		return false
	end
	PlayerData.whenReady(player, function(profile)
		-- Putting on the default item simply means taking off the other one.
		profile.Equipped[slot] = if wear and not item.Default then item.Id else nil :: any
	end)
	changed(player)
	return true
end

-- Buys an item with coins. Nothing in here waits, so a double click can't pay or get it twice.
-- Returns whether it was bought, and why not.
function Inventory.buy(player: Player, itemId: any): (boolean, string?)
	local state = Inventory.stateOf(player)
	local item = if type(itemId) == "string" then Catalog.get(itemId) else nil
	if not state then
		return false, "Your data is still loading"
	elseif not item then
		return false, nil
	elseif item.Currency ~= "Coins" or Catalog.statusOf(item, state) ~= "ForSale" then
		return false, nil
	end
	local price = item.Price :: number
	if state.Coins < price then
		return false, "Not enough coins"
	end
	local slot = Catalog.slotOf(item)
	PlayerData.whenReady(player, function(profile)
		profile.Coins -= price
		profile.Owned[item.Id] = true
		if slot then
			profile.Equipped[slot] = item.Id
		end
		Analytics.coins(player, -price, profile.Coins, "Shop", item.Id)
	end)
	PlayerData.saveSoon(player)
	changed(player)
	return true, nil
end

function Inventory.Start()
	PlayerData.onReady(function(player, profile)
		-- An item that was renamed or taken away must not stay in a slot.
		for slot, id in table.clone(profile.Equipped) do
			local item = Catalog.get(id)
			if not item or Catalog.slotOf(item) ~= slot then
				profile.Equipped[slot] = nil
			end
		end
		changed(player)
	end)
	People.listen(equipItem, Inventory.setWorn)
	People.listen(buyItem, function(player, itemId)
		local bought, reason = Inventory.buy(player, itemId)
		if bought or reason then
			buyItem:FireClient(player, bought, itemId, reason)
		end
	end)
end

return Inventory
