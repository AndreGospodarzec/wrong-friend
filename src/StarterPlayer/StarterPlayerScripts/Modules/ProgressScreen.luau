--!strict
-- ProgressScreen: your level, goals, awards, the other players, settings and how to play, in one
-- window. Also the card after a round that shows what you earned.
-- It only shows what the server sent. Between rounds only, like the shop.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog"))
local GameSettings = require(Shared:WaitForChild("GameSettings"))
local Progression = require(Shared:WaitForChild("Progression"))
local progressEvent = Shared:WaitForChild("ProgressEvent") :: RemoteEvent
local roleGiven = Shared:WaitForChild("RoleGiven") :: RemoteEvent
local roundState = Shared:WaitForChild("RoundState")
local JobScreen = require(script.Parent.JobScreen)
local JobSounds = require(script.Parent.JobScreen.JobSounds)
local Moments = require(script.Parent.Moments)
local Options = require(script.Parent.Options)
local ShopScreen = require(script.Parent.ShopScreen)
local ShopLook = require(script.Parent.ShopScreen.ShopLook)
local Toast = require(script.Parent.Toast)

local make, text, C = ShopLook.make, ShopLook.text, ShopLook.Colors
local PAGES = { "Progress", "Goals", "Awards", "Players", "Settings", "Help" }

type State = {
	Xp: number,
	Stats: { [string]: number },
	Achievements: { [string]: number },
	Daily: any,
	Weekly: any,
	Settings: any,
	Saving: string,
}

local state: State? = nil
local result: any = nil -- what the last round paid, until the card has shown it
local page = "Progress"
local gui: ScreenGui
local area: Frame
local openButton: TextButton? = nil
local levelLabel: TextLabel? = nil
local window: { Panel: Frame, List: ScrollingFrame, Tabs: { [string]: (boolean) -> () } }? = nil
local card: Frame? = nil
local helpShown = false

local ProgressScreen = {}

---- Small parts

local function isSmall(): boolean
	return math.min(area.AbsoluteSize.X, area.AbsoluteSize.Y) < 560
end

local function bar(parent: Instance, share: number, color: Color3, props: { [string]: any }): Frame
	local track = make("Frame", { Name = "Bar", BackgroundColor3 = C.BoxLight }, nil)
	for name, value in props do
		track[name] = value
	end
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, track)
	local fill = make("Frame", { Name = "Fill", BackgroundColor3 = color, Size = UDim2.fromScale(math.clamp(share, 0, 1), 1) }, track)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, fill)
	track.Parent = parent
	return fill
end

local order = 0
local function row(list: Instance, height: number, color: Color3?): Frame
	order += 1
	local box = make("Frame", {
		BackgroundColor3 = C.Box,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, height),
	}, list)
	ShopLook.round(box, 8)
	if color then
		ShopLook.outline(box, color, 1.5, 0.4)
	end
	return box
end

-- One line of words that shrinks to its box.
local function line(parent: Instance, words: string, x: number, y: number, right: number, height: number, props: { [string]: any }?): TextLabel
	local label = text(parent, {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.new(1, -x - right, 0, height),
		Text = words,
		TextScaled = true,
		TextWrapped = true,
	})
	make("UITextSizeConstraint", { MaxTextSize = math.floor(height * 0.8) }, label)
	for name, value in props or {} do
		(label :: any)[name] = value
	end
	return label
end

local function heading(list: Instance, words: string, color: Color3)
	order += 1
	text(list, { FontFace = ShopLook.Title, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 22), Text = words, TextColor3 = color, TextSize = 17 })
end

local function reward(coins: number, xp: number): string
	return if xp > 0 then `{coins} coins, {xp} XP` else `{coins} coins`
end

---- The pages

local function nextUnlock(level: number): (Catalog.Item?, number)
	local best: Catalog.Item?, at = nil, math.huge
	for _, category in { "Titles", "Emotes" } do
		for _, item in Catalog.inCategory(category) do
			local unlock: any = item.Unlock
			if unlock and unlock.Stat == "Level" and unlock.Amount > level and unlock.Amount < at and item.Availability == "OnSale" then
				best, at = item, unlock.Amount
			end
		end
	end
	return best, at
end

local PAGE: { [string]: (Instance, State) -> () } = {}

