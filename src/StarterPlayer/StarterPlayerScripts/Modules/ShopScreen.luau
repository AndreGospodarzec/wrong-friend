--!strict
-- ShopScreen: the shop button and the shop itself.
-- It shows what is in the Catalog and what this player owns. It never decides what someone owns or
-- how many coins they have: the server sends that. Equipping is only a request to the server.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog"))
local roundState = Shared:WaitForChild("RoundState")
local Wardrobe = require(Shared:WaitForChild("Wardrobe"))
local Moves = require(Shared:WaitForChild("Moves"))
local roleGiven = Shared:WaitForChild("RoleGiven") :: RemoteEvent
local shopState = Shared:WaitForChild("ShopState") :: RemoteEvent
local equipItem = Shared:WaitForChild("EquipItem") :: RemoteEvent
local buyItem = Shared:WaitForChild("BuyItem") :: RemoteEvent
local JobSounds = require(script.Parent.JobScreen.JobSounds)
local ShopLook = require(script.ShopLook)
local ShopPreview = require(script.ShopPreview)
local Toast = require(script.Parent.Toast)

local make, text, C = ShopLook.make, ShopLook.text, ShopLook.Colors
local GAP = 8

local state: Catalog.PlayerState = { Coins = 0, Owned = {}, Equipped = {}, Stats = {} }
local categoryId = "Featured"
local selected: Catalog.Item = Catalog.inCategory("Featured")[1]
local isOpen = false
local sureAbout: string? = nil -- the item you pressed "Buy" for once
local myRole: string? = nil

local gui: ScreenGui
local area: Frame -- the part of the screen that isn't under a phone's notch or Roblox's own buttons
local openButton: TextButton
local dim: TextButton

-- The parts of the shop that change while it's open. Made again when the screen changes size.
local view: {
	Panel: Frame,
	Scale: UIScale,
	FullScale: number,
	Close: TextButton,
	Coins: TextLabel,
	Tabs: { [string]: (boolean) -> () },
	List: ScrollingFrame,
	ListWidth: number,
	Small: boolean,
	Cards: { [string]: { (boolean) -> () } },
	ShowDetails: () -> (),
}? = nil

local ShopScreen = {}

local BADGES = {
	Equipped = { Text = "Equipped", Color = C.Green },
	Owned = { Text = "Owned", Color = C.Cyan },
	Locked = { Text = "Locked", Color = C.SoftText },
	Planned = { Text = "Coming soon", Color = C.Violet },
	Ready = { Text = "Try it on", Color = C.Pink },
}

local function withCommas(number: number): string
	local result = tostring(number):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (result:gsub("^,", ""))
end

-- What the big button says, and whether it can be pressed.
function ShopScreen.buttonFor(item: Catalog.Item, player: Catalog.PlayerState): (string, boolean)
	local status = Catalog.statusOf(item, player)
	if status == "Equipped" then
		if item.Default then
			return "Equipped", false
		end
		return "Take off", true
	elseif status == "Owned" then
		return if Catalog.slotOf(item) then "Equip" else "Owned", Catalog.slotOf(item) ~= nil
	elseif status == "Retired" then
		return "No longer sold", false
	elseif item.Availability == "Planned" then
		return "Coming soon", false
	elseif item.Availability == "Ready" then
		return "Not for sale yet", false
	elseif status == "Locked" then
		return "Locked", false
	elseif item.Currency == "Robux" then
		return "See price", true
	elseif item.Currency == "Coins" then
		local price = item.Price :: number
		if player.Coins < price then
			return `{withCommas(price - player.Coins)} more coins needed`, false
		end
		return `Buy for {withCommas(price)}`, true
	end
	return "Get it", true
end

local function noteFor(item: Catalog.Item): string
	local lines = {}
	if Catalog.statusOf(item, state) == "Locked" then
		table.insert(lines, (item.Unlock :: any).Text)
	end
	if item.Availability == "Planned" then
		table.insert(lines, "Not made yet, preview comes later")
	end
	return table.concat(lines, "\n")
