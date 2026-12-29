--!strict
-- EchoScreen: what a caught player can do, on the right side of the screen. Stays hidden for
-- everyone else. It also shows a dimmed shop, which everybody sees.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameSettings = require(Shared:WaitForChild("GameSettings"))
local echoEvent = Shared:WaitForChild("EchoEvent") :: RemoteEvent
local JobSounds = require(script.Parent.JobScreen.JobSounds)
local ShopLook = require(script.Parent.ShopScreen.ShopLook)
local Toast = require(script.Parent.Toast)

local make, text, C = ShopLook.make, ShopLook.text, ShopLook.Colors
local FOOLED = {
	Mark = "Someone marked your decoy",
	Check = "Someone wasted a Check on you",
	Crowd = "Your decoy drew a crowd",
}

type Face = { player: Player, name: string }
type State = { faces: { Face }, state: string, endsAt: number, wearing: string, full: boolean, flickerAt: number, fooled: number }

local EchoScreen = {}

local SMALLEST = 4 -- in studs. Smaller parts keep their colour, so a phone doesn't fade hundreds of toys.

local dimmed: { [string]: boolean } = {}

-- Darkens the parts of one shop with a few flickers. People stay as bright as before.
local function dim(room: string)
	local mall = workspace:FindFirstChild("Mall")
	local folder = mall and mall.Rooms:FindFirstChild(room)
	if not folder or dimmed[room] then
		return
	end
	dimmed[room] = true
	local colors: { [BasePart]: Color3 } = {}
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 and math.max(part.Size.X, part.Size.Y, part.Size.Z) >= SMALLEST then
			colors[part] = part.Color
		end
	end
	local function paint(share: number, seconds: number)
		for part, color in colors do
			ShopLook.tween(part, seconds, { Color = color:Lerp(Color3.fromRGB(8, 8, 20), share) })
		end
		task.wait(seconds)
	end
	for _, share in { 0.8, 0.2, 0.9, 0.4 } do
		paint(share, 0.08)
	end
	paint(0.88, 0.1)
	task.wait(GameSettings.Echoes.FlickerTime - 0.7)
	paint(0, 0.25)
	for part, color in colors do
		part.Color = color
	end
	dimmed[room] = nil
end

local function button(parent: Instance, props: { [string]: any }): TextButton
	local result = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = C.Box,
		FontFace = ShopLook.Bold,
		TextColor3 = C.Text,
		TextScaled = true,
	}, nil)
	for name, value in props do
		result[name] = value
	end
	make("UITextSizeConstraint", { MaxTextSize = 16 }, result)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5),
		PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3),
	}, result)
	ShopLook.round(result, 6)
	ShopLook.outline(result, C.Violet, 1.5, 0.3)
	result.Parent = parent
	return result
end

