--!strict
-- RoundScreen: the clock, your own role and what to do now.
-- It only shows what the server sent. It decides nothing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameSettings = require(Shared:WaitForChild("GameSettings"))
local roundState = Shared:WaitForChild("RoundState")
local roleGiven = Shared:WaitForChild("RoleGiven") :: RemoteEvent
local CheckScreen = require(script.Parent.CheckScreen)
local JobSounds = require(script.Parent.JobScreen.JobSounds)
local ShopLook = require(script.Parent.ShopScreen.ShopLook)

local make, text, C = ShopLook.make, ShopLook.text, ShopLook.Colors
local PHASE_NAMES = {
	Lobby = "Next round",
	Roles = "Roles",
	Fountain = "Fountain",
	Main = "Mall",
	LightsOut = "Lights out",
	Reveal = "Reveal",
}
-- What to do in each part, shown for a moment when it starts. LightsOut and RevealScreen show their own.
local GOALS = {
	Fountain = {
		Friend = { "Meet at the fountain", "Remember who takes what" },
		Copycat = { "Meet at the fountain", "Take something, like everyone else" },
	},
	Main = {
		Friend = { "The mall is open", "Do jobs. Tap a friend to mark them" },
		Copycat = { "The mall is open", "Study a friend, then copy them" },
	},
}
local ORDER = { "Roles", "Fountain", "Main", "LightsOut", "Reveal", "Lobby" }
local RED = Color3.fromRGB(255, 90, 90) -- red is only for the Copycat
local PALE = Color3.fromRGB(205, 195, 255)
local CARD_TIME = 4.5 -- seconds your role stays in the middle, before the mall is free to look at
local HURRY = 10 -- the clock turns gold for the last seconds