end

-- Coin and price, the word "Robux", or "Free".
local function showPrice(parent: Instance, item: Catalog.Item, height: number, props: { [string]: any })
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height) }, nil)
	for name, value in props do
		row[name] = value
	end
	local isCoins = item.Currency == "Coins"
	if isCoins then
		ShopLook.icon(row, "Coin", { C.Gold }, { Size = UDim2.fromOffset(height, height) })
	end
	text(row, {
		Position = UDim2.fromOffset(if isCoins then height + 5 else 0, 0),
		Size = UDim2.fromScale(1, 1),
		Text = if isCoins then withCommas(item.Price :: number) elseif item.Currency == "Robux" then "Robux" elseif item.Unlock then "Reward" else "Free",
		TextColor3 = if isCoins then C.Gold elseif item.Currency == "Robux" then C.Green else C.SoftText,
		TextSize = height,
	})
	row.Parent = parent
end

local function select(item: Catalog.Item)
	selected = item
	sureAbout = nil
	if view then
		for id, marks in view.Cards do
			for _, mark in marks do
				mark(id == item.Id)
			end
		end
		view.ShowDetails()
	end
end

-- The look and behaviour every card shares. Returns the card.
local function newCard(item: Catalog.Item, small: boolean): TextButton
	local rarity = Catalog.Rarities[item.Rarity].Color
	local card = make("TextButton", {
		Name = item.Id,
		AutoButtonColor = false,
		BackgroundColor3 = C.Text,
		Text = "",
	}, nil)
	ShopLook.round(card, 10)
	make("UIGradient", {
		Color = ColorSequence.new(C.Box, C.Box:Lerp(rarity, 0.45)),
		Rotation = 90,
	}, card)
	local line = ShopLook.outline(card, rarity, 1.5, 0.45)
	local glow = ShopLook.glow(card, rarity, 10)
	ShopLook.springy(card)

	local badge = BADGES[Catalog.statusOf(item, state)]
	if badge then
		local label = text(card, {
			Name = "Badge",
			AnchorPoint = Vector2.new(1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = C.Panel,
			BackgroundTransparency = 0.1,
			Position = UDim2.new(1, -5, 0, 5),
			Size = UDim2.fromOffset(0, if small then 16 else 20),
			Text = badge.Text,
			TextColor3 = badge.Color,
			TextSize = if small then 10 else 12,
			ZIndex = 3,
		})
		make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, label)
		ShopLook.round(label, 6)
		ShopLook.outline(label, badge.Color, 1, 0.3)
	end

	card.Activated:Connect(function()
		select(item)
	end)
	local function mark(on: boolean)
		line.Thickness = if on then 3 else 1.5
		line.Transparency = if on then 0 else 0.45
		glow.Enabled = on
	end
	mark(item == selected)
	local shop = view :: any
	shop.Cards[item.Id] = shop.Cards[item.Id] or {}
	table.insert(shop.Cards[item.Id], mark)
	return card
end

local function addBanner(list: Instance, item: Catalog.Item, small: boolean)
	local height = if small then 92 else 150
	local banner = newCard(item, small)
	banner.LayoutOrder = 1
	banner.Size = UDim2.new(1, 0, 0, height)
	ShopLook.icon(banner, item.Type, item.Preview.Colors, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.fromScale(0.74, 0.74),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
	})
	local left = height * 0.74 + 32
	text(banner, {
		Position = UDim2.new(0, left, 0, if small then 12 else 20),
		Size = UDim2.new(1, -left - 90, 0, 14),
		Text = Catalog.Rarities[item.Rarity].Name,
		TextColor3 = Catalog.Rarities[item.Rarity].Color,
		TextSize = if small then 11 else 14,
	})
	text(banner, {
		FontFace = ShopLook.Title,
		Position = UDim2.new(0, left, 0, if small then 27 else 40),
		Size = UDim2.new(1, -left - 10, 0, if small then 26 else 40),
		Text = item.Name,
		TextScaled = true,
	})
	showPrice(banner, item, if small then 14 else 20, {
		Position = UDim2.new(0, left, 1, if small then -28 else -42),
		Size = UDim2.new(1, -left - 10, 0, if small then 14 else 20),
	})
	banner.Parent = list
