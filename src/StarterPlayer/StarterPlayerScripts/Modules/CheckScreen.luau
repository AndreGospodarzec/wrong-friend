--!strict
-- CheckScreen: everything you see of a Memory Check.
--   Names: the window in which the checker secretly picks who is under the mask
--   Test: the window with the two questions, only for the suspect
--   Banner: what everyone sees (a Check is running, passed, the mask cracked)
-- It only shows what the server sent. Right answers are never sent before you answer.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameSettings = require(Shared:WaitForChild("GameSettings"))
local Sight = require(Shared:WaitForChild("Sight"))
local roundState = Shared:WaitForChild("RoundState")
local checkEvent = Shared:WaitForChild("CheckEvent") :: RemoteEvent
local JobScreen = require(script.Parent.JobScreen)
local JobSounds = require(script.Parent.JobScreen.JobSounds)
local ShopLook = require(script.Parent.ShopScreen.ShopLook)
local Toast = require(script.Parent.Toast)

local make, text, C = ShopLook.make, ShopLook.text, ShopLook.Colors
local SETTINGS = GameSettings.Checks
local RED = Color3.fromRGB(255, 90, 90) -- red is only for the Copycat
local DONT_KNOW = "I don't know"

type Window = { Kind: "Names" | "Test", Panel: Frame, Content: Frame, Body: Model?, Bars: { Frame } }

local gui: ScreenGui
local area: Frame
local window: Window? = nil
local held = 0
local jobsLeft: number? = nil
local running = false -- a Check or a chase
local tested = false -- the running Check is about you
local endsAt = 0
local waitUntil = 0
local named: string? = nil -- the name you picked, on this device only
local near: Model? = nil

local showBanner: (title: string?, detail: string?, color: Color3?, seconds: number?) -> ()

local CheckScreen = {}

-- The news for everyone, below the clock. Other screens use the same banner, so two messages never lie on top of each other.
function CheckScreen.banner(title: string?, detail: string?, color: Color3?, seconds: number?)
	showBanner(title, detail, color, seconds)
end

function CheckScreen.isRunning(): boolean
	return running
end

function CheckScreen.isOpen(): boolean
	return window ~= nil
end

local function now(): number
	return workspace:GetServerTimeNow()
end

-- The "Who is missing?" list would give away some answers, so it's hidden for the suspect.
local function setListVisible(isVisible: boolean)
	local screen = Players.LocalPlayer.PlayerGui:FindFirstChild("SightingsScreen")
	local list = screen and screen:FindFirstChild("List") :: Frame?
	if list then
		list.Visible = isVisible
	end
end

local function close()
	local old = window
	if not old then
		return
	end
	window = nil
	GuiService.SelectedObject = nil
	JobScreen.setCovered(false)
	setListVisible(true)
	local scale = old.Panel:FindFirstChildOfClass("UIScale") :: UIScale
	ShopLook.tween(scale, 0.12, { Scale = scale.Scale * 0.8 })
	task.delay(0.12, old.Panel.Destroy, old.Panel)
end

local function selectForGamepad(button: GuiObject?)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = button
	end
end

local function addWindow(kind: "Names" | "Test", hint: string): Window
	close()
	local panel = make("Frame", {
		Name = kind,
		Active = true, -- taps on it don't mark people behind it
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.Panel,
		Size = UDim2.fromOffset(300, 340),
	}, area)
	ShopLook.round(panel, 14)
	local line = ShopLook.outline(panel, C.Text, 2.5)
	make("UIGradient", { Color = ColorSequence.new(C.Cyan, C.Pink), Rotation = 25 }, line)
	ShopLook.glow(panel, C.Violet, 24)
	local size = JobScreen.fit(panel)
	local scale = make("UIScale", { Scale = size * 0.8 }, panel)
	ShopLook.tween(scale, 0.22, { Scale = size }, Enum.EasingStyle.Back)
	local title = text(panel, {
		Name = "Title",
		FontFace = ShopLook.Title,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.fromOffset(222, 28),
		Text = "Memory Check",
		TextScaled = true,
	})
	make("UIGradient", { Color = ColorSequence.new(C.Cyan, C.Pink), Rotation = 10 }, title)
	text(panel, {
		Name = "Hint",
		FontFace = ShopLook.Medium,
		Position = UDim2.fromOffset(12, 38),
		Size = UDim2.fromOffset(276, 18),
		Text = hint,
		TextColor3 = C.SoftText,
		TextScaled = true,
	})
	local content = make("CanvasGroup", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(6, 82),
		Size = UDim2.fromOffset(288, 206),
	}, panel)
	local mine: Window = { Kind = kind, Panel = panel, Content = content, Body = nil, Bars = {} }
	window = mine
	JobScreen.setCovered(true)
	return mine
