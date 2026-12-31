--!strict
-- EmoteBar: a button with the emotes you own, between rounds. Everyone sees them, because the
-- server plays them. The key (G, or up on the D-pad) plays the one you equipped in the shop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog"))
local emoteEvent = Shared:WaitForChild("EmoteEvent") :: RemoteEvent
local roundState = Shared:WaitForChild("RoundState")
local ShopScreen = require(script.Parent.ShopScreen)
local ShopLook = require(script.Parent.ShopScreen.ShopLook)
local Toast = require(script.Parent.Toast)

local make, text, C = ShopLook.make, ShopLook.text, ShopLook.Colors

local EmoteBar = {}

local function mayEmote(): boolean
	local phase = roundState:GetAttribute("Phase")
	return phase == "Waiting" or phase == "Lobby" or phase == "Reveal"
end

local function owned(): { Catalog.Item }
	local result = {}
	local state = ShopScreen.state()
	for _, item in Catalog.inCategory("Emotes") do
		local status = Catalog.statusOf(item, state)
		if status == "Owned" or status == "Equipped" then
			table.insert(result, item)
		end
	end
	return result
end

function EmoteBar.Start()
	local gui = make("ScreenGui", { Name = "EmoteBar", DisplayOrder = 2, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	local area = make("Frame", { Name = "Area", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	local open = false
	local main: TextButton

	local function refresh()
		area:ClearAllChildren()
		local small = math.min(area.AbsoluteSize.X, area.AbsoluteSize.Y) < 560
		local size = if small then Vector2.new(96, 40) else Vector2.new(140, 56)
		local x = if small then 126 else 182 -- to the right of the shop's button
		-- On a small screen the Reveal's window lies over it
		local covered = small and roundState:GetAttribute("Phase") == "Reveal"
		main = make("TextButton", {
			Name = "EmoteButton", AnchorPoint = Vector2.new(0, 0.5), AutoButtonColor = false, BackgroundTransparency = 1,
			Position = UDim2.new(0, x, if small then 0.36 else 0.5, 0), Size = UDim2.fromOffset(size.X, size.Y), Text = "",
			Visible = mayEmote() and ShopScreen.mayOpen() and not ShopScreen.isOpen() and not covered,
		}, area)
		ShopLook.slant(main, size, 14)(C.Panel, C.Gold)
		text(main, { FontFace = ShopLook.Title, Size = UDim2.fromScale(1, 1), Text = "Emotes", TextSize = size.Y * 0.36, TextXAlignment = Enum.TextXAlignment.Center })
		ShopLook.springy(main)
		main.Activated:Connect(function()
			open = not open
			refresh()
		end)
		if not open or not main.Visible then
			return
		end
		local list = make("Frame", {
			Name = "List", AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			Position = UDim2.new(0, x, if small then 0.36 else 0.5, size.Y / 2 + 6), Size = UDim2.fromOffset(if small then 230 else 320, 0),
		}, area)
		make("UIGridLayout", { CellPadding = UDim2.fromOffset(6, 6), CellSize = UDim2.new(0.5, -3, 0, if small then 34 else 42), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		for index, item in owned() do
			local button = make("TextButton", {
				Name = item.Id, AutoButtonColor = false, BackgroundColor3 = C.Panel, FontFace = ShopLook.Bold, LayoutOrder = index,
				Text = item.Name, TextColor3 = C.Text, TextSize = if small then 13 else 17,
			}, list)
			ShopLook.round(button, 8)
			ShopLook.outline(button, Catalog.Rarities[item.Rarity].Color, 1.5, 0.2)
			ShopLook.springy(button)
			button.Activated:Connect(function()
				emoteEvent:FireServer(item.Id)
			end)
		end
	end

	local context = make("InputContext", { Name = "EmoteContext" }, nil)
	local action = make("InputAction", { Name = "Emote", Type = Enum.InputActionType.Bool }, context)
	for _, keyCode in { Enum.KeyCode.G, Enum.KeyCode.DPadUp } do
		make("InputBinding", { KeyCode = keyCode }, action)
	end
	action.Pressed:Connect(function()
		if mayEmote() and not ShopScreen.isOpen() then
			local favourite = ShopScreen.state().Equipped.Emote
			local first = owned()[1]
			if favourite or first then
				emoteEvent:FireServer(favourite or first.Id)
			else
				Toast.show("Get an emote in the shop")
			end
		end
	end)
	context.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	refresh()
	area:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
	ShopScreen.onToggle(refresh)
	roundState:GetAttributeChangedSignal("Phase"):Connect(function()
		open = false
		task.defer(refresh)
	end)
end

return EmoteBar
