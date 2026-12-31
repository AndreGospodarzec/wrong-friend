--!strict
-- ShopLook: the shop's colours and its neon building blocks (panels, slanted boxes, icons).
-- Everything is drawn from simple shapes, so there are no pictures to load on a phone.

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ShopLook = {}

local rgb = Color3.fromRGB
local FONT = "rbxasset://fonts/families/GothamSSm.json"

-- No red here: red is only for the Copycat.
ShopLook.Colors = {
	Panel = rgb(15, 13, 34),
	Box = rgb(27, 23, 58),
	BoxLight = rgb(46, 40, 92),
	Text = rgb(255, 255, 255),
	SoftText = rgb(185, 185, 225),
	Cyan = rgb(80, 230, 255),
	Pink = rgb(255, 85, 205),
	Violet = rgb(150, 95, 255),
	Gold = rgb(255, 205, 80),
	Green = rgb(90, 235, 150),
}
ShopLook.Bold = Font.new(FONT, Enum.FontWeight.Bold)
ShopLook.Medium = Font.new(FONT, Enum.FontWeight.Medium)
ShopLook.Title = Font.new(FONT, Enum.FontWeight.Heavy, Enum.FontStyle.Italic)

function ShopLook.make(className: string, props: { [string]: any }, parent: Instance?): any
	local object: any = Instance.new(className :: any)
	if object:IsA("GuiObject") then
		object.BorderSizePixel = 0
	end
	for name, value in props do
		object[name] = value
	end
	object.Parent = parent
	return object
end
local make = ShopLook.make

function ShopLook.text(parent: Instance, props: { [string]: any }): TextLabel
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = ShopLook.Bold,
		TextColor3 = ShopLook.Colors.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, nil)
	for name, value in props do
		label[name] = value
	end
	label.Parent = parent
	return label
end

function ShopLook.round(parent: Instance, pixels: number)
	make("UICorner", { CornerRadius = UDim.new(0, pixels) }, parent)
end

function ShopLook.outline(parent: Instance, color: Color3, thickness: number, transparency: number?): UIStroke
	return make("UIStroke", {
		Color = color,
		Thickness = thickness,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

function ShopLook.glow(parent: Instance, color: Color3, size: number): UIShadow
	return make("UIShadow", {
		Color = color,
		BlurRadius = UDim.new(0, size),
		Transparency = 0.35,
		ShowBehindParent = false,
	}, parent)
end

function ShopLook.tween(object: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?): Tween
	local tween = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), goal)
	tween:Play()
	return tween
end

-- A short line of text on a dark rounded plate that is always as wide as its words.
function ShopLook.pill(parent: Instance, color: Color3, props: { [string]: any }): TextLabel
	local label = ShopLook.text(parent, {
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = ShopLook.Colors.Panel,
		BackgroundTransparency = 0.2,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	ShopLook.round(label, 10)
	ShopLook.outline(label, color, 1.5, 0.35)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
		PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 4),
	}, label)
	for name, value in props do
		(label :: any)[name] = value
	end
	return label
end

---- Where things are on the screen during a round
-- The middle stays free for the mall. Top left: your tasks, and the list of sightings below them.
-- Top middle: the clock and one banner. Top right: the private panel of a Copycat or an Echo, and
-- short messages below it. Bottom middle: buttons to press.

export type Hud = { Small: boolean, Upright: boolean, Scale: number, Column: number, Text: number, Top: number }

-- Every size in the round comes from here, so all screens grow and shrink together.
function ShopLook.hud(space: Vector2): Hud
	local small = math.min(space.X, space.Y) < 560
	local upright = space.Y > space.X
	local scale = if small then 0.85 else math.clamp(math.min(space.X / 1400, space.Y / 700), 0.95, 1.4)
	return {
		Small = small,
		Upright = upright,
		Scale = scale,
		Column = math.floor(if small then (if upright then space.X * 0.56 else math.clamp(space.X * 0.31, 170, 236)) else 262 * scale),
		Text = math.floor(if small then 11 else 13 * scale),
		-- On a phone held upright the columns start below the clock and the banner.
		Top = if small and upright then 98 else 8,
	}
end

