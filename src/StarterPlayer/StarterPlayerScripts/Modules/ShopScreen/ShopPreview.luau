--!strict
-- ShopPreview: your avatar inside the shop, wearing the item you're looking at. Drag it to turn it.
-- It's a separate avatar that exists on this device only, so trying something on never changes how
-- you really look.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local HeadGuard = require(script.Parent.Parent.HeadGuard)
local ShopLook = require(script.Parent.ShopLook)
local Moves = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Moves"))
local Wardrobe = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Wardrobe"))

local FIELD_OF_VIEW = 30
local TURN_SPEED = 0.012 -- radians for each pixel dragged
local IDLE_ANIMATION = "rbxassetid://507766388" -- Roblox's normal standing animation

local ShopPreview = {}

local ownLook: HumanoidDescription? = nil
local madeAvatars: { [string]: Model } = {} -- one for each outfit tried on, so going back to it is instant

-- Your Roblox avatar, not your body in the mall: that one may be wearing something. Yields.
local function getOwnLook(): HumanoidDescription
	if not ownLook then
		local ok, result = pcall(function()
			return Players:GetHumanoidDescriptionFromUserIdAsync(Players.LocalPlayer.UserId)
		end)
		if not ok then
			return Instance.new("HumanoidDescription") -- a plain avatar. Tries again next time.
		end
		ownLook = result
	end
	return ownLook :: HumanoidDescription
end

-- An avatar in this outfit. Yields the first time.
local function getAvatar(outfitId: string?): Model
	local key = outfitId or "own"
	if not madeAvatars[key] then
		local avatar = Players:CreateHumanoidModelFromDescriptionAsync(
			Wardrobe.dressed(getOwnLook(), outfitId),
			Enum.HumanoidRigType.R15
		)
		for _, part in avatar:GetDescendants() do
			if part:IsA("LuaSourceContainer") then
				part:Destroy()
			end
		end
		avatar.Name = "Avatar"
		local humanoid = avatar:FindFirstChildOfClass("Humanoid") :: Humanoid
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		local root = avatar:FindFirstChild("HumanoidRootPart") :: BasePart
		root.Anchored = true
		avatar:PivotTo(CFrame.new())
		Wardrobe.addPieces(avatar, "Outfit", outfitId)
		if not ownLook then
			return avatar
		end
		madeAvatars[key] = avatar
	end
	return madeAvatars[key]:Clone()
end

export type Preview = {
	Show: (outfitId: string?, maskId: string?, color: Color3, move: string?) -> (),
}

-- Fills a ViewportFrame. Everything stops by itself when the ViewportFrame is destroyed.
function ShopPreview.start(view: ViewportFrame): Preview
	view.Ambient = Color3.fromRGB(165, 160, 210)
	view.LightColor = Color3.fromRGB(255, 245, 255)
	view.LightDirection = Vector3.new(0.5, -0.8, 1)
	local camera = Instance.new("Camera")
	camera.FieldOfView = FIELD_OF_VIEW
	camera.Parent = view
	view.CurrentCamera = camera

	local world = Instance.new("WorldModel")
	world.Parent = view
	local disc = Instance.new("Part")
	disc.Name = "Light"
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.Neon
	disc.Size = Vector3.new(0.12, 3.6, 3.6)
	disc.Anchored = true
	disc.Parent = world

	local center, height = Vector3.zero, 5.6
	local waiting = ShopLook.text(view, {
		Size = UDim2.fromScale(1, 1),
		Text = "Loading your avatar",
		TextColor3 = ShopLook.Colors.SoftText,
		TextSize = 14,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local newest = 0 -- counts changes, so a slow avatar can't replace a newer choice
	local avatar: Model? = nil
	local shownOutfit: string? = nil
	local shownMove: string? = nil
	local moveTrack: AnimationTrack? = nil

	-- Plays the emote you're looking at again and again.
	local function showMove(name: string?)
		if name == shownMove and moveTrack then
			return
		end
		shownMove = name
		if moveTrack then
			moveTrack:Stop(0.2)
			moveTrack = nil
		end
		local animator = avatar and avatar:FindFirstChildWhichIsA("Animator", true)
		if name and animator then
			local animation = Instance.new("Animation")
			animation.AnimationId = Moves[name].Animation
			local track = animator:LoadAnimation(animation)
			track.Looped = true
			track.Priority = Enum.AnimationPriority.Action
			track:Play(0.2)
			moveTrack = track
		end
	end

	local function showAvatar(outfitId: string?, maskId: string?)
		newest += 1
		local mine = newest
		if avatar and shownOutfit == outfitId then
			Wardrobe.addPieces(avatar, "Mask", maskId)
			return
		end
		local ok, new = pcall(getAvatar, outfitId)
		if not ok then
			warn(`[Wrong Friend] Couldn't make the preview avatar: {new}`)
			if newest == mine and not avatar then
				waiting.Text = "Couldn't load your avatar"
			end
			return
		elseif newest ~= mine or not view:IsDescendantOf(game) then
			new:Destroy()
			return
		end
		if avatar then
			avatar:Destroy()
		end
		avatar, shownOutfit = new, outfitId
		local box, size = new:GetBoundingBox()
		height = size.Y
		center = Vector3.new(0, box.Position.Y, 0)
		disc.CFrame = CFrame.new(0, center.Y - height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
		Wardrobe.addPieces(new, "Mask", maskId)
		new.Parent = world
		waiting.Visible = false
		task.spawn(function()
			while new.Parent do
				HeadGuard.look(new)
				task.wait(0.5)
			end
		end)
		local humanoid = new:FindFirstChildOfClass("Humanoid") :: Humanoid
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if animator then
			local idle = Instance.new("Animation")
			idle.AnimationId = IDLE_ANIMATION
			local track = animator:LoadAnimation(idle)
			track.Looped = true
			track:Play(0)
		end
	end

	local turned, clock = 0, 0
	local dragging: InputObject? = nil
	local lastX = 0
	view.Active = true
	view.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, lastX = input, input.Position.X
		end
	end)
	local connections = {
		UserInputService.InputChanged:Connect(function(input)
			local isMouse = dragging and dragging.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseMovement
			if input == dragging or isMouse then
				turned -= (input.Position.X - lastX) * TURN_SPEED
				lastX = input.Position.X
			end
		end),
		UserInputService.InputEnded:Connect(function(input)
			if input == dragging then
				dragging = nil
			end
		end),
		RunService.PreRender:Connect(function(delta)
			if not dragging then
				clock += delta
			end
			local shape = view.AbsoluteSize.X / math.max(view.AbsoluteSize.Y, 1)
			local needed = math.max(height * 1.25, 4.6 / math.max(shape, 0.1))
			local distance = needed / 2 / math.tan(math.rad(FIELD_OF_VIEW / 2))
			-- The avatar faces the camera and sways slowly from side to side.
			local angle = math.pi + turned + math.sin(clock * 0.7) * 0.45
			camera.CFrame = CFrame.new(center) * CFrame.Angles(0, angle, 0) * CFrame.Angles(-0.08, 0, 0) * CFrame.new(0, 0, distance)
		end),
	}
	view.Destroying:Once(function()
		for _, connection in connections do
			connection:Disconnect()
		end
	end)

	return {
		Show = function(outfitId, maskId, color, move)
			disc.Color = color
			task.spawn(function()
				local before = avatar
				showAvatar(outfitId, maskId)
				if avatar ~= before then
					moveTrack = nil -- it belonged to the old avatar
				end
				showMove(move)
			end)
		end,
	}
end

return ShopPreview