function PAGE.Progress(list, own)
	local level, into, need = Progression.levelOf(own.Xp)
	local top = row(list, 92, C.Cyan)
	line(top, `Level {level}`, 12, 8, 12, 32, { FontFace = ShopLook.Title, TextColor3 = C.Cyan })
	bar(top, into / need, C.Cyan, { Position = UDim2.fromOffset(12, 46), Size = UDim2.new(1, -24, 0, 12) })
	local item, at = nextUnlock(level)
	line(top, `{into} of {need} XP` .. (if item then `.  Level {at}: {item.Name}` else ""), 12, 64, 12, 20, { TextColor3 = C.SoftText })
	if own.Saving ~= "Saved" then
		local note = row(list, 40, C.Gold)
		line(note, if own.Saving == "NotSaved" then "Test version: your progress is gone when you leave." else "Your progress can't be saved right now. The game keeps trying.", 12, 4, 12, 32, { TextColor3 = C.Gold, FontFace = ShopLook.Medium })
	end
	local grid = make("Frame", { AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order + 1, Size = UDim2.fromScale(1, 0) }, list)
	order += 1
	make("UIGridLayout", { CellPadding = UDim2.fromOffset(6, 6), CellSize = UDim2.new(0.5, -3, 0, 40), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for index, stat in {
		{ "Rounds", "Rounds" }, { "Wins", "Wins" }, { "Jobs", "Jobs done" }, { "Escapes", "Escapes" },
		{ "Marks", "People marked" }, { "RightNames", "Copycat named" }, { "Catches", "Friends caught" }, { "Fools", "People fooled" },
	} do
		local box = make("Frame", { BackgroundColor3 = C.Box, LayoutOrder = index }, grid)
		ShopLook.round(box, 8)
		line(box, stat[2], 10, 10, 52, 20, { TextColor3 = C.SoftText })
		text(box, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0, 44, 1, 0), Text = tostring(own.Stats[stat[1]] or 0), TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right })
	end
end

local function goalRows(list: Instance, goals: { Progression.Goal }, own: any, color: Color3)
	for _, goal in goals do
		local have = math.min(own.Progress[goal.Id] or 0, goal.Amount)
		local done = own.Done[goal.Id] == true
		local box = row(list, 56, if done then C.Green else nil)
		line(box, goal.Text, 12, 6, 150, 22)
		line(box, if done then "Done" else reward(goal.Coins, goal.Xp), 12, 6, 12, 22, {
			TextColor3 = if done then C.Green else C.Gold, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -146, 0, 6), Size = UDim2.fromOffset(134, 22),
		})
		bar(box, have / goal.Amount, if done then C.Green else color, { Position = UDim2.fromOffset(12, 37), Size = UDim2.new(1, -82, 0, 9) })
		text(box, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 32), Size = UDim2.fromOffset(56, 18), Text = `{have}/{goal.Amount}`, TextColor3 = C.SoftText, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right })
	end
end

function PAGE.Goals(list, own)
	local time = os.time()
	local left = 86400 - time % 86400
	heading(list, `Today  (new ones in {math.max(1, math.floor(left / 3600))} h)`, C.Cyan)
	goalRows(list, Progression.dailyGoals(own.Daily.Number), own.Daily, C.Cyan)
	heading(list, "This week", C.Pink)
	goalRows(list, Progression.weeklyGoals(own.Weekly.Number), own.Weekly, C.Pink)
	local note = row(list, 40)
	line(note, "Rewards are paid by themselves after a round. Missing a day costs you nothing.", 12, 4, 12, 32, { TextColor3 = C.SoftText, FontFace = ShopLook.Medium })
end

function PAGE.Awards(list, own)
	local count = 0
	for _, achievement in Progression.Achievements do
		count += if own.Achievements[achievement.Id] then 1 else 0
	end
	heading(list, `{count} of {#Progression.Achievements} achievements`, C.Gold)
	for _, wantDone in { false, true } do -- what you can still get comes first
		for _, achievement in Progression.Achievements do
			local done = own.Achievements[achievement.Id] ~= nil
			if done == wantDone then
				local box = row(list, 50, if done then C.Gold else nil)
				ShopLook.icon(box, "Victory", { if done then C.Gold else C.BoxLight }, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(32, 32) })
				line(box, achievement.Name, 52, 5, 90, 21)
				line(box, achievement.Text, 52, 26, 90, 18, { TextColor3 = C.SoftText, FontFace = ShopLook.Medium })
				local have = math.min(own.Stats[achievement.Stat] or 0, achievement.Amount)
				text(box, {
					AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 76, 1, 0),
					Text = if done then "Done" elseif achievement.Amount > 1 then `{have}/{achievement.Amount}` else `{achievement.Coins} coins`,
					TextColor3 = if done then C.Green else C.SoftText, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right,
				})
			end
		end
	end