-- Fades an object and everything in it, back to how see-through each part normally is.
local FADES = { "BackgroundTransparency", "TextTransparency", "Transparency" }
function ShopLook.fade(root: GuiObject, shown: boolean, seconds: number)
	local parts = root:GetDescendants()
	table.insert(parts, root)
	for _, part: any in parts do
		local goal = {}
		for _, name in FADES do
			local fits = if name == "Transparency"
				then part:IsA("UIStroke")
				elseif name == "TextTransparency" then part:IsA("TextLabel")
				else part:IsA("GuiObject")
			if fits then
				local normal = part:GetAttribute(name)
				if normal == nil then
					normal = part[name]
					part:SetAttribute(name, normal)
				end
				goal[name] = if shown then normal else 1
			end
		end
		for name, value in goal do
			if seconds <= 0 then
				part[name] = value
			else
				ShopLook.tween(part, seconds, { [name] = value })
			end
		end
	end
end

-- The lines at the top left: 1 is jobs, 2 is the Memory Check, 3 is your notes, 4 is a tip.
-- They belong to different screens. This stacks the ones in use, without gaps.
local lines: { [number]: TextLabel } = {}
local movedListeners: { () -> () } = {}
local linesEnd = 0

-- How far down the lines reach, in pixels.
function ShopLook.linesEnd(): number
	return linesEnd
end

function ShopLook.onLinesMoved(listener: () -> ())
	table.insert(movedListeners, listener)
end

local function stackLines()
	local y: number? = nil
	for row = 1, 4 do
		local label = lines[row]
		local gui = label and label:FindFirstAncestorOfClass("ScreenGui")
		if label and gui then
			y = y or ShopLook.hud(gui.AbsoluteSize).Top
			if gui.Enabled and label.Visible and label.Text ~= "" then
				label.Position = UDim2.fromOffset(8, y :: number)
				y = (y :: number) + label.AbsoluteSize.Y + 2
			end
		end
	end
	if y and y ~= linesEnd then
		linesEnd = y
		for _, listener in movedListeners do
			listener()
		end
	end
end

function ShopLook.hudLine(label: TextLabel, row: number, color: Color3)
	local gui = label:FindFirstAncestorOfClass("ScreenGui") :: ScreenGui
	label.AutomaticSize = Enum.AutomaticSize.Y -- a long line gets a second row instead of tiny letters
	label.BackgroundColor3 = ShopLook.Colors.Panel
	label.TextWrapped = true
	ShopLook.round(label, 6)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 6),
		PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3),
	}, label)
	make("Frame", { Name = "Mark", BackgroundColor3 = color, Position = UDim2.fromOffset(-7, 1), Size = UDim2.new(0, 2, 1, -2) }, label)
	lines[row] = label
	local function place()
		local hud = ShopLook.hud(gui.AbsoluteSize)
		label.TextSize = hud.Text
		label.Size = UDim2.fromOffset(hud.Column, 0)
		stackLines()
	end
	local function plate()
		local isEmpty = label.Text == ""
		label.BackgroundTransparency = if isEmpty then 1 else 0.35;
		(label:FindFirstChild("Mark") :: Frame).Visible = not isEmpty
		stackLines()
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	gui:GetPropertyChangedSignal("Enabled"):Connect(stackLines)
	label:GetPropertyChangedSignal("Text"):Connect(plate)
	label:GetPropertyChangedSignal("Visible"):Connect(stackLines)
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(stackLines)
	plate()
	place()
end

-- Puts a button to press at the bottom middle, below your own body, on the lowest free place. It keeps
-- that place while it can be seen, so buttons never swap places under a thumb. Call it when the button
-- appears. On a phone held upright the places are above the walking and jumping controls.
local places: { [GuiObject]: number } = {}

local function placePrompt(prompt: GuiObject): number
	local gui = prompt:FindFirstAncestorOfClass("ScreenGui")
	local hud = ShopLook.hud(if gui then gui.AbsoluteSize else Vector2.new(1400, 700))
	local bottom = if hud.Small then (if hud.Upright then 140 else 6) else 22 * hud.Scale
	local step = if hud.Small then 44 else 48 * hud.Scale
	prompt.AnchorPoint = Vector2.new(0.5, 1)
	prompt.Position = UDim2.new(0.5, 0, 1, -math.floor(bottom + (places[prompt] - 1) * step))
	return hud.Scale * (if hud.Small then 0.94 else 0.8)
