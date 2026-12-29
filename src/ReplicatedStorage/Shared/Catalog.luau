--!strict
-- Catalog: every item in the shop, in one list. The shop makes its cards from this list, and the
-- server will check prices against it. To add an item, copy one entry in ITEMS and change it.
--
-- Id            never change it once players can own the item, because saved data will use it
-- Type          what the item is (see TYPES). Decides where it's worn.
-- Currency      "Coins", "Robux" or "None". Robux items have no price here, because Roblox shows each
--               player their own price.
-- Availability  "Planned"  = not made yet, can't be bought. The shop says "Coming soon".
--               "Ready"    = finished, can be tried on, but not for sale yet
--               "OnSale"   = finished and for sale
--               "Retired"  = no longer sold, owners keep it
--               "Included" = everyone has it
-- Unlock        optional: what a player must reach before they can get the item. With Currency "None"
--               and "OnSale" it's a reward: everyone who has reached it owns the item.
-- Featured      optional: also shown on the Featured page
-- Default       optional: what you wear in this slot when nothing else is equipped
--
-- How a finished outfit or mask looks is in the Wardrobe module, under the same Id.
--
-- FAIR PLAY: a cosmetic must never show who the Copycat is or help anyone win. Before an item is
-- "OnSale", a disguise has to copy it, or it must never be seen during a round. Outfits and masks
-- are only worn in the lobby: the round gives everyone a new body in their own look.
-- All prices and unlock amounts below are first guesses.

export type Item = {
	Id: string,
	Name: string,
	Description: string,
	Category: string,
	Type: string,
	Rarity: string,
	Currency: string,
	Price: number?,
	RobuxId: number?, -- the pass or product ID from Roblox
	Availability: string,
	Unlock: { Stat: string, Amount: number, Text: string }?,
	Featured: boolean?,
	Default: boolean?,
	Preview: { Colors: { Color3 } }, -- main colour first
}

-- What the shop knows about one player. The server will send it.
export type PlayerState = {
	Coins: number,
	Owned: { [string]: boolean },
	Equipped: { [string]: string }, -- slot to item Id
	Stats: { [string]: number },
}

local rgb = Color3.fromRGB

-- Pages of the shop, in this order. Featured is filled from items that have Featured = true.
local CATEGORIES = {
	{ Id = "Featured", Name = "Featured" },
	{ Id = "Outfits", Name = "Outfits" },
	{ Id = "Masks", Name = "Masks" },
	{ Id = "Emotes", Name = "Emotes" },
	{ Id = "Victory", Name = "Victory" },
	{ Id = "Caught", Name = "Caught" },
	{ Id = "Titles", Name = "Titles" },
	{ Id = "Vip", Name = "VIP" },
	{ Id = "Coins", Name = "Coins" },
}

-- Slot = where the item is worn. One item per slot. Types without a slot can't be equipped.
local TYPES: { [string]: { Slot: string? } } = {
	Outfit = { Slot = "Outfit" },
	Mask = { Slot = "Mask" },
	Emote = { Slot = "Emote" },
	Victory = { Slot = "Victory" },
	Caught = { Slot = "Caught" },
	Title = { Slot = "Title" },
	Pass = {},
	CoinPack = {},
}

local RARITIES: { [string]: { Name: string, Color: Color3 } } = {
	Common = { Name = "Common", Color = rgb(150, 165, 205) },
	Rare = { Name = "Rare", Color = rgb(70, 190, 255) },
	Epic = { Name = "Epic", Color = rgb(190, 95, 255) },
	Legendary = { Name = "Legendary", Color = rgb(255, 195, 60) },
}

