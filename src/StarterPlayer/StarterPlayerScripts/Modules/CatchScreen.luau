--!strict
-- CatchScreen: the Copycat's catch button, and the short messages round a catch.
-- The server says whom the Copycat could catch now. This only shows it and reports the button.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local catchEvent = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CatchEvent") :: RemoteEvent
local CheckScreen = require(script.Parent.CheckScreen)
local JobScreen = require(script.Parent.JobScreen)
local JobSounds = require(script.Parent.JobScreen.JobSounds)
local ShopLook = require(script.Parent.ShopScreen.ShopLook)
local Moments = require(script.Parent.Moments)
local Options = require(script.Parent.Options)
local Toast = require(script.Parent.Toast)

local make, text, C = ShopLook.make, ShopLook.text, ShopLook.Colors
local RED = Color3.fromRGB(255, 90, 90) -- red is only for the Copycat

local target: string? = nil
local readyAt = 0
local raisedUntil = 0
local raisedAt = "" -- the friend's name

local CatchScreen = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function catch()
	if target and now() >= readyAt and not CheckScreen.isOpen() and not JobScreen.isBusy() then
		catchEvent:FireServer()
	end
end

function CatchScreen.Start()
	local gui = make("ScreenGui", {
		Name = "CatchScreen",
		DisplayOrder = 3,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, nil)
	local area = make("Frame", { Name = "Area", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	-- A red edge round the screen while the mask is raised at you
	local edge = make("Frame", { Name = "Danger", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16), Visible = false }, area)
	local edgeLine = ShopLook.outline(edge, RED, 16, 0.25)

	local size = Vector2.new(290, 50)
	local prompt = make("TextButton", {
		Name = "Catch",
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.5, 0.46), -- above the buttons for a Check and a job
		Size = UDim2.fromOffset(size.X, size.Y),
		Text = "",
		Visible = false,
	}, area)
	local scale = make("UIScale", {}, prompt)
	ShopLook.slant(prompt, size, 12)(C.Panel, RED)
	local key = text(prompt, {
		Name = "Key",
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = RED,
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
		AnchorPoint = Vector2.new(0, 0.5),
		FontFace = ShopLook.Title,
		Position = UDim2.new(0, 72, 0.5, 0),
		Size = UDim2.new(1, -90, 0, 24),
		TextScaled = true,
	})
	make("UITextSizeConstraint", { MaxTextSize = 20 }, label)
	prompt.Activated:Connect(catch)
	local function showKey()
		local input = UserInputService.PreferredInput
		key.Text = if input == Enum.PreferredInput.Touch then "Tap" elseif input == Enum.PreferredInput.Gamepad then "R1" else "F"
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(showKey)
	showKey()

	local context = make("InputContext", { Name = "CatchContext" }, nil)
	local action = make("InputAction", { Name = "Catch", Type = Enum.InputActionType.Bool }, context)
	for _, keyCode in { Enum.KeyCode.F, Enum.KeyCode.ButtonR1 } do
		make("InputBinding", { KeyCode = keyCode }, action)
	end
	action.Pressed:Connect(catch)
	context.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local dangerUntil = 0
	catchEvent.OnClientEvent:Connect(function(what: string, a: any, b: any)
		if what == "Target" then
			target, readyAt = a, b
		elseif what == "Raised" then
			raisedAt, raisedUntil = a, b
			JobSounds.whoosh()
		elseif what == "Danger" then
			dangerUntil = a
			CheckScreen.banner("Run!", "The Copycat raised its mask next to you", RED, 1.6)
			for index = 0, 2 do
				task.delay(index * 0.18, JobSounds.note, 9, 0.6)
			end
			JobSounds.heart(math.max(1, a - now()) + 0.6)
			Moments.shake(0.25)
		elseif what == "Missed" then
			CheckScreen.banner(`{a} got away`, "Wait a moment before the next try", C.Gold, 2)
			JobSounds.wrong()
		elseif what == "Caught" then
			dangerUntil = 0
			if b then
				JobSounds.boom()
				Moments.mask(RED)
				Moments.flash(RED, 0.5)
				Moments.shake(0.6)
				CheckScreen.banner("You were caught!", "You are an Echo now. Fool your friends!", C.Violet, 5)
			else
				if a == raisedAt then -- only the Copycat knows this name
					raisedAt = ""
					JobSounds.boom()
					Moments.flash(C.Violet, 0.35)
				end
				Toast.show(`{a} was caught`)
			end
			for index, step in { 7, 3, 0 } do
				task.delay((index - 1) * 0.12, JobSounds.note, step, 0.45)
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		local time = now()
		edge.Visible = time < dangerUntil
		if edge.Visible then
			edgeLine.Transparency = if Options.values.Calm then 0.3 else 0.3 + math.sin(time * 14) * 0.25
		end
		local raised = time < raisedUntil
		local visible = (target ~= nil or raised) and not CheckScreen.isOpen() and not JobScreen.isBusy()
		if visible and not prompt.Visible then
			local goal = if math.min(area.AbsoluteSize.X, area.AbsoluteSize.Y) < 560 then 0.85 else 1.1
			-- On a phone held upright it goes below the Copycat's list, between the other two buttons.
			local upright = area.AbsoluteSize.Y > area.AbsoluteSize.X
			prompt.Position = UDim2.fromScale(0.5, if upright then 0.67 else 0.46)
			scale.Scale = goal * 0.8
			ShopLook.tween(scale, 0.2, { Scale = goal }, Enum.EasingStyle.Back)
		end
		prompt.Visible = visible
		if raised then
			label.Text = `Stay near {raisedAt}!`
		elseif target then
			local wait = math.ceil(readyAt - time)
			label.Text = if wait > 0 then `Catch again in {wait} s` else `Catch {target}`
		end
	end)
end

return CatchScreen