end

function ShopLook.promptSlot(prompt: GuiObject): number
	local isNew = places[prompt] == nil
	local taken = {}
	for other, place in places do
		if other ~= prompt and other.Visible then
			taken[place] = true
		end
	end
	local place = 1
	while taken[place] do
		place += 1
	end
	places[prompt] = place
	if isNew then
		local gui = prompt:FindFirstAncestorOfClass("ScreenGui") :: ScreenGui
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			placePrompt(prompt)
		end)
	end
	return placePrompt(prompt)
end

-- The lists at the left and the right side. Held sideways or on a computer they are always there.
-- On a phone held upright they fold away to a small button, and an open one lies below your tasks
-- with room to read it. Only one is open at a time.
-- "changed" fits the rows to the list. Returns a function that says whether the list is open, and one
-- that opens or closes it.
local rightPanels: { [ScreenGui]: GuiObject } = {}
local rightListeners: { () -> () } = {}

function ShopLook.onRightMoved(listener: () -> ())
	table.insert(rightListeners, listener)
end

-- How far down the panel at the top right reaches, or 0 if there is none.
function ShopLook.rightEnd(): number
	for gui, panel in rightPanels do
		if gui.Enabled and panel.Visible then
			return panel.AbsolutePosition.Y - gui.AbsolutePosition.Y + panel.AbsoluteSize.Y
		end
	end
	return 0
end

function ShopLook.dock(gui: ScreenGui, list: GuiObject, side: "Left" | "Right", openFirst: boolean, changed: () -> ()): (() -> boolean, () -> ())
	local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local open = true
	if side == "Right" then
		rightPanels[gui] = list
		local function moved()
			for _, listener in rightListeners do
				listener()
			end
		end
		gui:GetPropertyChangedSignal("Enabled"):Connect(moved)
		list:GetPropertyChangedSignal("AbsoluteSize"):Connect(moved)
	end
	local function upright(): boolean
		return gui.AbsoluteSize.Y > gui.AbsoluteSize.X
	end
	local function place()
		local hud = ShopLook.hud(gui.AbsoluteSize)
		local x = if side == "Left" then UDim.new(0, 8) else UDim.new(1, -8)
		list.AnchorPoint = Vector2.new(if side == "Left" then 0 else 1, 0)
		if not upright() then
			list.Position = UDim2.new(x, UDim.new(0, if side == "Left" then linesEnd + 6 else 8))
			list.Size = UDim2.fromOffset(hud.Column, 0)
		elseif open then
			list.Position = UDim2.new(x, UDim.new(0, math.max(linesEnd, hud.Top) + 6))
			list.Size = UDim2.new(0.62, 0, 0, 0)
		else
			list.Position = UDim2.new(x, UDim.new(0, 8))
			list.Size = UDim2.new(0.29, 0, 0, 0)
		end
		changed()
	end
	local function set(isOpen: boolean)
		open = isOpen
		if open and upright() then
			playerGui:SetAttribute("OpenList", gui.Name)
		end
		place()
	end
	local wasUpright = false
	local function onSize()
		if gui.AbsoluteSize.X > 0 and upright() ~= wasUpright then
			wasUpright = upright()
			open = not wasUpright or openFirst
		end
		place()
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(onSize)
	ShopLook.onLinesMoved(place)
	playerGui:GetAttributeChangedSignal("OpenList"):Connect(function()
		if open and upright() and playerGui:GetAttribute("OpenList") ~= gui.Name then
			open = false
			place()
		end
	end)
	task.defer(onSize)
	return function()
		return open
	end, function()
		set(not open)
	end
end

-- Makes a button grow a little under the mouse and shrink when pressed.
function ShopLook.springy(button: GuiButton)
	local scale = make("UIScale", {}, button)
	local function to(size: number)
		return function()
			ShopLook.tween(scale, 0.12, { Scale = size })
		end
	end
	-- Found on a simulated phone: a button built while the screen is still changing size can be seen but not
	-- pressed, because Roblox keeps its old touch area. A nudge too small to see renews that area.
	task.delay(0.3, function()
		scale.Scale = 1.01
		task.wait(0.1)
		scale.Scale = 1
	end)
	button.MouseEnter:Connect(to(1.04))
	button.MouseLeave:Connect(to(1))
	button.MouseButton1Down:Connect(to(0.96))
	button.MouseButton1Up:Connect(to(1))
	return scale
