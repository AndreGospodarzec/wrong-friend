--!strict
-- Prepare an order: a sandwich with four ingredients, added in the order on the ticket.

local JobSounds = require(script.Parent.JobSounds)
local ShopLook = require(script.Parent.Parent.ShopScreen.ShopLook)

local C = ShopLook.Colors
local rgb = Color3.fromRGB
local BREAD = rgb(215, 155, 90)
local INGREDIENTS = {
	{ Name = "Cheese", Color = rgb(255, 205, 80) },
	{ Name = "Lettuce", Color = rgb(110, 220, 110) },
	{ Name = "Onion", Color = rgb(185, 125, 255) },
	{ Name = "Egg", Color = rgb(245, 245, 255) },
	{ Name = "Patty", Color = rgb(140, 88, 62) },
	{ Name = "Carrot", Color = rgb(255, 150, 60) },
}
local PLATE_Y = 116

local FoodOrder = {}

function FoodOrder.start(play: any)
	local done = 0
	local busy = false
	local layers: { Frame } = {}

	-- The ticket
	local steps: { TextLabel } = {}
	for index, answer in play.Answers do
		local item = INGREDIENTS[answer]
		local chip = ShopLook.text(play.Box, {
			Name = `Step{index}`,
			BackgroundColor3 = item.Color,
			BackgroundTransparency = 0,
			Position = UDim2.fromOffset(2 + (index - 1) * 69, 4),
			Size = UDim2.fromOffset(65, 28),
			Text = item.Name,
			TextColor3 = if item.Name == "Patty" then C.Text else C.Panel,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		ShopLook.round(chip, 7)
		steps[index] = chip
	end
	local pointer = ShopLook.make("Frame", {
		BackgroundColor3 = C.Cyan,
		Position = UDim2.fromOffset(2, 35),
		Size = UDim2.fromOffset(65, 4),
	}, play.Box)
	ShopLook.round(pointer, 2)

	local plate = ShopLook.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = C.SoftText,
		Position = UDim2.fromOffset(138, PLATE_Y),
		Size = UDim2.fromOffset(170, 8),
	}, play.Box)
	ShopLook.round(plate, 4)

	-- Drops one layer on the plate
	local function drop(color: Color3, width: number, height: number, isTop: boolean?)
		local y = PLATE_Y
		for _, layer in layers do
			y -= layer.Size.Y.Offset
		end
		local layer = ShopLook.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundColor3 = color,
			Position = UDim2.fromOffset(138, 44),
			Size = UDim2.fromOffset(width, height),
		}, play.Box)
		ShopLook.round(layer, if isTop then 9 else 4)
		ShopLook.tween(layer, 0.28, { Position = UDim2.fromOffset(138, y) }, Enum.EasingStyle.Bounce)
		table.insert(layers, layer)
	end
	drop(BREAD, 120, 11)

	local function serve()
		task.wait(0.25)
		drop(BREAD, 120, 17, true)
		task.wait(0.3)
		for _, layer in layers do
			ShopLook.tween(layer, 0.3, { Position = layer.Position + UDim2.fromOffset(260, 0) })
		end
		ShopLook.tween(plate, 0.3, { Position = plate.Position + UDim2.fromOffset(260, 0) })
		JobSounds.whoosh()
	end

	for index, item in INGREDIENTS do
		local button = ShopLook.make("TextButton", {
			Name = item.Name,
			AutoButtonColor = false,
			BackgroundColor3 = C.BoxLight,
			FontFace = ShopLook.Bold,
			Position = UDim2.fromOffset(4 + (index - 1) % 3 * 92, 130 + (index - 1) // 3 * 47),
			Size = UDim2.fromOffset(84, 40),
			Text = item.Name,
			TextColor3 = C.Text,
			TextSize = 15,
		}, play.Box)
		ShopLook.round(button, 8)
		ShopLook.outline(button, item.Color, 2)
		ShopLook.make("UIPadding", { PaddingBottom = UDim.new(0, 8) }, button)
		local swatch = ShopLook.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundColor3 = item.Color,
			Position = UDim2.new(0.5, 0, 1, 3),
			Size = UDim2.fromOffset(56, 7),
		}, button)
		ShopLook.round(swatch, 3)
		ShopLook.springy(button)
		button.Activated:Connect(function()
			if busy or done == #play.Answers or not play.IsOpen() then
				return
			end
			busy = true
			if play.Try(done + 1, index) then
				done += 1
				play.SetProgress(done)
				steps[done].BackgroundTransparency = 0.7
				steps[done].TextColor3 = C.SoftText
				drop(item.Color, 128, 10)
				JobSounds.note(done * 2)
				if done == #play.Answers then
					pointer.Visible = false
					play.Say("Order up!", C.Green)
					serve()
				else
					play.Say(`Now {INGREDIENTS[play.Answers[done + 1]].Name:lower()}`)
					ShopLook.tween(pointer, 0.15, { Position = UDim2.fromOffset(2 + done * 69, 35) })
				end
				task.wait(0.28)
			else
				play.Say(`Not yet. {INGREDIENTS[play.Answers[done + 1]].Name} comes first.`, C.Gold)
				task.wait(0.4)
			end
			busy = false
		end)
	end
	play.Ending = 1.3
	play.Say(`Start with {INGREDIENTS[play.Answers[1]].Name:lower()}`)
end

return FoodOrder