-- About how long it takes until the next round, for someone who waits. In whole 10 seconds.
local function untilNextRound(phase: string, left: number): string
	local at = table.find(ORDER, phase) or #ORDER
	for index = at + 1, #ORDER do
		left += (GameSettings.Phases :: any)[ORDER[index]]
	end
	left = math.ceil(left / 10) * 10
	return string.format("%d:%02d", left // 60, left % 60)
end

local RoundScreen = {}

function RoundScreen.Start()
	local gui = make("ScreenGui", { Name = "RoundScreen", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)

	-- Covers the mall for people who joined during a round, so they can't watch it for a friend.
	local cover = make("Frame", {
		Name = "Cover",
		BackgroundColor3 = C.Panel,
		Position = UDim2.fromOffset(0, -100),
		Size = UDim2.new(1, 0, 1, 200),
		Visible = false,
	}, gui)

	local top = make("Frame", {
		Name = "Top",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Position = UDim2.new(0.5, 0, 0, 4),
		Size = UDim2.fromScale(0.4, 0.2),
	}, gui)
	make("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 3),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, top)
	local timer = ShopLook.pill(top, C.Cyan, { Name = "Timer", FontFace = ShopLook.Title, LayoutOrder = 1, RichText = true, Visible = false })
	local timerLine = timer:FindFirstChildOfClass("UIStroke") :: UIStroke
	local timerScale = make("UIScale", {}, timer)
	local info = ShopLook.pill(top, C.Violet, { Name = "Info", LayoutOrder = 2, Visible = false })

	local card = make("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.Panel,
		BackgroundTransparency = 0.15,
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(280, 132),
		Visible = false,
	}, gui)
	ShopLook.round(card, 12)
	local cardLine = ShopLook.outline(card, C.Cyan, 1.5, 0.2)
	local cardScale = make("UIScale", {}, card)
	local function line(name: string, y: number, height: number, font: Font, limit: number): TextLabel
		local label = text(card, {
			Name = name,
			FontFace = font,
			Position = UDim2.fromOffset(14, y),
			Size = UDim2.new(1, -28, 0, height),
			Text = "",
			TextScaled = true,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		make("UITextSizeConstraint", { MaxTextSize = limit }, label)
		return label
	end
	local message = line("Message", 56, 28, ShopLook.Title, 23)
	local detail = line("Detail", 86, 36, ShopLook.Medium, 14)
	-- The special rule of this round, under the card
	local twist = ShopLook.pill(card, C.Gold, {
		Name = "Twist",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 8),
		TextColor3 = C.Gold,
		TextSize = 13,
		Visible = false,
	})
	local icon: Frame? = nil
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local size = 1
	local function fit()
		local space = gui.AbsoluteSize
		local hud = ShopLook.hud(space)
		timer.TextSize = if hud.Small then 18 else math.floor(26 * hud.Scale)
		info.TextSize = hud.Text
		size = math.clamp(math.min(space.X / 380, space.Y / 400), 0.75, 1.2)
		cardScale.Scale = size
		-- Roblox's chat would cover your tasks at the top left, and on a computer the bottom left is free.
		-- On a phone the walking control is there, so there the chat stays at the top, closed until you open it.
		local chat = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
		if chat then
			chat.VerticalAlignment = if hud.Small then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Bottom
			chat.HeightScale = if hud.Small then 1 else 0.7
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local shown = ""
	local function showCard(title: string, words: string, color: Color3)
		card.Visible = title ~= ""
		message.Text, detail.Text = title, words
		message.TextColor3, cardLine.Color = color, color
		if title ~= shown then
			shown = title
			if icon then
				icon:Destroy()
				icon = nil
			end
			if title ~= "" then
				icon = ShopLook.icon(card, "Mask", { if color == RED then RED else C.Text }, {
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 9),
					Size = UDim2.fromOffset(44, 44),
				})
				cardScale.Scale = size * 0.7
				ShopLook.tween(cardScale, 0.35, { Scale = size }, Enum.EasingStyle.Back)
			end
		end
	end

	local myRole: string? = nil
	local cardUntil = 0

	local function refresh()
		local phase = roundState:GetAttribute("Phase")
		local playing = PHASE_NAMES[phase] ~= nil and phase ~= "Lobby"
		local isCopycat = myRole == "Copycat"
		local isEcho = myRole == "Echo"
		local roleColor = if isCopycat then RED elseif isEcho then PALE else C.Cyan
		-- Roblox's player list lies on the top right corner. It is hidden for everyone alike, so it says
		-- nothing about who the Copycat is.
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not playing or phase == "Reveal")
		end)
		cover.Visible = playing and phase ~= "Reveal" and myRole == nil
		info.Visible = false
		local twistName = roundState:GetAttribute("TwistName")
		local showsRole = phase == "Roles" and os.clock() < cardUntil
		twist.Visible = twistName ~= nil and showsRole and not cover.Visible
		twist.Text = `Special round: {twistName or ""}`

		if phase == "Waiting" then
			showCard("", "", C.Cyan)
			info.Visible = true
			info.Text = `Waiting for players: {#Players:GetPlayers()} of {GameSettings.Players.Min}`
			info.TextColor3 = C.Cyan
		elseif cover.Visible then
			local left = math.max(0, roundState:GetAttribute("EndsAt") - workspace:GetServerTimeNow())
			showCard("A round is running", `You play in about {untilNextRound(phase, left)}. Look at the shop or your goals until then.`, C.Cyan)
		elseif showsRole then
			showCard(
				if isCopycat then "You are the Copycat" else "You are a friend",
				if isCopycat
					then "Stop the friends from escaping. Keep this secret."
					else `One of you is the Copycat. {roundState:GetAttribute("MustEscape")} friends must escape.`,
				roleColor
			)
		else
			showCard("", "", C.Cyan)
			if playing and phase ~= "Reveal" then
				local role = if isCopycat then "Copycat" elseif isEcho then "Echo" elseif myRole == "Escaped" then "Out" else "Friend"
				info.Visible = true
				info.Text = `{role}  |  Escaped {roundState:GetAttribute("Escaped")}/{roundState:GetAttribute("MustEscape")}`
				info.TextColor3 = roleColor
			end
		end
	end

	roleGiven.OnClientEvent:Connect(function(role: string)
		myRole = role
		refresh()
	end)
	roundState.AttributeChanged:Connect(function(name)
		local phase = roundState:GetAttribute("Phase")
		if name == "Phase" and (phase == "Lobby" or phase == "Waiting") then
			myRole = nil
		elseif name == "Phase" and phase == "Roles" then
			cardUntil = os.clock() + CARD_TIME
			task.delay(CARD_TIME + 0.05, refresh)
		end
		refresh()
		local goal = if name == "Phase" and myRole then (GOALS :: any)[phase] else nil
		if goal then
			local words = if myRole == "Copycat" then goal.Copycat else goal.Friend
			CheckScreen.banner(words[1], words[2], C.Cyan, 3.5)
			local twistName = roundState:GetAttribute("TwistName")
			if phase == "Main" and twistName then
				task.delay(4, function()
					if roundState:GetAttribute("Phase") == "Main" and not CheckScreen.isRunning() then
						CheckScreen.banner(twistName, roundState:GetAttribute("TwistText"), C.Gold, 4)
					end
				end)
			end
		end
	end)
	Players.PlayerAdded:Connect(refresh)
	Players.PlayerRemoving:Connect(function()
		task.defer(refresh)
	end)
	refresh()

	local lastLeft = -1
	RunService.RenderStepped:Connect(function()
		local phase = roundState:GetAttribute("Phase")
		local phaseName = PHASE_NAMES[phase]
		timer.Visible = phaseName ~= nil
		if not phaseName then
			return
		end
		local left = math.max(0, math.ceil(roundState:GetAttribute("EndsAt") - workspace:GetServerTimeNow()))
		if left == lastLeft and timer:GetAttribute("Phase") == phase then
			return
		end
		lastLeft = left
		if cover.Visible and left % 10 == 0 then
			refresh()
		end
		timer:SetAttribute("Phase", phase)
		timer.Text = string.format('<font size="%d" color="#B9B9E1">%s</font>  %d:%02d', math.floor(timer.TextSize * 0.6), phaseName, left // 60, left % 60)
		local hurry = left <= HURRY and (phase == "Main" or phase == "LightsOut")
		timer.TextColor3 = if hurry then C.Gold else C.Text
		timerLine.Color = if hurry then C.Gold else C.Cyan
		if hurry and left > 0 then
			timerScale.Scale = 1.12
			ShopLook.tween(timerScale, 0.4, { Scale = 1 })
			JobSounds.note(7, 0.12)
		end
	end)
end

return RoundScreen
