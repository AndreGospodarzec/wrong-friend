--!strict
-- Tune the guitar: three strings. Drag the needle into the green zone, or use - and +.
-- The note goes up and down with the needle, so it can be done by ear as well.

local UserInputService = game:GetService("UserInputService")

local JobSounds = require(script.Parent.JobSounds)
local ShopLook = require(script.Parent.Parent.ShopScreen.ShopLook)

local C = ShopLook.Colors
local STRINGS = { "E", "A", "D" }
local TRACK = 148 -- pixels
local ROW = 74

local Guitar = {}

function Guitar.start(play: any)
	local max = play.Show.Max
	local solved = 0

	local function addString(index: number, name: string)
		local target = play.Answers[index]
		local value = play.Show.Starts[index]
		local locked = false
		local y = (index - 1) * ROW
		local row = ShopLook.make("Frame", {
			Name = `String{index}`,
			BackgroundColor3 = C.Box,
			Position = UDim2.fromOffset(2, y + 3),
			Size = UDim2.fromOffset(272, ROW - 8),
		}, play.Box)
		ShopLook.round(row, 10)
		local line = ShopLook.outline(row, C.Violet, 1.5, 0.3)
		local letter = ShopLook.text(row, {
			FontFace = ShopLook.Title,
			Position = UDim2.fromOffset(8, 0),
			Size = UDim2.new(0, 24, 1, 0),
			Text = name,
			TextSize = 24,
		})
		-- The part you drag is bigger than the line you see.
		local track = ShopLook.make("TextButton", {
			Name = "Track",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(76, 0),
			Selectable = false,
			Size = UDim2.new(0, TRACK, 1, 0),
			Text = "",
		}, row)
		local wire = ShopLook.make("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = C.SoftText,
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.new(1, 0, 0, 3),
		}, track)
		local zone = ShopLook.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = C.Green,
			BackgroundTransparency = 0.45,
			Position = UDim2.fromScale(target / max, 0.5),
			Size = UDim2.new((play.Tolerance * 2 + 1.6) / max, 0, 0, 40),
		}, track)
		ShopLook.round(zone, 5)
		local needle = ShopLook.make("Frame", {
			Name = "Needle",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = C.Pink,
			Size = UDim2.fromOffset(8, 48),
			ZIndex = 2,
		}, track)
		ShopLook.round(needle, 4)
		local glow = ShopLook.glow(needle, C.Pink, 10)

		local function place()
			needle.Position = UDim2.fromScale(value / max, 0.5)
		end
		place()

		local function pluck(volume: number?)
			JobSounds.note((value - target) * 0.7 + index * 3, volume)
			task.spawn(function()
				for _, tall in { 9, 4, 7, 3 } do
					wire.Size = UDim2.new(1, 0, 0, tall)
					task.wait(0.03)
				end
			end)
		end
		local function set(new: number)
			new = math.clamp(math.round(new), 0, max)
			if new ~= value then
				value = new
				place()
				pluck(0.25)
			end
		end
		local function check()
			if locked or not play.IsOpen() then
				return
			end
			if math.abs(value - target) > play.Tolerance then
				play.Say(if value < target then `{name} is too low` else `{name} is too high`, C.Gold)
				return
			end
			play.Try(index, value)
			locked = true
			solved += 1
			play.SetProgress(solved)
			play.Say(`{name} sounds right`, C.Green)
			pluck()
			needle.BackgroundColor3, glow.Color = C.Green, C.Green
			letter.TextColor3 = C.Green
			line.Color, line.Transparency = C.Green, 0
		end

		for _, side in { { "-", 38, -1 }, { "+", 230, 1 } } do
			local button = ShopLook.make("TextButton", {
				Name = if side[3] == 1 then "Up" else "Down",
				AnchorPoint = Vector2.new(0, 0.5),
				AutoButtonColor = false,
				BackgroundColor3 = C.BoxLight,
				FontFace = ShopLook.Bold,
				Position = UDim2.new(0, side[2] :: number, 0.5, 0),
				Size = UDim2.fromOffset(34, 48),
				Text = side[1],
				TextColor3 = C.Text,
				TextSize = 24,
			}, row)
			ShopLook.round(button, 8)
			ShopLook.springy(button)
			button.Activated:Connect(function()
				if not locked and play.IsOpen() then
					set(value + (side[3] :: number))
					if math.abs(value - target) <= play.Tolerance then
						check()
					end
				end
			end)
		end

		-- Dragging counts from where you touched, so the needle never jumps.
		local drag: { Input: InputObject, X: number, Value: number }? = nil
		track.InputBegan:Connect(function(input)
			local pointer = input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
			if pointer and input.UserInputState == Enum.UserInputState.Begin and not locked then
				drag = { Input = input, X = input.Position.X, Value = value }
			end
		end)
		table.insert(play.Connections, UserInputService.InputChanged:Connect(function(input)
			local current = drag
			if current and (input == current.Input or (current.Input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)) then
				set(current.Value + (input.Position.X - current.X) / track.AbsoluteSize.X * max)
			end
		end))
		table.insert(play.Connections, UserInputService.InputEnded:Connect(function(input)
			if drag and input == drag.Input then
				drag = nil
				check()
			end
		end))
	end

	for index, name in STRINGS do
		addString(index, name)
	end
	play.Say("Low notes are left, high notes right")
end

return Guitar
