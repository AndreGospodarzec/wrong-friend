--!strict
-- RevealScreen: who won, and a fast replay of the Copycat's way through the mall, seen from above.
-- The server sends the story only when the round is over.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local roundState = Shared:WaitForChild("RoundState")
local revealEvent = Shared:WaitForChild("RevealEvent") :: RemoteEvent
local JobScreen = require(script.Parent.JobScreen)
local JobSounds = require(script.Parent.JobScreen.JobSounds)
local Moments = require(script.Parent.Moments)
local ShopLook = require(script.Parent.ShopScreen.ShopLook)

local make, text, C = ShopLook.make, ShopLook.text, ShopLook.Colors
local RED = Color3.fromRGB(255, 90, 90) -- red is only for the Copycat
local RESULTS = {
	Caught = { "Friends win!", "You touched the red shadow" },
	Escaped = { "Friends win!", "Enough friends escaped" },
	TooFewLeft = { "The Copycat wins!", "Too few friends are left" },
	TimeUp = { "The Copycat wins!", "Time ran out" },
	CopycatLeft = { "Nobody wins", "The Copycat left the game" },
}
local MAP = 188 -- pixels
local MALL = 228 -- studs
local INTRO = 2.8 -- seconds in which the Copycat is shown
local REPLAY_TIME = 9 -- seconds, however long the round was
local SHADOW = "*"

type Story = {
	step: number,
	x: { number },
	z: { number },
	face: { string },
	events: { { at: number, kind: string, name: string } },
	caught: { string },
	escaped: { string },
	copycat: string,
	reason: string,
}

local RevealScreen = {}

local function onMap(x: number, z: number): UDim2
	return UDim2.fromScale(math.clamp(x / MALL + 0.5, 0, 1), math.clamp(z / MALL + 0.5, 0, 1))
end

local function drawMap(parent: Instance): Frame
	local map = make("Frame", { Name = "Map", BackgroundColor3 = C.Box, Position = UDim2.fromOffset(56, 62), Size = UDim2.fromOffset(MAP, MAP) }, parent)
	ShopLook.outline(map, C.Violet, 1.5)
	local mall = workspace:FindFirstChild("Mall")
	for _, room in if mall then mall.Rooms:GetChildren() else {} do
		local floor = room:FindFirstChild("FloorColor") :: BasePart?
		if not floor then
			continue
		end
		local box = make("Frame", {
			Name = room.Name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = ((floor:GetAttribute("MapColor") or floor.Color) :: Color3):Lerp(C.Panel, 0.6),
			Position = onMap(floor.Position.X, floor.Position.Z),
			Size = UDim2.fromScale(floor.Size.X / MALL, floor.Size.Z / MALL),
		}, map)
		ShopLook.outline(box, C.Panel, 1)
		text(box, {
			FontFace = ShopLook.Medium,
			Size = UDim2.fromScale(1, 1),
			Text = room.Name,
			TextColor3 = C.SoftText,
			TextSize = 10,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
	return map
end

local function dot(map: Frame, x: number, z: number, size: number, color: Color3, layer: number): Frame
	local result = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = color,
		Position = onMap(x, z),
		Size = UDim2.fromOffset(size, size),
		ZIndex = layer,
	}, map)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, result)
	return result
end

local function colorOf(story: Story, face: string): Color3
	return if face == SHADOW then RED elseif face == story.copycat then C.Text else C.Pink
end

-- The Copycat's real look, copied from its body. By now its last disguise is off.
local function portrait(parent: Instance, name: string): boolean
	local found: Model? = nil
	for _, body in workspace.Bodies:GetChildren() do
		local humanoid = body:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.DisplayName == name then
			if found then
				return false -- two with this name: better none than the wrong one
			end
			found = body :: Model
		end
	end
	local head = found and found:FindFirstChild("Head") :: BasePart?
	if not found or not head then
		return false
	end
	local wasArchivable = found.Archivable
	found.Archivable = true
	local copy = found:Clone()
	found.Archivable = wasArchivable
	local view = make("ViewportFrame", {
		Name = "Portrait", AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Position = UDim2.fromOffset(150, 74), Size = UDim2.fromOffset(200, 190),
		Ambient = Color3.fromRGB(175, 160, 205), LightColor = Color3.fromRGB(255, 225, 235), LightDirection = Vector3.new(0.4, -0.7, 1),
	}, parent)
	local world = make("WorldModel", {}, view)
	copy.Parent = world
	local camera = make("Camera", { FieldOfView = 30 }, view)
	view.CurrentCamera = camera
	local look = head.CFrame
	camera.CFrame = CFrame.lookAt((look * CFrame.new(1.2, 0.1, -7.5)).Position, (look * CFrame.new(0, -0.9, 0)).Position)
	return true