function EchoScreen.Start()
	local gui = make("ScreenGui", { Name = "EchoScreen", Enabled = false, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	-- The same place as the Copycat's list. Nobody ever sees both.
	local panel = make("Frame", {
		Name = "Panel",
		Active = true,
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = C.Panel,
		BackgroundTransparency = 0.15,
		Position = UDim2.new(1, -8, 0.02, 0),
		Size = UDim2.fromScale(0.3, 0.6),
	}, gui)
	ShopLook.round(panel, 10)
	ShopLook.outline(panel, C.Violet, 2)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7),
		PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 7),
	}, panel)
	local status = text(panel, {
		Name = "Status",
		Size = UDim2.fromScale(1, 0.13),
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	make("UITextSizeConstraint", { MaxTextSize = 17 }, status)
	local faces = make("Frame", { Name = "Faces", BackgroundTransparency = 1, Position = UDim2.fromScale(0, 0.15), Size = UDim2.fromScale(1, 0.58) }, panel)
	local grid = make("UIGridLayout", {
		CellPadding = UDim2.fromScale(0.02, 0.03),
		CellSize = UDim2.fromScale(0.49, 0.176),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, faces)
	-- One column on a phone held upright, because two would make the names tiny
	local faceCount = 0
	local function fitGrid()
		local upright = gui.AbsoluteSize.Y > gui.AbsoluteSize.X
		-- The names share the whole height, so they are easy to hit with a thumb.
		local height = math.min(0.18, 1 / math.max(1, faceCount) - 0.012)
		grid.CellSize = if upright then UDim2.fromScale(1, height) else UDim2.fromScale(0.49, 0.176)
		grid.CellPadding = if upright then UDim2.fromScale(0, 0.012) else UDim2.fromScale(0.02, 0.03)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitGrid)
	local flicker = button(panel, { Name = "Flicker", Position = UDim2.fromScale(0, 0.75), Size = UDim2.fromScale(1, 0.13) })
	local score = text(panel, {
		Name = "Fooled",
		Position = UDim2.fromScale(0, 0.9),
		Size = UDim2.fromScale(1, 0.1),
		TextColor3 = C.Gold,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	make("UITextSizeConstraint", { MaxTextSize = 15 }, score)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	fitGrid()

	flicker.Activated:Connect(function()
		JobSounds.click()
		echoEvent:FireServer("Flicker")
	end)

	-- On a phone held upright a tap on the top line folds the panel away.
	local fold = make("TextButton", { Name = "Fold", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.14), Text = "", ZIndex = 5 }, panel)
	local isOpen: () -> boolean
	local toggle: () -> ()
	local function showOpen()
		if not isOpen then
			return
		end
		local upright = gui.AbsoluteSize.Y > gui.AbsoluteSize.X
		local all = isOpen() or not upright
		faces.Visible, flicker.Visible, score.Visible = all, all, all
		if not all then
			panel.Size = UDim2.new(0.29, 0, 0, 40)
		end
		status.Size = UDim2.fromScale(1, if all then 0.13 else 1)
		fold.Size = status.Size
	end
	isOpen, toggle = ShopLook.dock(gui, panel, "Right", 0.6, true, showOpen)
	fold.Activated:Connect(function()
		if gui.AbsoluteSize.Y > gui.AbsoluteSize.X then
			toggle()
		end
	end)

	local current: State? = nil
	local buttons: { [Player]: TextButton } = {}
	local function setState(new: State?)
		current = new
		gui.Enabled = new ~= nil
		local seen: { [Player]: boolean } = {}
		if new then
			faceCount = #new.faces
			fitGrid()
			for order, face in new.faces do
				seen[face.player] = true
				if not buttons[face.player] then
					local one = button(faces, { Name = `Face {face.name}`, Text = face.name })
					one.Activated:Connect(function()
						JobSounds.click()
						echoEvent:FireServer("Decoy", face.player)
					end)
					buttons[face.player] = one
				end
				local one = buttons[face.player]
				one.LayoutOrder = order
				local usable = new.state == "Ready" and not new.full
				one.BackgroundColor3 = if new.wearing == face.name then C.Violet elseif usable then C.BoxLight else C.Box
				one.TextTransparency = if usable or new.wearing == face.name then 0 else 0.5
			end
			score.Text = `Fooled: {new.fooled}`
		end
		for player, one in buttons do
			if not seen[player] then
				one:Destroy()
				buttons[player] = nil
			end
		end
	end

	echoEvent.OnClientEvent:Connect(function(what: string, value: any)
		if what == "State" then
			setState(value)
		elseif what == "Dim" then
			dim(value)
		elseif what == "Fooled" then
			Toast.show(FOOLED[value])
			JobSounds.note(12, 0.4)
		elseif what == "Refused" then
			Toast.show(value)
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not current then
			return
		end
		local now = workspace:GetServerTimeNow()
		local left = math.max(0, math.ceil(current.endsAt - now))
		if current.state == "Ready" then
			status.Text = if current.full then "Another Echo is a decoy" else "Look like someone for a moment"
		elseif current.state == "Decoy" then
			status.Text = `You look like {current.wearing} ({left} s)`
		elseif current.state == "Cooldown" then
			status.Text = `Next decoy in {left} s`
		else
			status.Text = "Changing..."
		end
		local wait = math.ceil(current.flickerAt - now)
		flicker.Text = if wait > 0 then `Dim a shop again in {wait} s` else "Dim this shop"
		flicker.TextTransparency = if wait > 0 then 0.5 else 0
	end)
end

return EchoScreen