end

function PAGE.Players(list)
	local everyone = Players:GetPlayers()
	table.sort(everyone, function(a, b)
		return ((a:GetAttribute("Level") or 0) :: number) > ((b:GetAttribute("Level") or 0) :: number)
	end)
	heading(list, `{#everyone} {if #everyone == 1 then "player" else "players"} here`, C.Cyan)
	for _, player in everyone do
		local box = row(list, 46, if player == Players.LocalPlayer then C.Cyan else nil)
		line(box, player.DisplayName, 12, 4, 90, 22)
		line(box, `{player:GetAttribute("Rounds") or 0} rounds, {player:GetAttribute("Wins") or 0} wins`, 12, 25, 90, 17, { TextColor3 = C.SoftText, FontFace = ShopLook.Medium })
		text(box, {
			AnchorPoint = Vector2.new(1, 0), FontFace = ShopLook.Title, Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 80, 1, 0),
			Text = `Level {player:GetAttribute("Level") or 1}`, TextColor3 = C.Cyan, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right,
		})
	end
end

local function button(parent: Instance, words: string, right: number, width: number, pressed: () -> ()): TextButton
	local result = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), AutoButtonColor = false, BackgroundColor3 = C.BoxLight, FontFace = ShopLook.Bold,
		Position = UDim2.new(1, -right, 0.5, 0), Size = UDim2.fromOffset(width, 38), Text = words, TextColor3 = C.Text, TextSize = 18,
	}, parent)
	ShopLook.round(result, 8)
	ShopLook.springy(result)
	result.Activated:Connect(pressed)
	return result
end

function PAGE.Settings(list)
	for _, setting in { { "Music", "Music and mall sounds" }, { "Effects", "Buttons and messages" } } do
		local name = setting[1]
		local box = row(list, 54)
		line(box, setting[2], 12, 16, 176, 22)
		local shown = text(box, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -62, 0, 0), Size = UDim2.new(0, 58, 1, 0), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center })
		local function show()
			local value = Options.values[name]
			shown.Text = if value <= 0 then "Off" else `{math.round(value * 100)}%`
		end
		local function step(by: number)
			return function()
				Options.set(name, math.clamp(math.round((Options.values[name] + by) * 4) / 4, 0, 1))
				show()
				JobSounds.click()
			end
		end
		button(box, "+", 10, 48, step(0.25))
		button(box, "-", 124, 48, step(-0.25))
		show()
	end
	local box = row(list, 54)
	line(box, "Less flashing and shaking", 12, 16, 100, 22)
	local switch: TextButton
	local function show()
		switch.Text = if Options.values.Calm then "On" else "Off"
		switch.BackgroundColor3 = if Options.values.Calm then C.Green else C.BoxLight
		switch.TextColor3 = if Options.values.Calm then C.Panel else C.Text
	end
	switch = button(box, "", 10, 80, function()
		Options.set("Calm", not Options.values.Calm)
		show()
	end)
	show()
	local note = row(list, 40)
	line(note, "Footsteps always stay on, because they are clues.", 12, 4, 12, 32, { TextColor3 = C.SoftText, FontFace = ShopLook.Medium })
end

function PAGE.Help(list)
	for _, part in {
		{ "What is it about?", C.Cyan, "One of you is the Copycat. It can look exactly like a friend. Get out of the mall before it stops you." },
		{ "1. Remember", C.Cyan, "At the fountain everyone takes a souvenir and a drink. Remember who took what." },
		{ "2. Do jobs", C.Cyan, `Look for your jobs in the shops. {GameSettings.Checks.JobsToEarn} jobs give you a Memory Check.` },
		{ "3. Mark and ask", C.Cyan, "Tap a friend to mark where you saw them. Two places at once? Use your Memory Check: only the real friend knows the answers." },
		{ "4. Get out", C.Cyan, "When the lights go out, two exits open. Stand at one until the door lets you out." },
		{ "If you are the Copycat", Color3.fromRGB(255, 90, 90), "Stay near a friend to study them, then copy them. Catch friends when nobody is looking." },
		{ "If you were caught", C.Violet, "You are an Echo. Send out decoys that look like you and fool your friends." },
	} do
		-- As high as its words
		local box = row(list, 0, part[2] :: Color3)
		box.AutomaticSize = Enum.AutomaticSize.Y
		make("UIPadding", { PaddingBottom = UDim.new(0, 10) }, box)
		line(box, part[1] :: string, 12, 6, 12, 22, { FontFace = ShopLook.Title, Name = "Title", TextColor3 = part[2] })
		text(box, {
			AutomaticSize = Enum.AutomaticSize.Y, FontFace = ShopLook.Medium, Name = "Words", Position = UDim2.fromOffset(12, 30),
			Size = UDim2.new(1, -24, 0, 0), Text = part[3], TextSize = 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		})
	end
