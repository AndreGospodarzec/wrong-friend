--!strict
-- NotesScreen: the Take button at the fountain, and your own notes below the clock.
-- It only asks the server. The server decides whether you get the item.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local JobSounds = require(script.Parent.JobScreen.JobSounds)
local ShopLook = require(script.Parent.ShopScreen.ShopLook)
local Toast = require(script.Parent.Toast)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameSettings = require(Shared:WaitForChild("GameSettings"))
local roundState = Shared:WaitForChild("RoundState")
local takeItem = Shared:WaitForChild("TakeItem") :: RemoteEvent
local noteAdded = Shared:WaitForChild("NoteAdded") :: RemoteEvent

local NotesScreen = {}

function NotesScreen.Start()
	local C = ShopLook.Colors
	local gui = Instance.new("ScreenGui")
	gui.Name = "NotesScreen"
	gui.ResetOnSpawn = false
	local own = ShopLook.text(gui, { Name = "OwnNotes", FontFace = ShopLook.Medium, Text = "", TextColor3 = C.Gold })
	ShopLook.make("UITextSizeConstraint", { MaxTextSize = 17 }, own)
	ShopLook.hudLine(own, 3)
	local button = ShopLook.make("TextButton", {
		Name = "Take",
		AnchorPoint = Vector2.new(0.5, 0),
		AutoButtonColor = false,
		BackgroundColor3 = C.BoxLight,
		FontFace = ShopLook.Title,
		Position = UDim2.fromScale(0.5, 0.68),
		Size = UDim2.fromScale(0.4, 0.11),
		Text = "",
		TextColor3 = C.Text,
		TextScaled = true,
		Visible = false,
	}, gui) :: TextButton
	ShopLook.make("UITextSizeConstraint", { MaxTextSize = 24 }, button)
	ShopLook.make("UISizeConstraint", { MaxSize = Vector2.new(330, 64) }, button)
	ShopLook.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, button)
	ShopLook.round(button, 12)
	ShopLook.outline(button, C.Cyan, 2.5)
	ShopLook.springy(button)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local values: { string } = {}
	local have: { [string]: boolean } = {}
	local near: BasePart? = nil

	local function refresh()
		local missing = {}
		for _, kind in { "Souvenir", "Drink" } do
			if not have[kind] then
				table.insert(missing, `a {kind:lower()}`)
			end
		end
		if roundState:GetAttribute("Phase") == "Fountain" and #missing > 0 then
			own.Text = `Take {table.concat(missing, " and ")} from the stands`
		else
			own.Text = if #values > 0 then `Your notes: {table.concat(values, ", ")}` else ""
		end
	end

	noteAdded.OnClientEvent:Connect(function(otherName: string?, kind: string, value: string)
		if otherName then
			Toast.show(`You saw {otherName} {if kind == "Job" then "finish" else "take"}: {value}`)
			return
		end
		have[kind] = true
		table.insert(values, value)
		if kind ~= "Job" then -- the job's own window says it
			Toast.show(`Noted: {value}`)
		end
		refresh()
	end)
	roundState:GetAttributeChangedSignal("Phase"):Connect(function()
		local phase = roundState:GetAttribute("Phase")
		if phase == "Roles" or phase == "Lobby" or phase == "Waiting" then
			table.clear(values)
			table.clear(have)
		end
		refresh()
	end)

	local function take()
		if near then
			JobSounds.click()
			takeItem:FireServer(near)
		end
	end
	button.Activated:Connect(take)

	local context = Instance.new("InputContext")
	context.Name = "TakeContext"
	local action = Instance.new("InputAction")
	action.Name = "TakeAction"
	action.Type = Enum.InputActionType.Bool
	for _, key in { Enum.KeyCode.E, Enum.KeyCode.ButtonX } do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	action.Parent = context
	context.Parent = gui
	action.Pressed:Connect(take)

	RunService.Heartbeat:Connect(function()
		local body = Players.LocalPlayer.Character
		local mall = workspace:FindFirstChild("Mall")
		local stands = mall and mall:FindFirstChild("Stands")
		near = nil
		if body and stands and roundState:GetAttribute("Phase") == "Fountain" then
			local best = GameSettings.Fountain.TakeDistance
			for _, stand in stands:GetChildren() do
				local distance = ((body:GetPivot().Position - (stand :: BasePart).Position) * Vector3.new(1, 0, 1)).Magnitude
				if distance <= best and not have[stand:GetAttribute("Kind") :: string] then
					near, best = stand :: BasePart, distance
				end
			end
		end
		button.Visible = near ~= nil
		if near then
			local key = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then "E  |  " else ""
			button.Text = `{key}Take: {near:GetAttribute("Item")}`
		end
	end)
end

return NotesScreen
