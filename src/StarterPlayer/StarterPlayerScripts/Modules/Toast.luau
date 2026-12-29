--!strict
-- Toast: one short message near the bottom of the screen.

local Players = game:GetService("Players")

local ShopLook = require(script.Parent.ShopScreen.ShopLook)

local Toast = {}

local PLACE = UDim2.fromScale(0.5, 0.985)
local label: TextLabel? = nil
local count = 0

local function make(): TextLabel
	local C = ShopLook.Colors
	local gui = ShopLook.make("ScreenGui", { Name = "Toast", DisplayOrder = 7, ResetOnSpawn = false }, nil)
	local text = ShopLook.text(gui, {
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = C.Panel,
		BackgroundTransparency = 0.1,
		Position = PLACE,
		Size = UDim2.fromScale(0.4, 0.075),
		TextScaled = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
	})
	ShopLook.make("UITextSizeConstraint", { MaxTextSize = 21 }, text)
	ShopLook.make("UIPadding", {
		PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3),
	}, text)
	ShopLook.round(text, 10)
	ShopLook.outline(text, C.Violet, 2)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return text
end

function Toast.show(message: string)
	local text = label or make()
	label = text
	count += 1
	local mine = count
	text.Text = message
	if not text.Visible then
		text.Position = PLACE + UDim2.fromOffset(0, 50) -- slides in from below
	end
	text.Visible = true
	ShopLook.tween(text, 0.25, { Position = PLACE }, Enum.EasingStyle.Back)
	task.delay(3, function()
		if count == mine then
			text.Visible = false
		end
	end)
end

return Toast