local ITEMS: { Item } = {
	-- Outfits
	{
		Id = "own_look",
		Name = "My own look",
		Description = "Your normal Roblox avatar.",
		Category = "Outfits",
		Type = "Outfit",
		Rarity = "Common",
		Currency = "None",
		Availability = "Included",
		Default = true,
		Preview = { Colors = { rgb(225, 230, 255), rgb(120, 140, 200) } },
	},
	{
		Id = "mall_shadow",
		Name = "Mall shadow",
		Description = "Midnight blue from head to toe. Worn in the lobby.",
		Category = "Outfits",
		Type = "Outfit",
		Rarity = "Common",
		Currency = "None",
		Availability = "Included",
		Preview = { Colors = { rgb(52, 46, 104), rgb(90, 80, 165) } },
	},
	{
		Id = "mall_guard",
		Name = "Mall guard",
		Description = "A night shift uniform with a torch on the belt.",
		Category = "Outfits",
		Type = "Outfit",
		Rarity = "Common",
		Currency = "Coins",
		Price = 500,
		Availability = "OnSale",
		Preview = { Colors = { rgb(60, 85, 150), rgb(255, 210, 90) } },
	},
	{
		Id = "neon_tracksuit",
		Name = "Neon tracksuit",
		Description = "Dark sportswear with glowing stripes. Worn in the lobby.",
		Category = "Outfits",
		Type = "Outfit",
		Rarity = "Rare",
		Currency = "Coins",
		Price = 700,
		Availability = "OnSale",
		Featured = true,
		Preview = { Colors = { rgb(45, 40, 95), rgb(80, 235, 255) } },
	},
	{
		Id = "arcade_champion",
		Name = "Arcade champion",
		Description = "A jacket covered in prize badges.",
		Category = "Outfits",
		Type = "Outfit",
		Rarity = "Epic",
		Currency = "Coins",
		Price = 1000,
		Availability = "OnSale",
		Unlock = { Stat = "Wins", Amount = 10, Text = "Win 10 rounds to unlock" },
		Preview = { Colors = { rgb(200, 60, 190), rgb(255, 225, 90) } },
	},
	{
		Id = "shop_mannequin",
		Name = "Shop mannequin",
		Description = "Smooth white plastic from head to toe.",
		Category = "Outfits",
		Type = "Outfit",
		Rarity = "Legendary",
		Currency = "Robux",
		Availability = "Planned",
		Featured = true,
		Preview = { Colors = { rgb(240, 240, 250), rgb(255, 195, 60) } },
	},
	-- Masks
	{
		Id = "cardboard_mask",
		Name = "Cardboard mask",
		Description = "Cut from a delivery box. The smile is marker pen. Worn in the lobby.",
		Category = "Masks",
		Type = "Mask",
		Rarity = "Common",
		Currency = "None",
		Availability = "Included",
		Preview = { Colors = { rgb(200, 155, 100) } },
	},
	{
		Id = "cracked_porcelain",
		Name = "Cracked porcelain",
		Description = "The white mask after one Memory Check too many.",
		Category = "Masks",
		Type = "Mask",
		Rarity = "Rare",
		Currency = "Coins",
		Price = 600,
		Availability = "OnSale",
		Preview = { Colors = { rgb(225, 235, 250) } },
	},
	{
		Id = "neon_grin",
		Name = "Neon grin",
		Description = "A dark mask with a smile made of light. Worn in the lobby.",
		Category = "Masks",
		Type = "Mask",
		Rarity = "Epic",
		Currency = "Coins",
		Price = 1000,
		Availability = "OnSale",
		Featured = true,
		Preview = { Colors = { rgb(255, 110, 215) } },
	},
	{
		Id = "golden_smile",
		Name = "Golden smile",
		Description = "Polished gold. It knows something you don't.",
		Category = "Masks",
		Type = "Mask",
		Rarity = "Legendary",
		Currency = "Robux",
		Availability = "Planned",
		Preview = { Colors = { rgb(255, 205, 80) } },
	},
	-- Emotes. Only in the lobby and at the Reveal.
	{
		Id = "big_wave",
		Name = "Big wave",
		Description = "Say hello across the mall.",
		Category = "Emotes",
		Type = "Emote",
		Rarity = "Common",
		Currency = "None",
		Availability = "Included",
		Preview = { Colors = { rgb(110, 225, 255) } },
	},
	{
		Id = "escalator_shuffle",
		Name = "Escalator shuffle",
		Description = "A dance that goes up and down on the spot.",
		Category = "Emotes",
		Type = "Emote",
		Rarity = "Rare",
		Currency = "Coins",
		Price = 800,
		Availability = "OnSale",
		Preview = { Colors = { rgb(120, 255, 190) } },
	},
	{
		Id = "point_out",
		Name = "Point",
		Description = "That one! Definitely that one.",
		Category = "Emotes",
		Type = "Emote",
		Rarity = "Common",
		Currency = "Coins",
		Price = 200,
		Availability = "OnSale",
		Preview = { Colors = { rgb(255, 205, 80) } },
	},
	{
		Id = "big_laugh",
		Name = "Big laugh",
		Description = "For when the Copycat was your best friend.",
		Category = "Emotes",
		Type = "Emote",
		Rarity = "Common",
		Currency = "Coins",
		Price = 300,
		Availability = "OnSale",
		Preview = { Colors = { rgb(255, 150, 90) } },
	},
	{
		Id = "loud_cheer",
		Name = "Loud cheer",
		Description = "Both fists in the air.",
		Category = "Emotes",
		Type = "Emote",
		Rarity = "Common",
		Currency = "Coins",
		Price = 300,
		Availability = "OnSale",
		Preview = { Colors = { rgb(90, 235, 150) } },
	},
	{
		Id = "disco_steps",
		Name = "Disco steps",
		Description = "A dance for the arcade floor.",
		Category = "Emotes",
		Type = "Emote",
		Rarity = "Rare",
		Currency = "Coins",
		Price = 700,
		Availability = "OnSale",
		Preview = { Colors = { rgb(255, 85, 205) } },
	},
	{
		Id = "mall_groove",
		Name = "Mall groove",
		Description = "You reached level 15, so dance like it.",
		Category = "Emotes",
		Type = "Emote",
		Rarity = "Epic",
		Currency = "None",
		Availability = "OnSale",
		Unlock = { Stat = "Level", Amount = 15, Text = "Reach level 15" },
		Preview = { Colors = { rgb(190, 95, 255) } },
	},
	-- Victory animations. Played at the Reveal.
	{
		Id = "confetti_pop",
		Name = "Confetti pop",
		Description = "Paper confetti when your side wins.",
		Category = "Victory",
		Type = "Victory",
		Rarity = "Common",
		Currency = "Coins",
		Price = 300,
		Availability = "OnSale",
		Preview = { Colors = { rgb(255, 205, 80) } },
	},
	{
		Id = "spotlight_bow",
		Name = "Spotlight bow",
		Description = "The lights go down and you take a bow.",
		Category = "Victory",
		Type = "Victory",
		Rarity = "Epic",
		Currency = "Coins",
		Price = 1000,
		Availability = "Planned",
		Unlock = { Stat = "Wins", Amount = 25, Text = "Win 25 rounds to unlock" },
		Featured = true,
		Preview = { Colors = { rgb(200, 130, 255) } },
	},
	-- Caught effects. They belong to the person who is caught, so they never point at the Copycat.
	{
		Id = "bubble_burst",
		Name = "Bubble burst",
		Description = "You vanish in a cloud of bubbles when you're caught.",
		Category = "Caught",
		Type = "Caught",
		Rarity = "Common",
		Currency = "Coins",
		Price = 200,
		Availability = "OnSale",
		Preview = { Colors = { rgb(110, 225, 255) } },
	},
	{
		Id = "glitch_out",
		Name = "Glitch out",
		Description = "You flicker like a broken screen when you're caught.",
		Category = "Caught",
		Type = "Caught",
		Rarity = "Rare",
		Currency = "Coins",
		Price = 300,
		Availability = "OnSale",
		Featured = true,
		Preview = { Colors = { rgb(255, 90, 205) } },
	},
	-- Titles. Shown above your name between rounds. They can only be earned.
	{
		Id = "title_shopper",
		Name = "Window shopper",
		Description = "For everyone who starts out.",
		Category = "Titles",
		Type = "Title",
		Rarity = "Common",
		Currency = "None",
		Availability = "OnSale",
		Unlock = { Stat = "Level", Amount = 2, Text = "Reach level 2" },
		Preview = { Colors = { rgb(150, 165, 205) } },
	},
	{
		Id = "title_regular",
		Name = "Regular",
		Description = "The guards know your name.",
		Category = "Titles",
		Type = "Title",
		Rarity = "Common",
		Currency = "None",
		Availability = "OnSale",
		Unlock = { Stat = "Level", Amount = 5, Text = "Reach level 5" },
		Preview = { Colors = { rgb(110, 225, 255) } },
	},
	{
		Id = "title_nightowl",
		Name = "Night owl",
		Description = "Still here after closing time.",
		Category = "Titles",
		Type = "Title",
		Rarity = "Rare",
		Currency = "None",
		Availability = "OnSale",
		Unlock = { Stat = "Level", Amount = 10, Text = "Reach level 10" },
		Preview = { Colors = { rgb(70, 190, 255) } },
	},
	{
		Id = "title_manager",
		Name = "Mall manager",
		Description = "You have the keys to everything.",
		Category = "Titles",
		Type = "Title",
		Rarity = "Epic",
		Currency = "None",
		Availability = "OnSale",
		Unlock = { Stat = "Level", Amount = 25, Text = "Reach level 25" },
		Preview = { Colors = { rgb(190, 95, 255) } },
	},
	{
		Id = "title_legend",
		Name = "Mall legend",
		Description = "They named a bench after you.",
		Category = "Titles",
		Type = "Title",
		Rarity = "Legendary",
		Currency = "None",
		Availability = "OnSale",
		Unlock = { Stat = "Level", Amount = 50, Text = "Reach level 50" },
		Preview = { Colors = { rgb(255, 195, 60) } },
	},
	{
		Id = "title_detective",
		Name = "Detective",
		Description = "You named the right person in a Memory Check.",
		Category = "Titles",
		Type = "Title",
		Rarity = "Rare",
		Currency = "None",
		Availability = "OnSale",
		Unlock = { Stat = "RightNames", Amount = 1, Text = "Name the Copycat in a Memory Check" },
		Preview = { Colors = { rgb(80, 235, 255) } },
	},
	{
		Id = "title_trickster",
		Name = "Trickster",
		Description = "Nobody trusts what they see any more.",
		Category = "Titles",
		Type = "Title",
		Rarity = "Rare",
		Currency = "None",
		Availability = "OnSale",
		Unlock = { Stat = "Fools", Amount = 10, Text = "Fool 10 people as an Echo" },
		Preview = { Colors = { rgb(255, 110, 215) } },
	},
	{
		Id = "title_overtime",
		Name = "Works overtime",
		Description = "All four jobs in one round.",
		Category = "Titles",
		Type = "Title",
		Rarity = "Rare",
		Currency = "None",
		Availability = "OnSale",
		Unlock = { Stat = "AllJobs", Amount = 1, Text = "Finish all four jobs in one round" },
		Preview = { Colors = { rgb(255, 205, 80) } },
	},
	-- VIP
	{
		Id = "vip",
		Name = "VIP pass",
		Description = "A name tag, an outfit and a lobby corner. Looks only.",
		Category = "Vip",
		Type = "Pass",
		Rarity = "Legendary",
		Currency = "Robux",
		Availability = "Planned",
		Preview = { Colors = { rgb(255, 205, 80) } },
	},
	-- Coin packs. The amounts are decided together with the round rewards.
	{
		Id = "coins_small",
		Name = "Small coin pack",
		Description = "A handful of coins. The amount isn't decided yet.",
		Category = "Coins",
		Type = "CoinPack",
		Rarity = "Common",
		Currency = "Robux",
		Availability = "Planned",
		Preview = { Colors = { rgb(255, 205, 80) } },
	},
	{
		Id = "coins_large",
		Name = "Large coin pack",
		Description = "A big bag of coins. The amount isn't decided yet.",
		Category = "Coins",
		Type = "CoinPack",
		Rarity = "Rare",
		Currency = "Robux",
		Availability = "Planned",
		Preview = { Colors = { rgb(255, 205, 80) } },
	},
}

