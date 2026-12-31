--!strict
-- CopycatScreen: the list of faces for the Copycat. Everyone has this script,
-- but it stays empty unless the server sends a status, which only the Copycat gets.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local disguiseEvent = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DisguiseEvent") :: RemoteEvent

local JobSounds = require(script.Parent.JobScreen.JobSounds)
local ShopLook = require(script.Parent.ShopScreen.ShopLook)

local DARK = ShopLook.Colors.Box
local READY = Color3.fromRGB(150, 40, 60)
local RED = Color3.fromRGB(255, 90, 90) -- red is only for the Copycat

type Face = { player: Player, name: string, studied: number, notes: string }
type Status = { faces: { Face }, state: string, endsAt: number, wearing: string? }

local CopycatScreen = {}

local function style(text: TextLabel | TextButton, parent: Instance, order: number)
	text.LayoutOrder = order
	text.BackgroundColor3 = DARK
	text.BackgroundTransparency = 0.25
	text.BorderSizePixel = 0
	text.FontFace = ShopLook.Bold
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextScaled = true
	text.TextWrapped = true
	text.Text = ""
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 13
	limit.Parent = text
	ShopLook.round(text, 7)
	ShopLook.make("UIPadding", {
		PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
		PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 3),
	}, text)
	text.Parent = parent
end

function CopycatScreen.Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CopycatScreen"
	gui.ResetOnSpawn = false
	gui.Enabled = false

	local list = Instance.new("Frame")
	list.Name = "List"
	list.AutomaticSize = Enum.AutomaticSize.Y
	list.BackgroundTransparency = 1
	list.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 3)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local faceArea = Instance.new("Frame")
	faceArea.Name = "Faces"
	faceArea.LayoutOrder = 2
	faceArea.BackgroundTransparency = 1
	faceArea.Parent = list
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = faceArea

	local title = Instance.new("TextButton")
	title.Name = "Title"
	style(title, list, 0)
	title.AutoButtonColor = false
	title.BackgroundColor3 = ShopLook.Colors.Panel
	ShopLook.outline(title, RED, 1, 0.3)
	local drop = Instance.new("TextButton")
	drop.Name = "Drop"
	style(drop, list, 1) -- right below the title, so it stays in place whatever the number of friends
	drop.Text = "Drop disguise"
	ShopLook.outline(drop, ShopLook.Colors.Violet, 1, 0.3)
	drop.Activated:Connect(function()
		JobSounds.click()
		disguiseEvent:FireServer(nil)
	end)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local status: Status? = nil
	local isOpen: () -> boolean
	local toggle: () -> ()
	local function showOpen()
		if isOpen then
			local upright = gui.AbsoluteSize.Y > gui.AbsoluteSize.X
			faceArea.Visible = isOpen() or not upright
			drop.Visible = faceArea.Visible and status ~= nil and status.state == "Disguised"
			local hud = ShopLook.hud(gui.AbsoluteSize)
			local line = if hud.Small then 28 else math.floor(26 * hud.Scale)
			title.Size, drop.Size = UDim2.new(1, 0, 0, line), UDim2.new(1, 0, 0, line)
			for _, text in list:GetDescendants() do
				if text:IsA("UITextSizeConstraint") then
					text.MaxTextSize = hud.Text
				end
			end
			-- One column. Only a phone held sideways needs two for more than five friends.
			local count = if status then #status.faces else 0
			local columns = if hud.Small and not hud.Upright and count > 5 then 2 else 1
			grid.CellPadding = UDim2.fromOffset(3, 3)
			grid.CellSize = UDim2.new(1 / columns, if columns == 2 then -2 else 0, 0, line)
			faceArea.Size = UDim2.new(1, 0, 0, math.ceil(count / columns) * (line + 3))
		end
	end
	isOpen, toggle = ShopLook.dock(gui, list, "Right", false, showOpen)
	title.Activated:Connect(function()
		if gui.AbsoluteSize.Y > gui.AbsoluteSize.X then
			toggle()
		end
	end)
	local buttons: { [Player]: TextButton } = {}

	disguiseEvent.OnClientEvent:Connect(function(newStatus: Status?)
		status = newStatus
		gui.Enabled = newStatus ~= nil
		local seen: { [Player]: boolean } = {}
		if newStatus then
			for order, face in newStatus.faces do
				seen[face.player] = true
				local button = buttons[face.player]
				if not button then
					button = Instance.new("TextButton")
					style(button, faceArea, order)
					button.Name = `Face {face.name}`
					button.AutoButtonColor = false
					-- A bar that fills while you study
					ShopLook.make("Frame", { Name = "Studied", AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = RED, Position = UDim2.new(0, 0, 1, 2), Size = UDim2.new(0, 0, 0, 2) }, button)
					button.Activated:Connect(function()
						JobSounds.click()
						disguiseEvent:FireServer(face.player)
						if isOpen() and gui.AbsoluteSize.Y > gui.AbsoluteSize.X then
							toggle() -- gives the view back
						end
					end)
					buttons[face.player] = button
				end
				local unlocked = face.studied >= 1
				local bar = button:FindFirstChild("Studied") :: Frame
				ShopLook.tween(bar, 0.2, { Size = UDim2.new(math.clamp(face.studied, 0, 1), 0, 0, 2) })
				local seenNotes = if face.notes ~= "" then ` ({face.notes})` else ""
				button.Text = if unlocked
					then `Copy {face.name}{seenNotes}`
					else `{face.name}: {math.floor(face.studied * 100)}%{seenNotes}`
				button.BackgroundColor3 = if unlocked and newStatus.state == "Ready" then READY else DARK
			end
			showOpen()
		end
		for player, button in buttons do
			if not seen[player] then
				button:Destroy()
				buttons[player] = nil
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not status then
			return
		end
		local left = math.max(0, math.ceil(status.endsAt - workspace:GetServerTimeNow()))
		if not faceArea.Visible then
			-- Folded away to a small button, on a phone held upright
			if status.state == "Ready" then
				local ready = 0
				for _, face in status.faces do
					ready += if face.studied >= 1 then 1 else 0
				end
				title.Text = `Copy: {ready} ready`
			elseif status.state == "Disguised" then
				title.Text = `Disguise: {left} s`
			elseif status.state == "Cooldown" then
				title.Text = `Wait {left} s`
			else
				title.Text = if status.state == "Cracked" then "Run!" else "Changing"
			end
		elseif status.state == "Ready" then
			title.Text = "Stay near friends to study them"
		elseif status.state == "Disguised" then
			title.Text = `You are {status.wearing}: {left} s`
		elseif status.state == "Cooldown" then
			title.Text = `Copy again in {left} s`
		elseif status.state == "Changing" then
			title.Text = `Changing into {status.wearing}`
		elseif status.state == "Cracked" then
			title.Text = "Your mask cracked. Run!"
		else
			title.Text = "Your disguise is ending"
		end
	end)
end

return CopycatScreen
