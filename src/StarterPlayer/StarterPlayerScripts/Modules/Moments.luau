--!strict
-- Moments: confetti, flashes and shakes for the big moments. They lie over the screen of this
-- player only and never take a tap. "Less flashing and shaking" in the settings calms them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Options = require(script.Parent.Options)
local ShopLook = require(script.Parent.ShopScreen.ShopLook)

local make, C = ShopLook.make, ShopLook.Colors
local COLORS = { C.Cyan, C.Pink, C.Gold, C.Green, C.Violet }

local Moments = {}

local random = Random.new()
local gui: ScreenGui

-- Paper falls from the top of the screen.
function Moments.confetti(count: number)
	for index = 1, if Options.values.Calm then math.ceil(count / 4) else count do
		task.delay(index * 0.018, function()
			local x = random:NextNumber()
			local paper = make("Frame", {
				BackgroundColor3 = COLORS[index % #COLORS + 1],
				Position = UDim2.new(x, 0, 0, -20),
				Rotation = random:NextInteger(0, 360),
				Size = UDim2.fromOffset(random:NextInteger(6, 11), random:NextInteger(9, 16)),
			}, gui)
			local seconds = random:NextNumber(1.6, 2.8)
			ShopLook.tween(paper, seconds, {
				Position = UDim2.new(x + random:NextNumber(-0.1, 0.1), 0, 1, 30),
				Rotation = paper.Rotation + random:NextInteger(-540, 540),
			}, Enum.EasingStyle.Sine)
			task.delay(seconds, paper.Destroy, paper)
		end)
	end
end

-- The whole screen lights up in one colour and fades.
function Moments.flash(color: Color3, strength: number)
	local calm = Options.values.Calm
	local sheet = make("Frame", {
		BackgroundColor3 = color,
		BackgroundTransparency = if calm then 0.85 else 1 - strength,
		Position = UDim2.fromScale(-0.1, -0.2),
		Size = UDim2.fromScale(1.2, 1.4),
	}, gui)
	ShopLook.tween(sheet, 0.6, { BackgroundTransparency = 1 })
	task.delay(0.6, sheet.Destroy, sheet)
end

-- The camera shakes for a moment.
function Moments.shake(strength: number)
	local body = Players.LocalPlayer.Character
	local humanoid = body and body:FindFirstChildOfClass("Humanoid")
	if Options.values.Calm or not humanoid then
		return
	end
	task.spawn(function()
		for step = 8, 1, -1 do
			local size = strength * step / 8
			humanoid.CameraOffset = Vector3.new(random:NextNumber(-size, size), random:NextNumber(-size, size), 0)
			task.wait(0.04)
		end
		humanoid.CameraOffset = Vector3.zero
	end)
end

-- The mask rushes at you.
function Moments.mask(color: Color3)
	local mask = ShopLook.icon(gui, "Mask", { color }, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(150, 150),
	})
	local scale = make("UIScale", { Scale = if Options.values.Calm then 1 else 0.1 }, mask)
	if not Options.values.Calm then
		ShopLook.tween(scale, 0.45, { Scale = 4.5 }, Enum.EasingStyle.Back)
	end
	task.delay(0.5, function()
		for _, part in mask:GetDescendants() do
			if part:IsA("Frame") then
				ShopLook.tween(part, 0.25, { BackgroundTransparency = 1 })
			end
		end
	end)
	task.delay(0.8, mask.Destroy, mask)
end

-- Mask coins pop out of a place in the mall and fly to you. Only you see them.
function Moments.coins(from: Vector3, count: number)
	local models = ReplicatedStorage:FindFirstChild("Models")
	local source = models and models:FindFirstChild("reward_coin")
	if not source then
		return
	end
	type Coin = { model: Model, side: Vector3, wait: number }
	local coins: { Coin } = {}
	for index = 1, if Options.values.Calm then 1 else count do
		local model = source:Clone() :: Model
		model:ScaleTo(0.3)
		local angle = index / count * math.pi * 2
		table.insert(coins, { model = model, side = Vector3.new(math.cos(angle) * 1.6, random:NextNumber(1.6, 2.8), math.sin(angle) * 1.6), wait = (index - 1) * 0.07 })
	end
	local passed = 0
	local step: RBXScriptConnection
	step = RunService.RenderStepped:Connect(function(elapsed)
		passed += elapsed
		local body = Players.LocalPlayer.Character
		local home = if body then body:GetPivot().Position else from
		local left = 0
		for _, coin in coins do
			local t = passed - coin.wait
			if t > 1.25 then
				coin.model:Destroy()
				continue
			end
			left += 1
			if t > 0 then
				local up = 1 - (1 - math.min(t / 0.55, 1)) ^ 3 -- out of the station, a moment in the air, then to you
				local home2 = math.clamp((t - 0.7) / 0.5, 0, 1) ^ 2
				coin.model:PivotTo(CFrame.new((from + coin.side * up):Lerp(home, home2)) * CFrame.Angles(0, t * 11, 0))
				coin.model.Parent = workspace
			end
		end
		if left == 0 then
			step:Disconnect()
		end
	end)
end

function Moments.Start()
	gui = make("ScreenGui", { Name = "Moments", DisplayOrder = 8, IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return Moments