local Catalog = {
	Categories = CATEGORIES,
	Rarities = RARITIES,
}

local byId: { [string]: Item } = {}
local order: { Item } = {}

-- Says what is wrong with an entry, or nil when it's fine.
function Catalog.problemWith(item: any): string?
	if type(item.Id) ~= "string" or not item.Id:match("^[a-z0-9_]+$") then
		return "Id must be small letters, numbers and _"
	elseif byId[item.Id] and byId[item.Id] ~= item then
		return "Id is used twice"
	elseif type(item.Name) ~= "string" or type(item.Description) ~= "string" then
		return "Name or Description is missing"
	elseif not TYPES[item.Type] then
		return "unknown Type"
	elseif not RARITIES[item.Rarity] then
		return "unknown Rarity"
	elseif not table.find({ "Included", "Planned", "Ready", "OnSale", "Retired" }, item.Availability) then
		return "unknown Availability"
	elseif type(item.Preview) ~= "table" or typeof(item.Preview.Colors[1]) ~= "Color3" then
		return "Preview needs at least one colour"
	end

	local categoryFound = false
	for _, category in CATEGORIES do
		categoryFound = categoryFound or (category.Id == item.Category and category.Id ~= "Featured")
	end
	if not categoryFound then
		return "unknown Category"
	end

	if item.Currency == "Coins" then
		if type(item.Price) ~= "number" or item.Price < 1 or item.Price % 1 ~= 0 then
			return "Price must be a whole number above 0"
		end
	elseif item.Currency == "Robux" then
		if item.Price ~= nil then
			return "Robux items take their price from Roblox, so leave Price out"
		elseif item.Availability == "OnSale" and type(item.RobuxId) ~= "number" then
			return "a Robux item on sale needs a RobuxId"
		end
	elseif item.Currency ~= "None" then
		return "unknown Currency"
	elseif item.Price ~= nil or (item.Availability ~= "Included" and not item.Unlock) then
		return "an item without a currency must be Included or have an Unlock"
	end

	local unlock = item.Unlock
	if unlock and not (type(unlock.Stat) == "string" and type(unlock.Amount) == "number" and type(unlock.Text) == "string") then
		return "Unlock needs Stat, Amount and Text"
	end
	return nil
