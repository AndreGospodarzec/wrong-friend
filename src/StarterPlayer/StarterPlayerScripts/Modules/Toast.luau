--!strict
-- Toast: the short messages at the right edge of the screen. Every screen uses this one stack, so two
-- messages never lie on top of each other. They slide in, wait a moment and fade out.
-- They lie below the panel of a Copycat or an Echo, and never take a tap.

local Players = game:GetService("Players")

local ShopLook = require(script.Parent.ShopScreen.ShopLook)

local Toast = {}

local C = ShopLook.Colors
local MOST = 3 -- at the same time, and one less on a phone. The oldest one makes room.
local GAP = 5
local SLIDE = 26 -- pixels
local SHORTEST, LONGEST = 2.6, 4.5 -- seconds. Longer messages stay longer.

type Message = { Label: TextLabel, Until: number }

local gui: ScreenGui? = nil
local messages: { Message } = {} -- newest first

local function getGui(): ScreenGui
	local own = gui
	if not own then
		own = ShopLook.make("ScreenGui", { Name = "Toast", DisplayOrder = 6, ResetOnSpawn = false }, nil)
		gui = own;
		(own :: ScreenGui).Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	return own :: ScreenGui
end

-- The shop fills the screen and has its X at the top right, so there the messages wait at the bottom.
local function shopIsOpen(own: ScreenGui): boolean
	local shop = (own.Parent :: Instance):FindFirstChild("ShopScreen")
	local dim = shop and shop:FindFirstChild("Dim") :: GuiObject?
	return dim ~= nil and dim.Visible
end

local function places(own: ScreenGui): { number }
	local hud = ShopLook.hud(own.AbsoluteSize)
	local result = {}
	if shopIsOpen(own) then
		local y = own.AbsoluteSize.Y - 10
		for index, message in messages do
			y -= message.Label.AbsoluteSize.Y + GAP
			result[index] = y
		end
		return result
	end
	local y = math.max(hud.Top, ShopLook.rightEnd() + 8)
	for index, message in messages do
		result[index] = y
		y += message.Label.AbsoluteSize.Y + GAP
	end
	return result
end

local function stack(seconds: number)
	for index, y in places(getGui()) do
		ShopLook.tween(messages[index].Label, seconds, { Position = UDim2.new(1, -8, 0, y) })
	end
end

local function remove(message: Message)
	local index = table.find(messages, message)
	if not index then
		return
	end
	table.remove(messages, index)
	ShopLook.fade(message.Label, false, 0.2)
	ShopLook.tween(message.Label, 0.2, { Position = message.Label.Position + UDim2.fromOffset(SLIDE, 0) })
	task.delay(0.22, message.Label.Destroy, message.Label)
	stack(0.2)
end

local function waitFor(message: Message)
	task.spawn(function()
		while os.clock() < message.Until do
			task.wait(message.Until - os.clock())
		end
		remove(message)
	end)
end

-- Green is for something you did, gold for a warning or a refusal, red only for the Copycat.
function Toast.show(words: string, color: Color3?)
	local own = getGui()
	local lasts = os.clock() + math.clamp(1.2 + #words * 0.06, SHORTEST, LONGEST)
	for _, message in messages do
		if message.Label.Text == words then
			message.Until = lasts -- the same words again only stay longer
			return
		end
	end
	local hud = ShopLook.hud(own.AbsoluteSize)
	local widest = if hud.Small and hud.Upright then own.AbsoluteSize.X * 0.38 - 16 else hud.Column
	local label = ShopLook.text(own, {
		Name = "Message",
		AnchorPoint = Vector2.new(1, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = C.Panel,
		BackgroundTransparency = 0.2,
		FontFace = ShopLook.Medium,
		Text = words,
		TextSize = hud.Text,
		TextWrapped = true,
	})
	ShopLook.make("UISizeConstraint", { MaxSize = Vector2.new(widest, math.huge) }, label)
	ShopLook.make("UIPadding", {
		PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 9),
		PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5),
	}, label)
	ShopLook.round(label, 7)
	ShopLook.outline(label, color or C.Violet, 1, 0.45)
	ShopLook.make("Frame", { Name = "Mark", BackgroundColor3 = color or C.Violet, Position = UDim2.fromOffset(-7, 0), Size = UDim2.new(0, 2, 1, 0) }, label)

	local message: Message = { Label = label, Until = lasts }
	table.insert(messages, 1, message)
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		stack(0.1)
	end)
	label.Position = UDim2.new(1, -8 + SLIDE, 0, places(own)[1])
	ShopLook.fade(label, false, 0)
	ShopLook.fade(label, true, 0.2)
	stack(0.2)
	while #messages > (if hud.Small then MOST - 1 else MOST) do
		remove(messages[#messages])
	end
	waitFor(message)
end

function Toast.Start()
	-- The Copycat's panel and the size of the screen can change while a message is up.
	local own = getGui()
	ShopLook.onRightMoved(function()
		stack(0.15)
	end)
	own:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		stack(0)
	end)
end

return Toast
