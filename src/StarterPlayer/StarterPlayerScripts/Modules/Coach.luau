--!strict
-- Coach: one short tip below your notes during someone's first two rounds, and the question
-- "Who was the Copycat?" for people who have escaped and wait for the others.
-- The tips only repeat the rules. They never use anything the player couldn't know.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local progressEvent = Shared:WaitForChild("ProgressEvent") :: RemoteEvent
local roleGiven = Shared:WaitForChild("RoleGiven") :: RemoteEvent
local roundState = Shared:WaitForChild("RoundState")
local JobSounds = require(script.Parent.JobScreen.JobSounds)
local ShopLook = require(script.Parent.ShopScreen.ShopLook)

local make, text, C = ShopLook.make, ShopLook.text, ShopLook.Colors
local ROUNDS_WITH_TIPS = 2
local TIP_TIME = 14

local TIPS: { [string]: { [string]: { string } } } = {
	Fountain = {
		Friend = { "Walk up to a stand to take", "Remember who takes what" },
		Copycat = { "Act like a friend" },
	},
	Main = {
		Friend = {
			"Follow the signs to your jobs",
			"Tap a friend to mark them",
			"Two places at once? One is fake",
			"Jobs give you a Memory Check",
		},
		Copycat = {
			"Stay near a friend to study",
			"Tap a studied name to copy",
			"Catch a friend who is alone",
		},
		Echo = { "Tap a name to be a decoy" },
	},
	LightsOut = {
		Friend = { "Stand at a blue exit" },
		Copycat = { "Wait near an exit" },
		Echo = { "Send a decoy to an exit" },
	},
}

local Coach = {}

function Coach.Start()
	local gui = make("ScreenGui", { Name = "Coach", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	local area = make("Frame", { Name = "Area", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	local tip = text(area, { Name = "Tip", Text = "", TextColor3 = C.Green })
	ShopLook.hudLine(tip, 4, C.Green)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local role: string? = nil
	local rounds = 0
	local everyone: { string } = {} -- who started this round
	local run = 0
	local asked: Frame? = nil

	local function showTips()
		run += 1
		local mine = run
		tip.Text = ""
		local phaseTips = TIPS[roundState:GetAttribute("Phase")]
		local tips = if phaseTips and role and rounds < ROUNDS_WITH_TIPS then phaseTips[role] else nil
		if not tips then
			return
		end
		task.spawn(function()
			task.wait(4) -- the big message comes first
			while run == mine do
				for _, words in tips do
					if run ~= mine then
						return
					end
					tip.Text = `Tip: {words}`
					task.wait(TIP_TIME)
				end
			end
		end)
	end

	local function stopAsking()
		if asked then
			asked:Destroy()
			asked = nil
		end
	end

	-- Everyone in the round has a line in the list of sightings, so its names are no secret.
	local function ask()
		stopAsking()
		local names = {}
		for _, person in everyone do
			if person ~= Players.LocalPlayer.DisplayName then
				table.insert(names, person)
			end
		end
		if #names == 0 then
			return
		end
		local rows = math.ceil(#names / 2)
		local box = make("Frame", {
			Name = "Guess", Active = true, AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.08,
			Position = UDim2.new(0.5, 0, 0.86, 0), Size = UDim2.fromOffset(280, 40 + rows * 40),
		}, area)
		asked = box
		ShopLook.round(box, 12)
		ShopLook.outline(box, C.Gold, 2)
		text(box, { Name = "Title", FontFace = ShopLook.Title, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 24), Text = "Who is the Copycat?", TextColor3 = C.Gold, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center })
		for index, name in names do
			local button = make("TextButton", {
				AutoButtonColor = false, BackgroundColor3 = C.BoxLight, FontFace = ShopLook.Bold,
				Position = UDim2.fromOffset(8 + (index - 1) % 2 * 134, 34 + (index - 1) // 2 * 40), Size = UDim2.fromOffset(130, 36),
				Text = name, TextColor3 = C.Text, TextSize = 14, TextTruncate = Enum.TextTruncate.AtEnd,
			}, box)
			ShopLook.round(button, 8)
			if index == 1 and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject = button
			end
			button.Activated:Connect(function()
				progressEvent:FireServer("Guess", name)
			end)
		end
	end

	roleGiven.OnClientEvent:Connect(function(newRole: string)
		role = newRole
		showTips()
		if newRole == "Escaped" and roundState:GetAttribute("Phase") == "LightsOut" then
			task.delay(3, function()
				if role == "Escaped" and roundState:GetAttribute("Phase") == "LightsOut" then
					ask()
				end
			end)
		end
	end)
	roundState:GetAttributeChangedSignal("Phase"):Connect(function()
		local phase = roundState:GetAttribute("Phase")
		if phase == "Lobby" or phase == "Waiting" then
			role = nil
		end
		if phase ~= "LightsOut" then
			stopAsking()
		end
		showTips()
	end)
	progressEvent.OnClientEvent:Connect(function(what: string, data: any)
		if what == "State" then
			rounds = data.Stats.Rounds or 0
		elseif what == "Names" then
			everyone = data
		elseif what == "Guessed" and asked then
			stopAsking()
			JobSounds.click()
			tip.Text = `Your guess: {data}. Wait for the Reveal!`
			run += 1
		end
	end)
end

return Coach