end

local function showPage(name: string, again: boolean?)
	page = name
	local own = window
	if not own then
		return
	end
	for id, mark in own.Tabs do
		mark(id == name)
	end
	for _, child in own.List:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if not again then
		own.List.CanvasPosition = Vector2.zero
	end
	order = 0
	if state then
		PAGE[name](own.List, state)
	else
		heading(own.List, "Loading your progress...", C.SoftText)
	end
end

---- The window

local function buildWindow()
	if window then
		window.Panel:Destroy()
		window = nil
	end
	local space = area.AbsoluteSize
	local small = isSmall()
	local scale = if small then 1 else math.clamp(math.min(space.X / 1200, space.Y / 740), 0.9, 1.5)
	local width = math.floor(math.min(space.X / scale - 14, 600))
	local height = math.floor(math.min(space.Y / scale - 14, 540))
	local panel = make("Frame", {
		Name = "Progress", Active = true, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.Panel,
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(width, height),
	}, area)
	ShopLook.round(panel, 14)
	local frameLine = ShopLook.outline(panel, C.Text, 3)
	make("UIGradient", { Color = ColorSequence.new(C.Cyan, C.Pink), Rotation = 25 }, frameLine)
	ShopLook.glow(panel, C.Violet, 24)
	make("UIScale", { Scale = scale }, panel)
	text(panel, { Name = "Title", FontFace = ShopLook.Title, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -80, 0, 34), Text = Players.LocalPlayer.DisplayName, TextSize = 22, TextTruncate = Enum.TextTruncate.AtEnd })
	local close = make("TextButton", {
		Name = "Close", AnchorPoint = Vector2.new(1, 0), AutoButtonColor = false, BackgroundColor3 = C.Pink, FontFace = ShopLook.Bold,
		Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(38, 38), Text = "X", TextColor3 = C.Text, TextSize = 18,
	}, panel)
	ShopLook.round(close, 8)
	ShopLook.springy(close)
	close.Activated:Connect(ProgressScreen.close)
	ShopLook.padKey(close, Enum.KeyCode.ButtonB, ProgressScreen.close, UDim2.fromScale(0, 1))

	local tabs: { [string]: (boolean) -> () } = {}
	local gap = 4
	local tabWidth = (width - 20 - gap * (#PAGES - 1)) / #PAGES
	for index, name in PAGES do
		local tab = make("TextButton", {
			Name = name, AutoButtonColor = false, BackgroundColor3 = C.Box, FontFace = ShopLook.Bold,
			Position = UDim2.fromOffset(10 + (index - 1) * (tabWidth + gap), 50), Size = UDim2.fromOffset(tabWidth, 34),
			Text = name, TextColor3 = C.SoftText, TextScaled = true,
		}, panel)
		make("UITextSizeConstraint", { MaxTextSize = 15 }, tab)
		make("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }, tab)
		ShopLook.round(tab, 8)
		tabs[name] = function(on)
			tab.BackgroundColor3 = if on then C.Pink else C.Box
			tab.TextColor3 = if on then C.Text else C.SoftText
		end
		tab.Activated:Connect(function()
			showPage(name)
		end)
	end
	local list = make("ScrollingFrame", {
		Name = "List", AutomaticCanvasSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, CanvasSize = UDim2.new(),
		Position = UDim2.fromOffset(8, 90), ScrollBarImageColor3 = C.Violet, ScrollBarThickness = 4,
		ScrollingDirection = Enum.ScrollingDirection.Y, Size = UDim2.new(1, -16, 1, -98),
	}, panel)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	make("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4) }, list)
	window = { Panel = panel, List = list, Tabs = tabs }
	showPage(page)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = close
	end
end

local function refreshButton()
	if openButton then
		openButton.Visible = ShopScreen.mayOpen() and window == nil and not ShopScreen.isOpen()
	end
	if levelLabel then
		levelLabel.Text = `Level {if state then Progression.levelOf(state.Xp) else 1}`
	end
end

function ProgressScreen.open(name: string?)
	if ShopScreen.mayOpen() and not ShopScreen.isOpen() then
		page = name or page
		buildWindow()
		refreshButton()
	end
end

function ProgressScreen.close()
	if window then
		window.Panel:Destroy()
		window = nil
		GuiService.SelectedObject = nil
	end
	refreshButton()
end

---- The card after a round

local function closeCard()
	if card then
		card:Destroy()
		card = nil
	end
end

local function showCard(paid: any)
	closeCard()
	if not paid.Active then
		Toast.show("No reward: you didn't take part in this round")
		return
	end
	local mine: Frame = make("Frame", { Name = "Reward", Active = true, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.Panel, Size = UDim2.fromOffset(300, 340) }, area)
	card = mine
	ShopLook.round(mine, 14)
	local color = if paid.Won then C.Gold else C.Cyan
	ShopLook.outline(mine, color, 2.5)
	ShopLook.glow(mine, C.Violet, 24)
	local size = JobScreen.fit(mine)
	local scale = make("UIScale", { Scale = size * 0.8 }, mine)
	ShopLook.tween(scale, 0.25, { Scale = size }, Enum.EasingStyle.Back)
	line(mine, if paid.Won then "You won!" else "Good round!", 14, 8, 56, 32, { Name = "Title", FontFace = ShopLook.Title, TextColor3 = color })
	local close = make("TextButton", {
		Name = "Close", AnchorPoint = Vector2.new(1, 0), AutoButtonColor = false, BackgroundColor3 = C.Pink, FontFace = ShopLook.Bold,
		Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(40, 36), Text = "X", TextColor3 = C.Text, TextSize = 18,
	}, mine)
	ShopLook.round(close, 8)
	close.Activated:Connect(closeCard)
	ShopLook.padKey(close, Enum.KeyCode.ButtonB, closeCard, UDim2.fromScale(0, 1))

	local list = make("ScrollingFrame", {
		AutomaticCanvasSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, CanvasSize = UDim2.new(), Position = UDim2.fromOffset(12, 50),
		ScrollBarImageColor3 = C.Violet, ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.Y, Size = UDim2.fromOffset(276, 176),
	}, mine)
	make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local level, into, need = Progression.levelOf(paid.XpBefore)
	local label = line(mine, `Level {level}`, 14, 264, 14, 24, { Name = "Level", FontFace = ShopLook.Title, TextColor3 = C.Cyan })
	local sum = line(mine, "", 14, 234, 14, 26, { Name = "Sum", TextColor3 = C.Gold })
	local fill = bar(mine, into / need, C.Cyan, { Position = UDim2.fromOffset(14, 294), Size = UDim2.new(1, -28, 0, 12) })
	local unlocked = line(mine, "", 14, 312, 14, 20, { Name = "Unlocked", TextColor3 = C.SoftText })

	task.spawn(function()
		task.wait(0.35)
		local coins, xp = 0, 0
		for index, entry in paid.Lines do
			if card ~= mine then
				return
			end
			local box = make("Frame", { BackgroundColor3 = C.Box, LayoutOrder = index, Size = UDim2.new(1, -6, 0, 26) }, list)
			ShopLook.round(box, 6)
			line(box, entry.Text, 8, 3, if entry.Xp > 0 then 104 else 50, 20)
			text(box, {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), RichText = true, Size = UDim2.new(0, 94, 1, 0), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right,
				Text = `<font color="#FFCD50">+{entry.Coins}</font>` .. if entry.Xp > 0 then `  <font color="#50E6FF">{entry.Xp} XP</font>` else "",
			})
			list.CanvasPosition = Vector2.new(0, 9999)
			coins += entry.Coins
			xp += entry.Xp
			sum.Text = `+{coins} coins   +{xp} XP`
			JobSounds.note(math.min(index, 9), 0.25)
			task.wait(0.22)
		end
		-- The bar fills up, level by level
		local after, newInto, newNeed = Progression.levelOf(paid.XpAfter)
		while level < after and card == mine do
			ShopLook.tween(fill, 0.4, { Size = UDim2.fromScale(1, 1) })
			task.wait(0.42)
			level += 1
			fill.Size = UDim2.fromScale(0, 1)
			label.Text = `Level {level}!`
			local pop = make("UIScale", { Scale = 1.3 }, label)
			ShopLook.tween(pop, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
			task.delay(0.45, pop.Destroy, pop)
			JobSounds.done("Level")
			Moments.confetti(30)
			for _, category in { "Titles", "Emotes" } do
				for _, item in Catalog.inCategory(category) do
					local unlock: any = item.Unlock
					if unlock and unlock.Stat == "Level" and unlock.Amount == level and item.Availability == "OnSale" then
						unlocked.Text = `New in the shop, free: {item.Name}`
						unlocked.TextColor3 = C.Green
					end
				end
			end
		end
		if card ~= mine then
			return
		end
		ShopLook.tween(fill, 0.4, { Size = UDim2.fromScale(newInto / newNeed, 1) })
		if unlocked.Text == "" then
			unlocked.Text = `{newInto} of {newNeed} XP`
		end
		task.wait(7)
		if card == mine then
			closeCard()
		end
	end)
end

---- Start

local function addButton()
	if openButton then
		openButton:Destroy()
	end
	local small = isSmall()
	local size = if small then Vector2.new(112, 40) else Vector2.new(164, 56)
	local new = make("TextButton", {
		Name = "ProgressButton", AnchorPoint = Vector2.new(0, 0.5), AutoButtonColor = false, BackgroundTransparency = 1,
		-- Under the shop's button
		Position = UDim2.new(0, 10, if small then 0.36 else 0.5, size.Y + 8), Size = UDim2.fromOffset(size.X, size.Y), Text = "",
	}, area)
	ShopLook.slant(new, size, 14)(C.Panel, C.Cyan)
	levelLabel = text(new, { FontFace = ShopLook.Title, Size = UDim2.fromScale(1, 1), TextSize = size.Y * 0.4, TextXAlignment = Enum.TextXAlignment.Center })
	ShopLook.springy(new)
	local function open()
		ProgressScreen.open()
	end
	new.Activated:Connect(open)
	ShopLook.padKey(new, Enum.KeyCode.DPadRight, open)
	openButton = new
	refreshButton()
end

function ProgressScreen.Start()
	gui = make("ScreenGui", { Name = "ProgressScreen", DisplayOrder = 5, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	area = make("Frame", { Name = "Area", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	addButton()

	progressEvent.OnClientEvent:Connect(function(what: string, data: any)
		if what == "State" then
			state = data
			refreshButton()
			if window then
				showPage(page, true)
			end
			-- Someone's very first visit starts with how to play.
			local phase = roundState:GetAttribute("Phase")
			if not helpShown and (data.Stats.Rounds or 0) == 0 and (phase == "Waiting" or phase == "Lobby") then
				ProgressScreen.open("Help")
			end
			helpShown = true
		elseif what == "Result" then
			result = data
			if data.Won then
				task.delay(3, Moments.confetti, 70) -- after the Copycat was shown
			end
		end
	end)

	local function onPhase()
		local phase = roundState:GetAttribute("Phase")
		if phase == "Roles" or phase == "Reveal" then
			ProgressScreen.close()
			closeCard()
		elseif (phase == "Lobby" or phase == "Waiting") and result then
			local paid = result
			result = nil
			showCard(paid)
		end
		task.defer(refreshButton) -- the shop decides first whether it may be open
	end
	roundState:GetAttributeChangedSignal("Phase"):Connect(onPhase)
	roleGiven.OnClientEvent:Connect(function()
		task.defer(function()
			if not ShopScreen.mayOpen() then
				ProgressScreen.close()
			end
			refreshButton()
		end)
	end)
	ShopScreen.onToggle(function()
		if ShopScreen.isOpen() then -- only one window at a time
			ProgressScreen.close()
			closeCard()
		end
		refreshButton()
	end)

	local resizes = 0
	area:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		resizes += 1
		local mine = resizes
		task.wait(0.1)
		if resizes == mine then
			addButton()
			if window then
				buildWindow()
				refreshButton()
			end
			if card then
				(card:FindFirstChildOfClass("UIScale") :: UIScale).Scale = JobScreen.fit(card)
			end
		end
	end)
end

return ProgressScreen