end

-- With a controller, this key presses the button too. Its picture is in the button's corner.
function ShopLook.padKey(button: GuiButton, keyCode: Enum.KeyCode, pressed: () -> (), corner: UDim2?)
	local context = make("InputContext", { Name = "PadContext" }, nil)
	local action = make("InputAction", { Name = "Press", Type = Enum.InputActionType.Bool }, context)
	make("InputBinding", { KeyCode = keyCode }, action)
	action.Pressed:Connect(function()
		-- While something is selected, the D-pad only moves between the buttons
		if button.Visible and (keyCode == Enum.KeyCode.ButtonB or not GuiService.SelectedObject) then
			pressed()
		end
	end)
	context.Parent = button
	local picture = make("ImageLabel", {
		Name = "PadKey", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
		Position = corner or UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(28, 28), ZIndex = 5,
	}, button)
	local function show()
		picture.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		if picture.Visible then
			picture.Image = UserInputService:GetImageForKeyCode(keyCode)
		end
	end
	local connection = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(show)
	button.Destroying:Once(function()
		connection:Disconnect()
	end)
	show()
end

-- Fills a box with a slanted shape and a neon line around it. Returns a function that recolours it.
-- Roblox can't slant a box, so a see-through gradient cuts off both ends.
function ShopLook.slant(box: GuiObject, size: Vector2, lean: number): (fill: Color3, line: Color3) -> ()
	local fill = make("Frame", { Name = "Slant", Size = UDim2.fromScale(1, 1), ZIndex = 0 }, box)
	local angle = math.atan(lean / size.Y)
	-- Measured in Studio: a turned gradient is as long as the line through the middle of the box.
	-- Scale 2 doubles that, so the cuts always fit.
	local length = 2 * math.min(size.X / math.cos(angle), size.Y / math.sin(angle))
	local cut = 0.5 - (size.X - lean) / 2 * math.cos(angle) / length
	local key = NumberSequenceKeypoint.new
	make("UIGradient", {
		Rotation = math.deg(angle),
		Scale = 2,
		Transparency = NumberSequence.new({
			key(0, 1), key(cut, 1), key(cut + 0.004, 0), key(1 - cut - 0.004, 0), key(1 - cut, 1), key(1, 1),
		}),
	}, fill)

	local line = make("Path2D", { Thickness = 2, ZIndex = 1 }, box)
	local points = {}
	for _, corner in {
		Vector2.new(lean + 1, 1), Vector2.new(size.X - 1, 1), Vector2.new(size.X - lean - 1, size.Y - 1),
		Vector2.new(1, size.Y - 1), Vector2.new(lean + 1, 1),
	} do
		table.insert(points, Path2DControlPoint.new(UDim2.fromScale(corner.X / size.X, corner.Y / size.Y)))
	end
	line:SetControlPoints(points)

	return function(fillColor: Color3, lineColor: Color3)
		fill.BackgroundColor3 = fillColor
		line.Color3 = lineColor
	end
end

-- One shape of an icon. Position is its middle, and all numbers are shares of the icon's size.
local function shape(icon: Instance, x: number, y: number, w: number, h: number, color: Color3, corner: number?, turn: number?): Frame
	local part = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		BackgroundColor3 = color,
		Rotation = turn or 0,
	}, icon)
	make("UICorner", { CornerRadius = UDim.new(corner or 0.5, 0) }, part)
	return part
end

local DARK = rgb(20, 16, 42)

