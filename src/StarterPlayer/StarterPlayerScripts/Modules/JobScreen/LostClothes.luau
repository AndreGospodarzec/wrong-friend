--!strict
-- Fold the clothes: shirts come one by one, and each goes into the box with the same pattern.

local JobSounds = require(script.Parent.JobSounds)
local ShopLook = require(script.Parent.Parent.ShopScreen.ShopLook)

local C = ShopLook.Colors
local rgb = Color3.fromRGB
local make = ShopLook.make
local COLORS = { rgb(80, 200, 255), rgb(255, 130, 210), rgb(255, 200, 90), rgb(120, 225, 150), rgb(170, 135, 255) }
local PATTERNS = { "Stripes", "Dots", "Plain", "Checks" }
local INK = rgb(28, 24, 60)

-- Draws a pattern over a box. All numbers are shares of the box.
local function addPattern(box: GuiObject, pattern: string)
	local function mark(x: number, y: number, w: number, h: number, corner: number)
		local part = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = INK,
			BackgroundTransparency = 0.15,
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(w, h),
		}, box)
		make("UICorner", { CornerRadius = UDim.new(corner, 0) }, part)
		return part
	end
	if pattern == "Stripes" then
		for index = 1, 3 do
			mark(0.5, index * 0.25, 1, 0.11, 0)
		end
	elseif pattern == "Dots" then
		for index = 0, 5 do
			local dot = mark(0.28 + index % 2 * 0.44, 0.2 + index // 2 * 0.3, 0.2, 0.2, 0.5)
			dot.SizeConstraint = Enum.SizeConstraint.RelativeXX
		end
	elseif pattern == "Checks" then
		for index = 0, 11 do
			if (index % 3 + index // 3) % 2 == 0 then
				mark((index % 3 + 0.5) / 3, (index // 3 + 0.5) / 4, 1 / 3, 1 / 4, 0)
			end
		end
	end
end

local function addShirt(parent: Instance, color: Color3, pattern: string, position: UDim2, size: number): (Frame, { Frame })
	local shirt = make("Frame", {
		Name = "Shirt",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Position = position,
		Size = UDim2.fromOffset(size, size),
	}, parent)
	local sleeves = {}
	for index, side in { -1, 1 } do
		local sleeve = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = color:Lerp(INK, 0.12),
			Position = UDim2.fromScale(0.5 + side * 0.32, 0.3),
			Rotation = side * -35,
			Size = UDim2.fromScale(0.26, 0.46),
		}, shirt)
		ShopLook.round(sleeve, 6)
		sleeves[index] = sleeve
	end
	local chest = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = color,
		ClipsDescendants = true,
		Position = UDim2.fromScale(0.5, 0.53),
		Size = UDim2.fromScale(0.56, 0.9),
		ZIndex = 2,
	}, shirt)
	addPattern(chest, pattern)
	return shirt, sleeves
end

local LostClothes = {}

function LostClothes.start(play: any)
	local total = #play.Answers
	local done = 0
	local busy = false
	local boxes: { TextButton } = {}
	local current: Frame? = nil
	local sleeves: { Frame } = {}
	local waiting: { Frame } = {}

	local function patternOf(index: number): string
		return PATTERNS[play.Show.Boxes[play.Answers[index]]]
	end
	local function showNext()
		local index = done + 1
		local shirt
		shirt, sleeves = addShirt(play.Box, COLORS[play.Show.Colors[index]], patternOf(index), UDim2.fromOffset(138, 58), 104)
		current = shirt
		local scale = make("UIScale", { Scale = 0.5 }, shirt)
		ShopLook.tween(scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
		for place, small in waiting do
			small.Visible = place > index
		end
	end

	-- The shirts still to come, small on the right
	for index = 2, total do
		waiting[index] = make("Frame", {
			BackgroundColor3 = COLORS[play.Show.Colors[index]],
			Position = UDim2.fromOffset(232, 110 - (total - index + 1) * 17),
			Size = UDim2.fromOffset(38, 13),
		}, play.Box)
		ShopLook.round(waiting[index], 4)
	end

	local function choose(boxIndex: number)
		local shirt = current
		if busy or not shirt or not play.IsOpen() then
			return
		end
		busy = true
		if not play.Try(done + 1, boxIndex) then
			play.Say("Look at the pattern", C.Gold)
			task.wait(0.4)
			busy = false
			return
		end
		done += 1
		current = nil
		play.SetProgress(done)
		play.Say(if done == total then "All folded!" else "Right!", C.Green)
		JobSounds.whoosh()
		-- Fold the sleeves in, fold it in half, and drop it into the box.
		for _, sleeve in sleeves do
			ShopLook.tween(sleeve, 0.12, { Position = UDim2.fromScale(0.5, 0.4), Rotation = 0 })
		end
		task.wait(0.12)
		ShopLook.tween(shirt, 0.12, { Size = UDim2.fromOffset(104, 46) })
		task.wait(0.12)
		local box = boxes[boxIndex]
		ShopLook.tween(shirt, 0.18, { Position = box.Position + UDim2.fromOffset(43, 36) })
		ShopLook.tween(shirt:FindFirstChildOfClass("UIScale") :: UIScale, 0.18, { Scale = 0.35 })
		task.wait(0.18)
		shirt:Destroy()
		JobSounds.note(done * 2)
		if done < total and play.IsOpen() then
			showNext()
		end
		busy = false
	end

	for index, patternIndex in play.Show.Boxes do
		local box = make("TextButton", {
			Name = `Box{index}`,
			AutoButtonColor = false,
			BackgroundColor3 = C.BoxLight,
			FontFace = ShopLook.Bold,
			Position = UDim2.fromOffset(5 + (index - 1) * 91, 124),
			Size = UDim2.fromOffset(84, 92),
			Text = PATTERNS[patternIndex],
			TextColor3 = C.Text,
			TextSize = 15,
			TextYAlignment = Enum.TextYAlignment.Bottom,
		}, play.Box)
		ShopLook.round(box, 10)
		ShopLook.outline(box, C.Cyan, 2)
		make("UIPadding", { PaddingBottom = UDim.new(0, 6) }, box)
		local swatch = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = C.SoftText,
			ClipsDescendants = true,
			Position = UDim2.new(0.5, 0, 0, 9),
			Size = UDim2.fromOffset(44, 54),
		}, box)
		addPattern(swatch, PATTERNS[patternIndex])
		ShopLook.springy(box)
		box.Activated:Connect(function()
			choose(index)
		end)
		boxes[index] = box
	end
	showNext()
	play.Ending = 0.6
	play.Say("Which box has this pattern?")
end

return LostClothes