end

local function addCard(grid: Instance, item: Catalog.Item, order: number, small: boolean, popIn: boolean)
	local card = newCard(item, small)
	card.LayoutOrder = order
	ShopLook.icon(card, item.Type, item.Preview.Colors, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, if small then -10 else -12),
		Size = UDim2.fromScale(0.4, 0.4),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
	})
	text(card, {
		Position = UDim2.new(0, 9, 1, if small then -37 else -52),
		Size = UDim2.new(1, -14, 0, if small then 15 else 20),
		Text = item.Name,
		TextSize = if small then 12 else 16,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	showPrice(card, item, if small then 12 else 16, {
		Position = UDim2.new(0, 9, 1, if small then -19 else -27),
		Size = UDim2.new(1, -14, 0, if small then 12 else 16),
	})
	card.Parent = grid

	if not popIn then
		return
	end
	-- Cards pop in one after another.
	local scale = card:FindFirstChildOfClass("UIScale") :: UIScale
	scale.Scale = 0.8
	task.delay(math.min(order, 8) * 0.025, function()
		ShopLook.tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end

-- "again" makes the same page again after something changed, without moving it.
local function showCategory(id: string, again: boolean?)
	categoryId = id
	local shop = view
	if not shop then
		return
	end
	for tabId, mark in shop.Tabs do
		mark(tabId == id)
	end
	shop.Cards = {}
	for _, child in shop.List:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if not again then
		shop.List.CanvasPosition = Vector2.zero
	end

	local items = Catalog.inCategory(id)
	local firstCard = 1
	if id == "Featured" and items[1] then
		addBanner(shop.List, items[1], shop.Small)
		firstCard = 2
	end
	local wanted = if shop.Small then 112 else 160
	local columns = math.max(2, math.floor((shop.ListWidth + GAP) / (wanted + GAP)))
	local grid = make("Frame", {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Size = UDim2.fromScale(1, 0),
	}, nil)
	make("UIGridLayout", {
		CellPadding = UDim2.fromOffset(GAP, GAP),
		CellSize = UDim2.fromOffset(math.floor((shop.ListWidth - GAP * (columns - 1)) / columns), if shop.Small then 116 else 176),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)
	for index = firstCard, #items do
		addCard(grid, items[index], index, shop.Small, not again)
	end
	grid.Parent = shop.List
end

local function addTabs(panel: Instance, position: UDim2, size: UDim2, tabSize: Vector2, across: boolean): { [string]: (boolean) -> () }
	local lean = math.floor(tabSize.Y * 0.35)
	local list = make("ScrollingFrame", {
		Name = "Tabs",
		AutomaticCanvasSize = if across then Enum.AutomaticSize.X else Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		Position = position,
		ScrollBarThickness = 0,
		ScrollingDirection = if across then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y,
		Size = size,
	}, panel)
	make("UIListLayout", {
		FillDirection = if across then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, if across then 6 - lean else 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, list)
	local marks = {}
	for index, category in Catalog.Categories do
		local tab = make("TextButton", {
			Name = category.Id,
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			LayoutOrder = index,
			Size = UDim2.fromOffset(tabSize.X, tabSize.Y),
			Text = "",
		}, list)
		local label = text(tab, {
			FontFace = ShopLook.Title,
			Size = UDim2.fromScale(1, 1),
			Text = category.Name,
			TextSize = math.floor(tabSize.Y * 0.42),
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 2,
		})
		local paint = ShopLook.slant(tab, tabSize, lean)
		marks[category.Id] = function(on: boolean)
			paint(if on then C.Pink else C.Box, if on then C.Text else C.Violet)
			label.TextColor3 = if on then C.Text else C.SoftText
		end
		tab.Activated:Connect(function()
			if categoryId ~= category.Id then
				showCategory(category.Id)
			end
		end)
	end
	return marks
end

-- The preview and everything about the selected item. "across" puts them side by side, so the avatar
-- stays big on a phone. Returns a function that shows the selection.
local function addDetails(panel: Instance, position: UDim2, size: UDim2, small: boolean, across: boolean): () -> ()
	local box = make("Frame", {
		Name = "Details",
		BackgroundColor3 = C.Box,
		Position = position,
		Size = size,
	}, panel)
	ShopLook.round(box, 10)
	local line = ShopLook.outline(box, C.Violet, 1.5, 0.3)

	local infoHeight = 212
	local stage = make("ViewportFrame", {
		Name = "Preview",
		BackgroundTransparency = 1,
		Size = if across then UDim2.fromScale(0.42, 1) else UDim2.new(1, 0, 1, -infoHeight),
	}, box)
	local preview = ShopPreview.start(stage)

	local info = make("Frame", {
		Name = "Info",
		AnchorPoint = Vector2.new(1, 1),
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -10, 1, -10),
		Size = if across then UDim2.new(0.58, -14, 1, -20) else UDim2.new(1, -20, 0, infoHeight - 10),
	}, box)
	local rarity = text(info, { Size = UDim2.new(1, 0, 0, 13), TextSize = if small then 11 else 14 })
	local name = text(info, {
		FontFace = ShopLook.Title,
		Position = UDim2.fromOffset(0, if small then 13 else 17),
		Size = UDim2.new(1, 0, 0, if small then 20 else 32),
		TextScaled = true,
	})
	local buttonHeight = if small then 36 else 50
	local description = text(info, {
		FontFace = ShopLook.Medium,
		Position = UDim2.fromOffset(0, if small then 35 else 54),
		Size = UDim2.new(1, 0, 1, -(if small then 39 else 60) - buttonHeight),
		TextColor3 = C.SoftText,
		TextSize = if small then 11 else 15,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	local button = make("TextButton", {
		Name = "Action",
		AnchorPoint = Vector2.new(0, 1),
		AutoButtonColor = false,
		FontFace = ShopLook.Title,
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, buttonHeight),
		TextScaled = true,
	}, info)
	make("UITextSizeConstraint", { MaxTextSize = if small then 14 else 19 }, button)
	make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, button)
	ShopLook.round(button, 8)
	local buttonLine = ShopLook.outline(button, C.Green, 2)
	local buttonGlow = ShopLook.glow(button, C.Green, 14)
	ShopLook.springy(button)
	button.Activated:Connect(function()
		local _, canPress = ShopScreen.buttonFor(selected, state)
		if not canPress then
			return
		end
		local status = Catalog.statusOf(selected, state)
		if status == "Owned" or status == "Equipped" then
			equipItem:FireServer(selected.Id, status == "Owned")
		elseif selected.Currency == "Coins" then
			-- Asks only once: the second press buys. The server checks the price and your coins.
			if sureAbout == selected.Id then
				sureAbout = nil
				buyItem:FireServer(selected.Id)
			else
				local asked = selected.Id
				sureAbout = asked
				button.Text = "Press again to buy"
				task.delay(3, function()
					if sureAbout == asked then
						sureAbout = nil
						if view then
							view.ShowDetails()
						end
					end
				end)
			end
		else
			Toast.show("Robux items aren't open yet")
		end
	end)

	return function()
		local item = selected
		local kind = Catalog.Rarities[item.Rarity]
		local label, canPress = ShopScreen.buttonFor(item, state)
		local note = noteFor(item)
		rarity.Text, rarity.TextColor3 = kind.Name, kind.Color
		name.Text = item.Name
		description.Text = item.Description .. if note ~= "" then `\n{note}` else ""
		line.Color = kind.Color
		-- What you're wearing, with the selected item over it if that one is finished.
		local outfit, mask = state.Equipped.Outfit, state.Equipped.Mask
		if item.Type == "Outfit" and (item.Default or Wardrobe.has(item.Id)) then
			outfit = if item.Default then nil else item.Id
		elseif item.Type == "Mask" and Wardrobe.has(item.Id) then
			mask = item.Id
		end
		preview.Show(outfit, mask, kind.Color, if item.Type == "Emote" and Moves[item.Id] then item.Id elseif item.Type == "Victory" then "Win" else nil)
		button.Text = label
		button.BackgroundColor3 = if canPress then C.Green else C.BoxLight
		button.TextColor3 = if canPress then C.Panel else C.SoftText
		buttonLine.Transparency = if canPress then 0 else 1
		buttonGlow.Enabled = canPress
	end
end

local function build()
	if view then
		view.Panel:Destroy()
		view = nil
	end
	local space = area.AbsoluteSize
	local upright = space.Y > space.X
	local small = math.min(space.X, space.Y) < 560
	local fullScale = if small then 1 else math.clamp(math.min(space.X / 1200, space.Y / 740), 0.8, 1.6)
	local limit = if upright then Vector2.new(760, 1100) else Vector2.new(1120, 680)
	local width = math.floor(math.min(space.X / fullScale - 12, limit.X))
	local height = math.floor(math.min(space.Y / fullScale - 12, limit.Y))

	local panel = make("Frame", {
		Name = "Shop",
		Active = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.Panel,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, height),
		Visible = false,
	}, area)
	ShopLook.round(panel, 14)
	local frameLine = ShopLook.outline(panel, C.Text, 3)
	make("UIGradient", { Color = ColorSequence.new(C.Cyan, C.Pink), Rotation = 25 }, frameLine)
	ShopLook.glow(panel, C.Violet, if small then 18 else 40)
	local scale = make("UIScale", { Scale = fullScale }, panel)

	-- Top row: name, coins, close
	local pad = if small then 10 else 16
	local top = if small then 34 else 48
	ShopLook.icon(panel, "Mask", { C.Text }, { Position = UDim2.fromOffset(pad, pad), Size = UDim2.fromOffset(top, top) })
	local title = text(panel, {
		FontFace = ShopLook.Title,
		Position = UDim2.fromOffset(pad + top + 6, pad),
		Size = UDim2.fromOffset(180, top),
		Text = "Shop",
		TextSize = math.floor(top * 0.8),
	})
	make("UIGradient", { Color = ColorSequence.new(C.Cyan, C.Pink), Rotation = 10 }, title)
	local close = make("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		AutoButtonColor = false,
		BackgroundColor3 = C.Pink,
		FontFace = ShopLook.Bold,
		Position = UDim2.new(1, -pad, 0, pad),
		Size = UDim2.fromOffset(top, top),
		Text = "X",
		TextColor3 = C.Text,
		TextSize = math.floor(top * 0.5),
	}, panel)
	ShopLook.round(close, 8)
	ShopLook.padKey(close, Enum.KeyCode.ButtonB, ShopScreen.close, UDim2.fromScale(0, 1))
	ShopLook.springy(close)
	close.Activated:Connect(function()
		ShopScreen.close()
	end)
	local coinBox = make("TextButton", {
		Name = "Coins",
		AnchorPoint = Vector2.new(1, 0),
		AutoButtonColor = false,
		BackgroundColor3 = C.Box,
		Position = UDim2.new(1, -pad - top - 10, 0, pad),
		Size = UDim2.fromOffset(if small then 124 else 180, top),
		Text = "",
	}, panel)
	ShopLook.round(coinBox, 8)
	ShopLook.outline(coinBox, C.Gold, 1.5, 0.2)
	ShopLook.icon(coinBox, "Coin", { C.Gold }, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromOffset(top * 0.55, top * 0.55),
	})
	local coins = text(coinBox, {
		Position = UDim2.fromOffset(top * 0.55 + 15, 0),
		Size = UDim2.new(1, -top * 1.3 - 15, 1, 0),
		TextSize = if small then 15 else 21,
	})
	text(coinBox, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(top * 0.75, top),
		Text = "+",
		TextColor3 = C.Green,
		TextSize = top * 0.7,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	coinBox.Activated:Connect(function()
		showCategory("Coins")
	end)

	-- Below it: tabs, cards and details
	local y = pad + top + (if small then 8 else 14)
	local bottom = height - pad
	local tabs, details, listPosition, listSize
	if upright then
		local tabHeight = if small then 36 else 46
		tabs = addTabs(panel, UDim2.fromOffset(pad, y), UDim2.new(1, -pad * 2, 0, tabHeight), Vector2.new(tabHeight * 2.9, tabHeight), true)
		local detailsHeight = math.floor(math.max(190, height * 0.3))
		details = addDetails(panel, UDim2.fromOffset(pad, bottom - detailsHeight), UDim2.new(1, -pad * 2, 0, detailsHeight), small, true)
		local listTop = y + tabHeight + 10
		listPosition = Vector2.new(pad, listTop)
		listSize = Vector2.new(width - pad * 2, bottom - detailsHeight - 10 - listTop)
	else
		local tabSize = if small then Vector2.new(108, 32) else Vector2.new(170, 48)
		local detailsWidth = if small then math.floor(width * 0.42) else 300
		tabs = addTabs(panel, UDim2.fromOffset(pad, y), UDim2.fromOffset(tabSize.X, bottom - y), tabSize, false)
		details = addDetails(panel, UDim2.fromOffset(width - pad - detailsWidth, y), UDim2.fromOffset(detailsWidth, bottom - y), small, small)
		listPosition = Vector2.new(pad + tabSize.X + 12, y)
		listSize = Vector2.new(width - detailsWidth - tabSize.X - pad * 2 - 24, bottom - y)
	end

	-- The list is a little bigger than its cards, so their glow isn't cut off.
	local edge = 10
	local list = make("ScrollingFrame", {
		Name = "List",
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		Position = UDim2.fromOffset(listPosition.X - edge, listPosition.Y - edge),
		ScrollBarImageColor3 = C.Violet,
		ScrollBarThickness = 4,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Size = UDim2.fromOffset(listSize.X + edge * 2, listSize.Y + edge * 2),
	}, panel)
	make("UIPadding", {
		PaddingBottom = UDim.new(0, edge),
		PaddingLeft = UDim.new(0, edge),
		PaddingRight = UDim.new(0, edge),
		PaddingTop = UDim.new(0, edge),
	}, list)
	make("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }, list)

	view = {
		Panel = panel,
		Scale = scale,
		FullScale = fullScale,
		Close = close,
		Coins = coins,
		Tabs = tabs,
		List = list,
		ListWidth = listSize.X,
		Small = small,
		Cards = {},
		ShowDetails = details,
	}
	coins.Text = withCommas(state.Coins)
	showCategory(categoryId)
	details()
end

-- The shop is open between rounds, and for people who wait for the next one.
local function mayOpen(): boolean
	local phase = roundState:GetAttribute("Phase")
	return phase == "Waiting" or phase == "Lobby" or phase == "Reveal" or myRole == nil
end

ShopScreen.mayOpen = mayOpen

-- Calls the function every time the shop opens or closes.
local toggled: { () -> () } = {}
function ShopScreen.onToggle(listener: () -> ())
	table.insert(toggled, listener)
end

local function tellToggled()
	for _, listener in toggled do
		task.spawn(listener)
	end
end

function ShopScreen.isOpen(): boolean
	return isOpen
end

-- What you own, for the screens that show it too.
function ShopScreen.state(): Catalog.PlayerState
	return state
end

function ShopScreen.open()
	if isOpen or not mayOpen() then
		return
	end
	isOpen = true
	build()
	tellToggled()
	local shop = view :: any
	openButton.Visible = false
	dim.Visible = true
	dim.BackgroundTransparency = 1
	ShopLook.tween(dim, 0.2, { BackgroundTransparency = 0.45 })
	shop.Panel.Visible = true
	shop.Scale.Scale = shop.FullScale * 0.8
	ShopLook.tween(shop.Scale, 0.28, { Scale = shop.FullScale }, Enum.EasingStyle.Back)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = shop.Close
	end
end

function ShopScreen.close()
	local shop = view
	if not isOpen or not shop then
		return
	end
	isOpen = false
	view = nil
	tellToggled()
	GuiService.SelectedObject = nil
	ShopLook.tween(dim, 0.15, { BackgroundTransparency = 1 })
	ShopLook.tween(shop.Scale, 0.15, { Scale = shop.FullScale * 0.8 })
	task.delay(0.15, function()
		shop.Panel:Destroy()
		if not isOpen then
			dim.Visible = false
			openButton.Visible = mayOpen()
		end
	end)
end

-- New coins, owned or equipped items, from the server.
local function setState(new: Catalog.PlayerState)
	state = new
	if view then
		view.Coins.Text = withCommas(state.Coins)
		showCategory(categoryId, true)
		view.ShowDetails()
	end
end

local function addOpenButton()
	if openButton then
		openButton:Destroy()
	end
	local small = math.min(area.AbsoluteSize.X, area.AbsoluteSize.Y) < 560
	local size = if small then Vector2.new(112, 40) else Vector2.new(164, 56)
	openButton = make("TextButton", {
		Name = "ShopButton",
		AnchorPoint = Vector2.new(0, 0.5),
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, if small then 0.36 else 0.5, 0),
		Size = UDim2.fromOffset(size.X, size.Y),
		Text = "",
		Visible = mayOpen() and not isOpen,
	}, area)
	ShopLook.slant(openButton, size, 14)(C.Panel, C.Pink)
	ShopLook.icon(openButton, "Mask", { C.Text }, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.fromOffset(size.Y * 0.62, size.Y * 0.62),
	})
	text(openButton, {
		FontFace = ShopLook.Title,
		Position = UDim2.fromOffset(size.Y * 0.62 + 20, 0),
		Size = UDim2.fromScale(0.6, 1),
		Text = "Shop",
		TextSize = size.Y * 0.42,
	})
	ShopLook.springy(openButton)
	openButton.Activated:Connect(ShopScreen.open)
	ShopLook.padKey(openButton, Enum.KeyCode.DPadLeft, ShopScreen.open)
end

function ShopScreen.Start()
	gui = make("ScreenGui", { Name = "ShopScreen", DisplayOrder = 4, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	dim = make("TextButton", { -- also stops clicks from reaching the mall behind the shop
		Name = "Dim",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(5, 4, 15),
		Position = UDim2.fromOffset(-200, -200),
		Selectable = false,
		Size = UDim2.new(1, 400, 1, 400),
		Text = "",
		Visible = false,
	}, gui)
	area = make("Frame", { Name = "Area", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	addOpenButton()
	shopState.OnClientEvent:Connect(setState)
	buyItem.OnClientEvent:Connect(function(bought: boolean, itemId: string, reason: string?)
		local item = Catalog.get(itemId)
		if bought and item then
			Toast.show(`{item.Name} is yours!`)
			JobSounds.done("Shop")
		elseif reason then
			Toast.show(reason)
			JobSounds.wrong()
		end
	end)

	local function refresh()
		if not mayOpen() then
			ShopScreen.close()
		end
		openButton.Visible = mayOpen() and not isOpen
	end
	roleGiven.OnClientEvent:Connect(function(role: string)
		myRole = role
		refresh()
	end)
	roundState:GetAttributeChangedSignal("Phase"):Connect(function()
		local phase = roundState:GetAttribute("Phase")
		if phase == "Lobby" or phase == "Waiting" then
			myRole = nil
		end
		refresh()
	end)

	-- Turning a phone or resizing the window: make everything again for the new size.
	local resizes = 0
	area:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		resizes += 1
		local mine = resizes
		task.wait(0.1)
		if resizes ~= mine then
			return
		end
		addOpenButton()
		if isOpen then
			build()
			local shop = view :: any
			shop.Panel.Visible = true
		end
	end)
end

return ShopScreen