local ICONS: { [string]: (icon: Instance, main: Color3, second: Color3) -> () } = {
	Mask = function(icon, main)
		shape(icon, 0.5, 0.5, 0.7, 0.92, main)
		shape(icon, 0.36, 0.42, 0.15, 0.21, DARK)
		shape(icon, 0.64, 0.42, 0.15, 0.21, DARK)
		shape(icon, 0.5, 0.72, 0.32, 0.17, DARK)
		shape(icon, 0.5, 0.675, 0.36, 0.13, main) -- covers the top of the mouth, which leaves a smile
	end,
	Outfit = function(icon, main, second)
		shape(icon, 0.24, 0.42, 0.2, 0.46, main, 0.25, 28)
		shape(icon, 0.76, 0.42, 0.2, 0.46, main, 0.25, -28)
		shape(icon, 0.5, 0.54, 0.46, 0.72, main, 0.14)
		shape(icon, 0.5, 0.18, 0.22, 0.14, DARK)
		shape(icon, 0.5, 0.54, 0.46, 0.09, second, 0)
	end,
	Emote = function(icon, main)
		shape(icon, 0.5, 0.17, 0.24, 0.24, main)
		shape(icon, 0.5, 0.5, 0.2, 0.36, main, 0.4)
		shape(icon, 0.28, 0.32, 0.1, 0.36, main, 0.5, -40)
		shape(icon, 0.72, 0.32, 0.1, 0.36, main, 0.5, 40)
		shape(icon, 0.41, 0.79, 0.11, 0.34, main, 0.5, 14)
		shape(icon, 0.62, 0.77, 0.11, 0.34, main, 0.5, -28)
	end,
	Victory = function(icon, main)
		for _, x in { 0.26, 0.74 } do
			local handle = shape(icon, x, 0.32, 0.22, 0.26, main)
			handle.BackgroundTransparency = 1
			make("UIStroke", { Color = main, Thickness = 0.16, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize }, handle)
		end
		shape(icon, 0.5, 0.36, 0.44, 0.54, main, 0.35)
		shape(icon, 0.5, 0.16, 0.44, 0.14, main, 0.1)
		shape(icon, 0.5, 0.7, 0.1, 0.22, main, 0)
		shape(icon, 0.5, 0.86, 0.42, 0.13, main, 0.2)
	end,
	Caught = function(icon, main)
		shape(icon, 0.5, 0.5, 0.3, 0.3, main)
		for step = 0, 7 do
			local angle = step * math.pi / 4
			local far = if step % 2 == 0 then 0.4 else 0.33
			local size = if step % 2 == 0 then 0.13 else 0.09
			shape(icon, 0.5 + math.cos(angle) * far, 0.5 + math.sin(angle) * far, size, size, main)
		end
	end,
	Title = function(icon, main)
		shape(icon, 0.5, 0.5, 0.96, 0.44, main, 0.3)
		shape(icon, 0.5, 0.5, 0.84, 0.3, DARK, 0.3)
		shape(icon, 0.5, 0.5, 0.6, 0.1, main)
	end,
	Pass = function(icon, main)
		shape(icon, 0.5, 0.5, 0.94, 0.58, main, 0.2, -8)
		make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.74, 0.4),
			BackgroundTransparency = 1,
			FontFace = ShopLook.Title,
			Rotation = -8,
			Text = "VIP",
			TextColor3 = DARK,
			TextScaled = true,
		}, icon)
	end,
	CoinPack = function(icon, main)
		for _, spot in { Vector2.new(0.32, 0.62), Vector2.new(0.68, 0.62), Vector2.new(0.5, 0.38) } do
			shape(icon, spot.X, spot.Y, 0.52, 0.52, DARK)
			shape(icon, spot.X, spot.Y, 0.46, 0.46, main)
			shape(icon, spot.X, spot.Y, 0.32, 0.32, main:Lerp(DARK, 0.25))
		end
	end,
	Coin = function(icon, main)
		shape(icon, 0.5, 0.5, 1, 1, main)
		shape(icon, 0.5, 0.5, 0.66, 0.66, main:Lerp(DARK, 0.3))
	end,
}

-- A square icon, named after an item type (or "Coin").
function ShopLook.icon(parent: Instance, name: string, colors: { Color3 }, props: { [string]: any }): Frame
	local icon = make("Frame", { Name = "Icon", BackgroundTransparency = 1 }, nil)
	for prop, value in props do
		icon[prop] = value
	end
	make("UIAspectRatioConstraint", {}, icon)
	ICONS[name](icon, colors[1], colors[2] or colors[1])
	icon.Parent = parent
	return icon
end

return ShopLook