end

function RevealScreen.Start()
	local gui = make("ScreenGui", { Name = "RevealScreen", DisplayOrder = 4, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local panel: Frame? = nil

	local function close()
		if panel then
			panel:Destroy()
			panel = nil
			JobScreen.setCovered(false)
		end
	end

	local showResult: (Story) -> ()

	-- "The Copycat was ..." - a beat of silence - and there it is.
	local function show(story: Story)
		close()
		local mine: Frame = make("Frame", {
			Name = "Intro",
			Active = true,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = C.Panel,
			Size = UDim2.fromOffset(300, 340),
		}, gui)
		panel = mine
		JobScreen.setCovered(true)
		ShopLook.round(mine, 14)
		ShopLook.outline(mine, RED, 2.5)
		ShopLook.glow(mine, C.Violet, 24)
		local size = JobScreen.fit(mine)
		local scale = make("UIScale", { Scale = size * 0.8 }, mine)
		ShopLook.tween(scale, 0.25, { Scale = size }, Enum.EasingStyle.Back)
		text(mine, { Name = "Title", FontFace = ShopLook.Title, Position = UDim2.fromOffset(12, 18), Size = UDim2.fromOffset(276, 34), Text = "The Copycat was...", TextSize = 24, TextXAlignment = Enum.TextXAlignment.Center })
		local mask = ShopLook.icon(mine, "Mask", { RED }, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(150, 168), Size = UDim2.fromOffset(130, 130) })
		JobSounds.heart(1)
		task.wait(1)
		if panel ~= mine then
			return
		end
		if portrait(mine, story.copycat) then
			mask.AnchorPoint = Vector2.zero -- the mask comes off
			mask.Position = UDim2.fromOffset(85, 103)
			ShopLook.tween(mask, 0.45, { Position = UDim2.fromOffset(222, 214), Rotation = 35, Size = UDim2.fromOffset(54, 54) }, Enum.EasingStyle.Back)
		end
		local name = text(mine, { Name = "Who", FontFace = ShopLook.Title, Position = UDim2.fromOffset(12, 274), Size = UDim2.fromOffset(276, 40), Text = story.copycat, TextColor3 = RED, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center })
		make("UITextSizeConstraint", { MaxTextSize = 32 }, name)
		JobSounds.boom()
		Moments.flash(RED, 0.3)
		task.wait(INTRO - 1)
		if panel == mine then
			showResult(story)
		end
	end

	function showResult(story: Story)
		close()
		local result = (RESULTS :: any)[story.reason] or { "Round over", "" }
		local friendsWon = story.reason == "Caught" or story.reason == "Escaped"
		local color = if friendsWon then C.Green elseif story.reason == "CopycatLeft" then C.Gold else RED
		local mine: Frame = make("Frame", {
			Name = "Reveal",
			Active = true,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = C.Panel,
			Size = UDim2.fromOffset(300, 340),
		}, gui)
		panel = mine
		JobScreen.setCovered(true)
		ShopLook.round(mine, 14)
		ShopLook.outline(mine, color, 2.5)
		ShopLook.glow(mine, C.Violet, 24)
		local size = JobScreen.fit(mine)
		local scale = make("UIScale", { Scale = size * 0.8 }, mine)
		ShopLook.tween(scale, 0.25, { Scale = size }, Enum.EasingStyle.Back)
		local function line(name: string, y: number, height: number, words: string, textColor: Color3, font: Font, limit: number): TextLabel
			local label = text(mine, {
				Name = name,
				FontFace = font,
				Position = UDim2.fromOffset(12, y),
				Size = UDim2.fromOffset(276, height),
				Text = words,
				TextColor3 = textColor,
				TextScaled = true,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			make("UITextSizeConstraint", { MaxTextSize = limit }, label)
			return label
		end
		line("Result", 6, 28, result[1], color, ShopLook.Title, 26)
		line("Detail", 36, 20, `{result[2]}. The Copycat was {story.copycat}`, C.Text, ShopLook.Bold, 14)
		local caption = line("Caption", 254, 24, "", C.Text, ShopLook.Bold, 17)
		line("Escaped", 282, 24, `Escaped: {if #story.escaped > 0 then table.concat(story.escaped, ", ") else "nobody"}`, C.Green, ShopLook.Medium, 14)
		line("Caught", 308, 24, `Caught: {if #story.caught > 0 then table.concat(story.caught, ", ") else "nobody"}`, C.SoftText, ShopLook.Medium, 14)
		local map = drawMap(mine)

		if story.reason == "CopycatLeft" then -- nobody won
			for index, step in { 7, 3, 0, -5 } do
				task.delay((index - 1) * 0.12, JobSounds.note, step, 0.5)
			end
		else
			JobSounds.ending(friendsWon)
		end

		local count = #story.x
		if count == 0 then
			return
		end
		task.spawn(function()
			local marker = dot(map, story.x[1], story.z[1], 11, RED, 5)
			ShopLook.outline(marker, C.Text, 1.5)
			local startedAt = os.clock()
			local drawn = 0
			local lastX, lastZ = math.huge, math.huge
			local nextEvent = 1
			local news, newsUntil = "", 0
			while panel == mine and drawn < count do
				local goal = math.min(count, math.ceil((os.clock() - startedAt) / REPLAY_TIME * count))
				while drawn < goal do
					drawn += 1
					local x, z, face = story.x[drawn], story.z[drawn], story.face[drawn]
					-- Only a new dot after a few studs, so standing still costs a phone nothing
					if (Vector2.new(x, z) - Vector2.new(lastX, lastZ)).Magnitude >= 4 then
						dot(map, x, z, 3, colorOf(story, face), 3)
						lastX, lastZ = x, z
					end
					while story.events[nextEvent] and story.events[nextEvent].at <= drawn do
						local event = story.events[nextEvent]
						nextEvent += 1
						news, newsUntil = `{event.kind}: {event.name}`, os.clock() + 1
						if event.kind == "Caught" then
							ShopLook.outline(dot(map, x, z, 9, C.Violet, 4), C.Text, 1)
							JobSounds.note(-3, 0.35)
						end
					end
				end
				if drawn > 0 then
					marker.Position = onMap(story.x[drawn], story.z[drawn])
					local face = story.face[drawn]
					local seconds = math.floor(drawn * story.step)
					local look = if face == SHADOW then "on the run" elseif face == story.copycat then "in its own body" else `looks like {face}`
					caption.Text = if os.clock() < newsUntil then news else string.format("%d:%02d  %s", seconds // 60, seconds % 60, look)
					caption.TextColor3 = colorOf(story, face)
				end
				RunService.Heartbeat:Wait()
			end
			if panel == mine then
				task.wait(1)
				caption.Text = "Pink: wearing a face. White: its own body."
				caption.TextColor3 = C.SoftText
			end
		end)
	end

	revealEvent.OnClientEvent:Connect(show)
	roundState:GetAttributeChangedSignal("Phase"):Connect(function()
		if roundState:GetAttribute("Phase") ~= "Reveal" then
			close()
		end
	end)
	-- Upright the window is as wide as the phone, so it lies over the shop buttons and the news.
	local function order()
		gui.DisplayOrder = if gui.AbsoluteSize.Y > gui.AbsoluteSize.X then 7 else 4
	end
	order()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		order()
		if panel then
			local scale = panel:FindFirstChildOfClass("UIScale") :: UIScale
			scale.Scale = JobScreen.fit(panel)
		end
	end)
end

return RevealScreen
