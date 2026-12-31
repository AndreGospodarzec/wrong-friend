--!strict
-- LightsOut: makes the mall dark, opens the exits on this screen, and shows how long you still
-- have to stand there. The server measures the time. This only shows it.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameSettings = require(Shared:WaitForChild("GameSettings"))
local roundState = Shared:WaitForChild("RoundState")
local exitEvent = Shared:WaitForChild("ExitEvent") :: RemoteEvent
local roleGiven = Shared:WaitForChild("RoleGiven") :: RemoteEvent
local CheckScreen = require(script.Parent.CheckScreen)
local JobSounds = require(script.Parent.JobScreen.JobSounds)
local Moments = require(script.Parent.Moments)
local ShopLook = require(script.Parent.ShopScreen.ShopLook)
local Toast = require(script.Parent.Toast)

local make, text, C = ShopLook.make, ShopLook.text, ShopLook.Colors
local STAND_TIME = GameSettings.Escape.StandTime
local DARK = {
	Ambient = Color3.fromRGB(58, 54, 104),
	Brightness = 0.4,
	ClockTime = 0,
	OutdoorAmbient = Color3.fromRGB(58, 54, 104),
}
-- The colours turn cold too, so it feels different at once.
local COLD = { Brightness = 0.02, Contrast = 0.06, Saturation = -0.12, TintColor = Color3.fromRGB(220, 228, 255) }

local LightsOut = {}

local isDark = false
local role = "Friend"
local ownLight: PointLight? = nil
local signs: { { box: Frame, door: BasePart } } = {}
local signGui: ScreenGui
local doorLooks: { [BasePart]: { color: Color3, material: Enum.Material, transparency: number } } = {}

local function openExits()
	local mall = workspace:FindFirstChild("Mall")
	local folder = mall and mall:FindFirstChild("Exits")
	for _, exit in if folder then folder:GetChildren() else {} do
		for _, part in exit:GetChildren() do
			if part:IsA("BasePart") and part.Name ~= "Sign Exit" then
				doorLooks[part] = { color = part.Color, material = part.Material, transparency = part.Transparency }
				part.Color = C.Cyan
				part.Material = Enum.Material.Neon
				part.Transparency = if part.Name == "Pad" then 0.4 elseif part.Name == "Door" then 0.25 else 0
			end
		end
		local door = exit:FindFirstChild("Door")
		if not door then
			continue
		end
		local box = make("Frame", {
			Name = "ExitSign",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = C.Panel,
			BackgroundTransparency = 0.2,
			Size = UDim2.fromOffset(70, 32),
		}, signGui)
		ShopLook.round(box, 8)
		ShopLook.outline(box, C.Cyan, 1.5, 0.2)
		text(box, { FontFace = ShopLook.Title, Size = UDim2.fromScale(1, 0.55), Text = "EXIT", TextColor3 = C.Cyan, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center })
		text(box, { Name = "Far", Position = UDim2.fromScale(0, 0.52), Size = UDim2.fromScale(1, 0.4), Text = "", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center })
		table.insert(signs, { box = box, door = door })
	end
end

-- Shows where an exit is, even through walls. An exit you aren't looking at waits at the edge.
local function placeSign(sign: { box: Frame, door: BasePart }, index: number, from: Vector3)
	local camera = workspace.CurrentCamera
	local size = camera.ViewportSize
	local goal = sign.door.Position + Vector3.new(0, 3, 0)
	local point = camera:WorldToViewportPoint(goal)
	local side = camera.CFrame:PointToObjectSpace(goal).X
	local edge = 56
	local x, y = point.X, point.Y
	if point.Z <= 0 or x < edge or x > size.X - edge then
		x = if side < 0 then edge else size.X - edge
		y = size.Y / 2 + (index - 1) * 48 -- so two at the same edge don't cover each other
	end
	sign.box.Position = UDim2.fromOffset(x, math.clamp(y, size.Y * 0.36, size.Y * 0.7));
	(sign.box:FindFirstChild("Far") :: TextLabel).Text = `{math.floor((sign.door.Position - from).Magnitude / 5) * 5} studs`
end

local function closeExits()
	for part, look in doorLooks do
		part.Color, part.Material, part.Transparency = look.color, look.material, look.transparency
	end
	table.clear(doorLooks)
	for _, sign in signs do
		sign.box:Destroy()
	end
	table.clear(signs)
end