end

local function bigButton(parent: Instance, props: { [string]: any }): TextButton
	local button = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = C.Box,
		FontFace = ShopLook.Bold,
		TextColor3 = C.Text,
		TextScaled = true,
	}, nil)
	for name, value in props do
		button[name] = value
	end
	make("UITextSizeConstraint", { MaxTextSize = 17 }, button)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
		PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5),
	}, button)
	ShopLook.round(button, 8)
	ShopLook.outline(button, C.Violet, 1.5, 0.3)
	button.Parent = parent
	ShopLook.springy(button)
	return button
end

local function paint(button: TextButton, fill: Color3, line: Color3, letters: Color3?)
	ShopLook.tween(button, 0.12, { BackgroundColor3 = fill, TextColor3 = letters or C.Text })
	local stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Color, stroke.Transparency = line, 0
end

-- The checker's window. Picking a name does nothing yet. Only the button below starts the Check.
local function showNames(body: Model, seen: string, choices: { Player })
	local mine = addWindow("Names", `You see {seen}. Who is under the mask?`)
	mine.Body = body
	mine.Content.Position = UDim2.fromOffset(6, 62)
	mine.Content.Size = UDim2.fromOffset(288, 214)
	local exit = bigButton(mine.Panel, {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = C.Pink,
		Modal = true, -- frees the mouse for players in first person
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(46, 28),
		Text = "X",
	})
	exit.Activated:Connect(close)

	local picked: any = nil -- a player, or false for "I don't know"
	local pickedName = ""
	local start = bigButton(mine.Panel, {
		Name = "Start",
		Position = UDim2.fromOffset(12, 284),
		Size = UDim2.fromOffset(276, 46),
		Text = "Pick a name first",
		TextColor3 = C.SoftText,
	})
	local buttons: { TextButton } = {}
	local function add(name: string, value: any, position: UDim2, size: UDim2)
		local button = bigButton(mine.Content, { Name = `Pick {name}`, Position = position, Size = size, Text = name })
		table.insert(buttons, button)
		button.Activated:Connect(function()
			JobSounds.click()
			picked, pickedName = value, name
			for _, other in buttons do
				paint(other, C.Box, C.Violet)
			end
			paint(button, C.Cyan, C.Cyan, C.Panel)
			paint(start, C.Pink, C.Pink)
			start.Text = "Start the Check"
		end)
	end
	local rows = math.max(1, math.ceil(#choices / 2))
	local height = math.min(44, (162 - (rows - 1) * 6) / rows)
	for index, player in choices do
		local column, row = (index - 1) % 2, (index - 1) // 2
		add(player.DisplayName, player, UDim2.fromOffset(6 + column * 141, 2 + row * (height + 6)), UDim2.fromOffset(135, height))
	end
	add(DONT_KNOW, false, UDim2.fromOffset(6, 170), UDim2.fromOffset(276, 40))
	start.Activated:Connect(function()
		if picked == nil or window ~= mine then
			return
		end
		JobSounds.whoosh()
		named = pickedName
		checkEvent:FireServer("Start", body, picked)
		close()
	end)
	selectForGamepad(buttons[1])
end

-- The suspect's window. The two bars at the top are the questions, the line below them is the time.
local function showTest(name: string, notes: string)
	local mine = addWindow("Test", `Answer as {name}. Real friends always pass.`)
	for index = 1, SETTINGS.Questions do
		local bar = make("Frame", {
			BackgroundColor3 = C.BoxLight,
			Position = UDim2.fromOffset(12 + (index - 1) * 140, 62),
			Size = UDim2.fromOffset(136, 6),
		}, mine.Panel)
		ShopLook.round(bar, 3)
		mine.Bars[index] = bar
	end
	make("Frame", {
		Name = "Time",
		BackgroundColor3 = C.Cyan,
		Position = UDim2.fromOffset(12, 73),
		Size = UDim2.fromOffset(276, 4),
	}, mine.Panel)
	text(mine.Panel, {
		Name = "Seconds",
		AnchorPoint = Vector2.new(1, 0),
		FontFace = ShopLook.Title,
		Position = UDim2.fromOffset(286, 8),
		Size = UDim2.fromOffset(48, 28),
		Text = "",
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local help = text(mine.Panel, {
		Name = "Notes",
		FontFace = ShopLook.Medium,
		Position = UDim2.fromOffset(12, 292),
		Size = UDim2.fromOffset(276, 40),
		Text = if notes ~= "" then `Your notes: {notes}` else "You have no notes about this person",
		TextColor3 = C.Gold,
		TextScaled = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	make("UITextSizeConstraint", { MaxTextSize = 15 }, help)
	setListVisible(false)
end

local function clearContent(content: Frame)
	for _, child in content:GetChildren() do
		child:Destroy()
	end
end

local function showQuestion(index: number, total: number, question: string, options: { string })
	local mine = window
	if not mine or mine.Kind ~= "Test" then
		return
	end
	if index > 1 then
		task.wait(0.45) -- long enough to see whether the last answer was right
		if window ~= mine then
			return
		end
	end
	local content = mine.Content :: any
	clearContent(content)
	content.GroupTransparency = 1
	content.Position = UDim2.fromOffset(26, 82)
	ShopLook.tween(content, 0.18, { GroupTransparency = 0, Position = UDim2.fromOffset(6, 82) })
	local label = text(content, {
		Name = "Question",
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.fromOffset(276, 42),
		Text = `{index}/{total}  {question}`,
		TextScaled = true,
		TextWrapped = true,
	})
	make("UITextSizeConstraint", { MaxTextSize = 18 }, label)
	local answered = false
	local first: TextButton? = nil
	for option, words in options do
		local column, row = (option - 1) % 2, (option - 1) // 2
		local button = bigButton(content, {
			Name = `Answer{option}`,
			Modal = true,
			Position = UDim2.fromOffset(6 + column * 141, 48 + row * 79),
			Size = UDim2.fromOffset(135, 73),
			Text = words,
			TextWrapped = true,
		})
		first = first or button
		button.Activated:Connect(function()
			if answered then
				return
			end
			answered = true
			JobSounds.click()
			paint(button, C.BoxLight, C.Text)
			button:SetAttribute("Picked", true)
			checkEvent:FireServer("Answer", index, option)
		end)
	end
	selectForGamepad(first)
end

local function showAnswered(index: number, isRight: boolean)
	local mine = window
	if not mine or mine.Kind ~= "Test" then
		return
	end
	local color = if isRight then C.Green else C.Gold
	ShopLook.tween(mine.Bars[index], 0.15, { BackgroundColor3 = color })
	for _, button in mine.Content:GetChildren() do
		if button:IsA("TextButton") and button:GetAttribute("Picked") then
			paint(button, color, color, C.Panel)
			button.Text = `{button.Text}\n{if isRight then "Right!" else "Not right"}`
		end
	end
	if isRight then
		JobSounds.note(4, 0.5)
		task.delay(0.08, JobSounds.note, 11, 0.5)
	else
		JobSounds.wrong()
	end
	if index == #mine.Bars then
		task.delay(0.6, function()
			if window == mine then
				clearContent(mine.Content)
				text(mine.Content, {
					Name = "Waiting",
					Size = UDim2.fromScale(1, 1),
					Text = "Waiting for the result...",
					TextSize = 18,
					TextXAlignment = Enum.TextXAlignment.Center,
				})
			end
		end)
	end
end

-- The banner below the clock, as wide as its words. While a window is open it would cover the window's
-- top, so then the news goes to the messages at the right edge.
-- Returns the function that shows a message in it.
local function addBanner(): (title: string?, detail: string?, color: Color3?, seconds: number?) -> ()
	local frame = make("Frame", {
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = C.Panel,
		BackgroundTransparency = 0.2,
		Visible = false,
	}, area)
	ShopLook.round(frame, 8)
	local line = ShopLook.outline(frame, C.Cyan, 1, 0.35)
	local words = make("Frame", { Name = "Words", AnchorPoint = Vector2.new(0.5, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Position = UDim2.fromScale(0.5, 0) }, frame)
	make("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, words)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
		PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 6),
	}, words)
	local function row(name: string, font: Font, order: number): TextLabel
		return text(words, {
			Name = name,
			AutomaticSize = Enum.AutomaticSize.Y,
			FontFace = font,
			LayoutOrder = order,
			Size = UDim2.fromScale(1, 0),
			Text = "",
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
	local title = row("Title", ShopLook.Title, 1)
	local detail = row("Detail", ShopLook.Medium, 2)
	detail.TextColor3 = C.SoftText
	make("Frame", { Name = "Time", AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = C.Cyan, Position = UDim2.new(0, 8, 1, -2), Size = UDim2.fromOffset(0, 2) }, frame)

	local function fitWords()
		local wide = math.max(title.TextBounds.X, if detail.Visible then detail.TextBounds.X else 0)
		frame.Size = UDim2.fromOffset(wide + 24, words.AbsoluteSize.Y)
	end
	local top = 0
	local function place()
		local hud = ShopLook.hud(area.AbsoluteSize)
		top = if hud.Small then 54 else math.floor(72 * hud.Scale)
		title.TextSize = if hud.Small then 14 else math.floor(18 * hud.Scale)
		detail.TextSize = hud.Text
		local widest = area.AbsoluteSize.X - (if hud.Upright then 40 else hud.Column * 2 + 56)
		words.Size = UDim2.fromOffset(math.clamp(widest, 150, 460), 0)
		frame.Position = UDim2.new(0.5, 0, 0, top)
	end
	words:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitWords)
	title:GetPropertyChangedSignal("TextBounds"):Connect(fitWords)
	detail:GetPropertyChangedSignal("TextBounds"):Connect(fitWords)
	area:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()

	local count = 0
	local wanted = false
	local function hide(mine: number)
		wanted = false
		ShopLook.fade(frame, false, 0.2)
		task.delay(0.2, function()
			if count == mine then
				frame.Visible = false
			end
		end)
	end
	RunService.RenderStepped:Connect(function()
		if wanted then
			frame.Visible = window == nil and not JobScreen.isBusy()
		end
	end)
	return function(newTitle, newDetail, color, seconds)
		count += 1
		local mine = count
		if not newTitle then
			hide(mine)
			return
		end
		title.Text, title.TextColor3 = newTitle, color or C.Text
		detail.Text = newDetail or ""
		detail.Visible = newDetail ~= nil
		fitWords()
		line.Color = color or C.Cyan
		wanted = true
		if window or JobScreen.isBusy() then
			Toast.show(if newDetail then `{newTitle}: {newDetail}` else newTitle, color)
		end
		ShopLook.fade(frame, false, 0)
		frame.Position = UDim2.new(0.5, 0, 0, top - 10)
		ShopLook.fade(frame, true, 0.2)
		ShopLook.tween(frame, 0.2, { Position = UDim2.new(0.5, 0, 0, top) })
		if seconds then
			task.delay(seconds, function()
				if count == mine then
					hide(mine)
				end
			end)
		end
	end
end

-- The nearest person you could check. Whether they are real doesn't matter here.
local function findNear(): Model?
	local own = Players.LocalPlayer.Character
	local folder = workspace:FindFirstChild("Bodies")
	if held < 1 or running or window or JobScreen.isBusy() or now() < waitUntil or not own or not folder then
		return nil
	end
	local best, bestDistance = nil, SETTINGS.Distance
	for _, body in folder:GetChildren() do
		local humanoid = body:FindFirstChildOfClass("Humanoid")
		local isEcho = body:FindFirstChild("WornEcho") ~= nil -- a pale Echo, not a decoy
		if body ~= own and not isEcho and humanoid and humanoid.Health > 0 and humanoid.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then
			local distance = ((body :: Model):GetPivot().Position - own:GetPivot().Position).Magnitude
			if distance <= bestDistance and Sight.between(own, body :: Model, SETTINGS.Distance) then
				best, bestDistance = body :: Model, distance
			end
		end
	end
	return best
end

local function openNear()
	if near and not window then
		JobSounds.click()
		checkEvent:FireServer("Open", near)
	end
end

local function addPrompt()
	local size = Vector2.new(290, 50)
	local prompt = make("TextButton", {
		Name = "OpenCheck",
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(size.X, size.Y),
		Text = "",
		Visible = false,
	}, area)
	local scale = make("UIScale", {}, prompt)
	ShopLook.slant(prompt, size, 12)(C.Panel, C.Pink)
	local key = text(prompt, {
		Name = "Key",
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = C.Pink,
		BackgroundTransparency = 0,
		Position = UDim2.new(0, 20, 0.5, 0),
		Size = UDim2.fromOffset(42, 32),
		TextColor3 = C.Panel,
		TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	ShopLook.round(key, 8)
	local label = text(prompt, {
		Name = "Label",
		FontFace = ShopLook.Title,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 72, 0.5, 0),
		Size = UDim2.new(1, -90, 0, 24), -- room for one line, so a long name gets smaller
		TextScaled = true,
	})
	make("UITextSizeConstraint", { MaxTextSize = 20 }, label)
	prompt.Activated:Connect(openNear)
	local function showKey()
		local input = UserInputService.PreferredInput
		key.Text = if input == Enum.PreferredInput.Touch then "Tap" elseif input == Enum.PreferredInput.Gamepad then "L1" else "Q"
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(showKey)
	showKey()

	local context = make("InputContext", { Name = "CheckContext" }, nil)
	for actionName, keys in { OpenCheck = { Enum.KeyCode.Q, Enum.KeyCode.ButtonL1 }, CloseCheck = { Enum.KeyCode.ButtonB } } do
		local action = make("InputAction", { Name = actionName, Type = Enum.InputActionType.Bool }, context)
		for _, keyCode in keys do
			make("InputBinding", { KeyCode = keyCode }, action)
		end
		action.Pressed:Connect(if actionName == "OpenCheck" then openNear else function()
			if window and window.Kind == "Names" then
				close()
			end
		end)
	end
	context.Parent = gui

	RunService.Heartbeat:Connect(function()
		local before = near
		near = findNear()
		if near then
			local humanoid = near:FindFirstChildOfClass("Humanoid") :: Humanoid
			label.Text = `Check {humanoid.DisplayName}`
		end
		if near ~= before then
			prompt.Visible = near ~= nil
			if near and not before then
				local goal = ShopLook.promptSlot(prompt)
				scale.Scale = goal * 0.8
				ShopLook.tween(scale, 0.2, { Scale = goal }, Enum.EasingStyle.Back)
			end
		end
	end)
end

-- The line below your jobs, at the top left
local function addStatus()
	local label = text(area, {
		Name = "Status",
		Text = "",
		ZIndex = 0,
	})
	ShopLook.hudLine(label, 2, C.Pink)
	return function()
		label.Visible = not window and JobScreen.showsLines()
		label.TextColor3 = if held > 0 then C.Cyan else C.Text
		local wait = math.ceil(waitUntil - now())
		if held > 0 and running then
			label.Text = "" -- the banner says what is going on
		elseif held > 0 and wait > 0 then
			label.Text = `Memory Check ready in {wait} s`
		elseif held > 0 then
			label.Text = "Check ready: walk up to someone"
		elseif jobsLeft then
			label.Text = `Memory Check: {jobsLeft} more {if jobsLeft == 1 then "job" else "jobs"}`
		else
			label.Text = ""
		end
	end
end

function CheckScreen.Start()
	gui = make("ScreenGui", {
		Name = "CheckScreen",
		DisplayOrder = 4,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, nil)
	area = make("Frame", { Name = "Area", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	addPrompt()
	local refreshStatus = addStatus()
	local banner = addBanner()
	showBanner = banner
	local bannerTime = (area:FindFirstChild("Banner") :: Frame):FindFirstChild("Time") :: Frame

	local function finish()
		tested, named = false, nil
		bannerTime.Visible = false
		close()
	end

	local handlers: { [string]: (...any) -> () } = {
		Wallet = function(newHeld: number, newJobsLeft: number?)
			if newHeld > held then
				Toast.show("You earned a Memory Check", C.Green)
			end
			held, jobsLeft = newHeld, newJobsLeft
			if held < 1 and window and window.Kind == "Names" then
				close()
			end
		end,
		Names = function(body: Model?, seen: string, choices: { Player })
			if body and not JobScreen.isBusy() and not running then
				showNames(body, seen, choices)
			end
		end,
		Refused = function(reason: string)
			named = nil
			Toast.show(reason, C.Gold)
		end,
		Began = function(name: string, newEndsAt: number)
			if window and window.Kind == "Names" then
				close()
				Toast.show("Someone else started a Memory Check", C.Gold)
			end
			running, endsAt = true, newEndsAt
			bannerTime.Visible = true
			banner(`{name} is being checked`, if named then `You named: {named}` else "Safe in the spotlight", C.Cyan, nil)
			JobSounds.note(7, 0.35)
		end,
		Tested = function(name: string, newEndsAt: number, notes: string)
			running, tested, endsAt = true, true, newEndsAt
			named = nil
			banner(nil)
			showTest(name, notes)
			JobSounds.whoosh()
		end,
		DecoyTested = function(name: string, newEndsAt: number)
			running, endsAt = true, newEndsAt
			bannerTime.Visible = true
			banner("They are checking you!", `They think you are {name}. Hold still`, C.Cyan, nil)
			JobSounds.whoosh()
		end,
		Popped = function(name: string)
			finish()
			banner(`{name} was a decoy`, "Only an Echo. The Check is used up", C.Violet, 4)
			JobSounds.whoosh()
		end,
		Question = showQuestion,
		Answered = showAnswered,
		Passed = function(name: string)
			local mine = named
			finish()
			banner(`{name} passed`, if mine then `You named: {mine}` else "Memory Check over", C.Green, 4)
			for index, step in { 0, 7, 12 } do
				task.delay((index - 1) * 0.1, JobSounds.note, step, 0.45)
			end
		end,
		Cracked = function()
			local wasMe = tested
			finish()
			banner(if wasMe then "Your mask cracked!" else "The mask cracked!", if wasMe then "Run! Don't let anyone touch you" else "Touch the red shadow to win", RED, nil)
			for index, step in { 5, 1, -4, -9 } do
				task.delay((index - 1) * 0.08, JobSounds.note, step, 0.6)
			end
		end,
		GotAway = function()
			banner("The Copycat got away", "It can't copy anyone for a while", RED, 4)
		end,
		Stopped = function()
			finish()
			banner("Memory Check stopped", nil, C.Gold, 3)
		end,
		Wait = function(untilTime: number)
			running, waitUntil = false, untilTime
		end,
	}
	checkEvent.OnClientEvent:Connect(function(what: string, ...: any)
		local handler = handlers[what]
		if handler then
			handler(...)
		end
	end)

	roundState:GetAttributeChangedSignal("Phase"):Connect(function()
		local phase = roundState:GetAttribute("Phase")
		if phase ~= "Main" and phase ~= "LightsOut" then
			running, held, jobsLeft, waitUntil = false, 0, nil, 0
			finish()
			if phase ~= "Fountain" then -- RoundScreen has just shown what to do there
				banner(nil)
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		local left = math.clamp((endsAt - now()) / SETTINGS.Duration, 0, 1)
		bannerTime.Size = UDim2.new(left, -16 * left, 0, 2)
		if window and window.Kind == "Test" then
			local bar = window.Panel:FindFirstChild("Time") :: Frame
			bar.Size = UDim2.fromOffset(276 * left, 4)
			bar.BackgroundColor3 = if left < 0.3 then C.Gold else C.Cyan
			local seconds = window.Panel:FindFirstChild("Seconds") :: TextLabel
			seconds.Text = `{math.ceil(left * SETTINGS.Duration)}`
		end
		refreshStatus()
	end)
	area:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if window then
			local scale = window.Panel:FindFirstChildOfClass("UIScale") :: UIScale
			scale.Scale = JobScreen.fit(window.Panel)
		end
	end)
end

return CheckScreen
