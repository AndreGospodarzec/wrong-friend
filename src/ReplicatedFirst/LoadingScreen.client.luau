--!strict
-- LoadingScreen: the mask and the name of the game, until the mall has arrived on this device.
-- Drawn from simple shapes and on its own, because nothing else is loaded yet.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local SHORTEST = 1.5 -- in seconds, so it never just flashes by
local LONGEST = 25
local DARK = Color3.fromRGB(15, 13, 34)
local WHITE = Color3.fromRGB(245, 243, 250)
local CYAN = Color3.fromRGB(80, 230, 255)

local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreen"
gui.DisplayOrder = 100
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local all = Instance.new("CanvasGroup") -- fades everything together
all.BackgroundColor3 = DARK
all.BorderSizePixel = 0
all.Size = UDim2.fromScale(1, 1)
all.Parent = gui

local function shape(parent: Instance, x: number, y: number, w: number, h: number, color: Color3): Frame
	local part = Instance.new("Frame")
	part.AnchorPoint = Vector2.new(0.5, 0.5)
	part.BackgroundColor3 = color
	part.BorderSizePixel = 0
	part.Position = UDim2.fromScale(x, y)
	part.Size = UDim2.fromScale(w, h)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = part
	part.Parent = parent
	return part
end

local mask = Instance.new("Frame")
mask.AnchorPoint = Vector2.new(0.5, 0.5)
mask.BackgroundTransparency = 1
mask.Position = UDim2.fromScale(0.5, 0.38)
mask.Size = UDim2.fromScale(0.34, 0.34)
Instance.new("UIAspectRatioConstraint", mask)
mask.Parent = all
shape(mask, 0.5, 0.5, 0.7, 0.92, WHITE)
shape(mask, 0.36, 0.42, 0.15, 0.21, DARK)
shape(mask, 0.64, 0.42, 0.15, 0.21, DARK)
shape(mask, 0.5, 0.72, 0.32, 0.17, DARK)
shape(mask, 0.5, 0.675, 0.36, 0.13, WHITE)

local function words(message: string, y: number, height: number, color: Color3, weight: Enum.FontWeight, slope: Enum.FontStyle)
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", weight, slope)
	label.Position = UDim2.fromScale(0.5, y)
	label.Size = UDim2.fromScale(0.8, height)
	label.Text = message
	label.TextColor3 = color
	label.TextScaled = true
	label.Parent = all
end
words("WRONG FRIEND", 0.64, 0.1, WHITE, Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
words("One of you is not who they say they are", 0.73, 0.035, Color3.fromRGB(185, 185, 225), Enum.FontWeight.Medium, Enum.FontStyle.Normal)
local track = shape(all, 0.5, 0.82, 0.3, 0.012, Color3.fromRGB(46, 40, 92))
track.ClipsDescendants = true
local runner = shape(track, 0, 0.5, 0.3, 1, CYAN)

gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()
TweenService:Create(runner, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromScale(1, 0.5) }):Play()
TweenService:Create(mask, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromScale(0.5, 0.4), Rotation = 4 }):Play()

local startedAt = os.clock()
while (not game:IsLoaded() or os.clock() - startedAt < SHORTEST) and os.clock() - startedAt < LONGEST do
	task.wait(0.1)
end
local fade = TweenService:Create(all, TweenInfo.new(0.5), { GroupTransparency = 1 })
fade:Play()
fade.Completed:Wait()
gui:Destroy()
