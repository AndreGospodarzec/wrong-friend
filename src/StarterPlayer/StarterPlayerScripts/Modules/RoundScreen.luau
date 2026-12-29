--!strict
-- RoundScreen: the clock, your own role and what to do now.
-- It only shows what the server sent. It decides nothing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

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
		Friend = { "Meet at the fountain", "Take a souvenir and a drink. Remember who takes what!" },
		Copycat = { "Meet at the fountain", "Take a souvenir and a drink, like everyone else" },
	},
	Main = {
		Friend = { "The mall is open", "Do jobs, and mark the friends you see" },
		Copycat = { "The mall is open", "Stay near a friend to study them, then copy them" },
	},
}
local RED = Color3.fromRGB(255, 90, 90) -- red is only for the Copycat
local PALE = Color3.fromRGB(205, 195, 255)
local HURRY = 10 -- the clock turns gold for the last seconds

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
		Padding = UDim.new(0, 4),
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
		BackgroundTransparency = 0.08,
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(330, 176),
		Visible = false,
	}, gui)
	ShopLook.round(card, 16)
	local cardLine = ShopLook.outline(card, C.Cyan, 2.5)
	local cardGlow = ShopLook.glow(card, C.Cyan, 26)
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
	local message = line("Message", 82, 36, ShopLook.Title, 30)
	local detail = line("Detail", 120, 44, ShopLook.Medium, 17)
	-- The special rule of this round, under the card
	local twist = ShopLook.pill(card, C.Gold, {
		Name = "Twist",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 10),
		TextColor3 = C.Gold,
		TextSize = 16,
		Visible = false,
	})
	local icon: Frame? = nil
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local size = 1
	local function fit()
		local space = gui.AbsoluteSize
		local small = math.min(space.X, space.Y) < 560
		timer.TextSize = if small then 21 else 34
		info.TextSize = if small then 11 else 17
		size = math.clamp(math.min(space.X / 380, space.Y / 400), 0.6, 1.3)
		cardScale.Scale = size
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local shown = ""
	local function showCard(title: string, words: string, color: Color3)
		card.Visible = title ~= ""
		message.Text, detail.Text = title, words
		message.TextColor3, cardLine.Color, cardGlow.Color = color, color, color
		if title ~= shown then
			shown = title
			if icon then
				icon:Destroy()
				icon = nil
			end
			if title ~= "" then
				icon = ShopLook.icon(card, "Mask", { if color == RED then RED else C.Text }, {
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 12),
					Size = UDim2.fromOffset(66, 66),
				})
				cardScale.Scale = size * 0.7
				ShopLook.tween(cardScale, 0.35, { Scale = size }, Enum.EasingStyle.Back)
			end
		end
	end

	local myRole: string? = nil

	local function refresh()
		local phase = roundState:GetAttribute("Phase")
		local playing = PHASE_NAMES[phase] ~= nil and phase ~= "Lobby"
		local isCopycat = myRole == "Copycat"
		local isEcho = myRole == "Echo"
		local roleColor = if isCopycat then RED elseif isEcho then PALE else C.Cyan
		cover.Visible = playing and phase ~= "Reveal" and myRole == nil
		info.Visible = false
		local twistName = roundState:GetAttribute("TwistName")
		twist.Visible = twistName ~= nil and phase == "Roles" and not cover.Visible
		twist.Text = `Special round: {twistName or ""}`

		if phase == "Waiting" then
			showCard("Waiting for players", `{#Players:GetPlayers()} here, {GameSettings.Players.Min} needed`, C.Cyan)
		elseif cover.Visible then
			showCard("A round is running", "You join the next one. Look at the shop or your goals until then.", C.Cyan)
		elseif phase == "Roles" then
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
				local role = if isCopycat then "Copycat" elseif isEcho then "Echo" elseif myRole == "Escaped" then "You are out" else "Friend"
				info.Visible = true
				info.Text = `{role}  |  Escaped {roundState:GetAttribute("Escaped")} of {roundState:GetAttribute("MustEscape")}`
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
		end
		refresh()
		local goal = if name == "Phase" and myRole then (GOALS :: any)[phase] else nil
		if goal then
			local words = if myRole == "Copycat" then goal.Copycat else goal.Friend
			CheckScreen.banner(words[1], words[2], C.Cyan, 4)
			local twistName = roundState:GetAttribute("TwistName")
			if phase == "Main" and twistName then
				task.delay(4.3, function()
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
		timer:SetAttribute("Phase", phase)
		timer.Text = string.format('<font size="%d" color="#B9B9E1">%s</font>  %d:%02d', math.floor(timer.TextSize * 0.55), phaseName, left // 60, left % 60)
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