end

-- A wrong entry is left out with a warning, so one typing mistake can't break the shop.
for _, item in ITEMS do
	local problem = Catalog.problemWith(item)
	if problem then
		warn(`[Wrong Friend] Catalog item "{item.Id}" is left out: {problem}`)
	else
		byId[item.Id] = item
		table.insert(order, item)
	end
end

function Catalog.get(id: string): Item?
	return byId[id]
end

function Catalog.inCategory(categoryId: string): { Item }
	local found = {}
	for _, item in order do
		if item.Category == categoryId or (categoryId == "Featured" and item.Featured) then
			table.insert(found, item)
		end
	end
	return found
end

function Catalog.slotOf(item: Item): string?
	return TYPES[item.Type].Slot
end

-- "Equipped", "Owned", "Locked", "Planned", "Ready", "Retired" or "ForSale"
function Catalog.statusOf(item: Item, state: PlayerState): string
	local slot = TYPES[item.Type].Slot
	local worn = slot and state.Equipped[slot]
	local earned = item.Currency == "None" and item.Availability == "OnSale" and item.Unlock ~= nil
		and (state.Stats[item.Unlock.Stat] or 0) >= item.Unlock.Amount
	if item.Availability == "Included" or state.Owned[item.Id] or earned then
		local isWorn = worn == item.Id or (worn == nil and item.Default == true)
		return if isWorn then "Equipped" else "Owned"
	elseif item.Availability == "Retired" then
		return "Retired"
	elseif item.Unlock and (state.Stats[item.Unlock.Stat] or 0) < item.Unlock.Amount then
		return "Locked"
	elseif item.Availability == "Planned" or item.Availability == "Ready" then
		return item.Availability
	end
	return "ForSale"
end

return Catalog