function LightsOut.Start()
	local bright = {}
	for name in DARK do
		bright[name] = (Lighting :: any)[name]
	end
	local colors = Lighting:WaitForChild("MallColors") :: any
	local warm = {}
	for name in COLD do
		warm[name] = colors[name]
	end
	local gui = make("ScreenGui", { Name = "LightsOut", DisplayOrder = 2, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	local bar = make("Frame", {
		Name = "Escape",
		BackgroundColor3 = C.Panel,
		BackgroundTransparency = 0.2,
		Size = UDim2.fromOffset(260, 46),
		Visible = false,
	}, gui)
	ShopLook.round(bar, 12)
	ShopLook.outline(bar, C.Cyan, 1.5, 0.2)
	local barScale = make("UIScale", {}, bar)
	text(bar, { Name = "Label", FontFace = ShopLook.Title, Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 0, 22), Text = "Stay here to escape", TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center })
	local track = make("Frame", { Name = "Track", BackgroundColor3 = C.BoxLight, Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -28, 0, 6) }, bar)
	ShopLook.round(track, 5)
	local fill = make("Frame", { Name = "Fill", BackgroundColor3 = C.Cyan, Size = UDim2.fromScale(0, 1) }, track)
	ShopLook.round(fill, 5)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Where the other buttons to press are
	local function placeBar()
		barScale.Scale = ShopLook.promptSlot(bar)
	end
	bar:GetPropertyChangedSignal("Visible"):Connect(function()
		if bar.Visible then
			placeBar()
		end
	end)
	placeBar()

	-- Its own screen, because it needs the whole display and lies under all the other screens
	signGui = make("ScreenGui", { Name = "ExitSigns", DisplayOrder = -1, ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None }, gui.Parent)

	local freeAt: number? = nil

	local function setDark(dark: boolean)
		if dark == isDark then
			return
		end
		isDark = dark
		ShopLook.tween(Lighting, if dark then 0.5 else 0.8, if dark then DARK else bright)
		ShopLook.tween(colors, if dark then 0.5 else 0.8, if dark then COLD else warm)
		if dark and roundState:GetAttribute("Phase") == "Main" then
			-- Only a power cut: the lights come back, and the exits stay shut.
			JobSounds.whoosh()
			if CheckScreen.isRunning() then
				Toast.show("Power cut! The exits stay shut.", C.Gold)
			else
				CheckScreen.banner("Power cut!", "The exits stay shut", C.Gold, 3)
			end
		elseif dark then
			openExits()
			JobSounds.whoosh()
			local help = if role == "Copycat"
				then "Two exits are open. Stop them!"
				elseif role == "Echo" then "Two exits are open. Confuse them!"
				else `Get to an exit and stay there for {STAND_TIME} s`
			if CheckScreen.isRunning() then
				Toast.show(`Lights out! {help}`, C.Cyan)
			else
				CheckScreen.banner("Lights out!", help, C.Cyan, 4)
			end
		else
			closeExits()
			freeAt = nil
			if ownLight then
				ownLight:Destroy()
				ownLight = nil
			end
		end
	end

	roleGiven.OnClientEvent:Connect(function(newRole: string)
		role = newRole
	end)
	local function onPhase()
		local phase = roundState:GetAttribute("Phase")
		local isCut = phase == "Main" and roundState:GetAttribute("PowerCut") == true
		if phase == "LightsOut" and isDark and #signs == 0 then
			setDark(false) -- a power cut ran into the real thing, which opens the exits
		end
		setDark(phase == "LightsOut" or isCut)
	end
	roundState:GetAttributeChangedSignal("PowerCut"):Connect(onPhase)
	roundState:GetAttributeChangedSignal("Phase"):Connect(onPhase)
	onPhase()

	exitEvent.OnClientEvent:Connect(function(what: string, a: any, b: any)
		freeAt = if what == "Standing" then a else nil
		if what == "Standing" then
			JobSounds.note(5, 0.4)
		elseif what == "Shut" then
			Toast.show("The door stays shut for you", C.Gold)
		elseif what == "Escaped" then
			if b then
				CheckScreen.banner("You escaped!", "Wait here for the others", C.Green, 5)
				JobSounds.done("Exit")
				Moments.flash(C.Green, 0.3)
				Moments.confetti(30)
			else
				Toast.show(`{a} escaped`, C.Green)
				JobSounds.note(12, 0.35)
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		bar.Visible = freeAt ~= nil
		if freeAt then
			local left = math.clamp((freeAt - workspace:GetServerTimeNow()) / STAND_TIME, 0, 1)
			fill.Size = UDim2.fromScale(1 - left, 1)
		end
		if not isDark then
			return
		end
		local body = Players.LocalPlayer.Character
		local root = body and body:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return
		end
		-- A soft light round yourself. Only this screen shows it, so it doesn't betray you.
		if not ownLight or ownLight.Parent ~= root then
			ownLight = make("PointLight", { Name = "OwnLight", Brightness = 1.2, Color = Color3.fromRGB(190, 200, 255), Range = 26 }, root)
		end
		signGui.Enabled = role ~= "Escaped"
		for index, sign in signs do
			placeSign(sign, index, root.Position)
		end
	end)
end

return LightsOut
