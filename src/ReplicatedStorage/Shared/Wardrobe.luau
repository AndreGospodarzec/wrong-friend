--!strict
-- Wardrobe: how every finished outfit and mask looks, and how it's put on a body.
-- The server uses it for real bodies, and the shop uses it for the preview, so both look the same.
--
-- An outfit recolours the body and leaves out normal clothes. Outfits and masks can also have parts
-- that are fixed to a limb. Sizes and places are shares of that limb, so they fit every body:
-- 1 is as wide, high or deep as the limb, and -0.5 on the last axis is its front.
--
-- A 3D model takes the place of these simple parts when ReplicatedStorage has a folder "Models"
-- with a model named after the item. Each of its parts has the attributes Limb, Share and Place.

type Piece = {
	Limb: string,
	Size: Vector3,
	Place: Vector3,
	Color: Color3,
	Glow: boolean?,
	Round: boolean?,
}
type Look = {
	Body: Color3?, -- colour of arms, legs and torso
	Head: Color3?,
	HideAccessories: boolean?, -- otherwise hair, hats and face accessories stay
	Pieces: { Piece },
}

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local rgb = Color3.fromRGB
local v = Vector3.new

local LOOKS: { [string]: Look } = {}

-- A curved mouth made of small blocks, for masks.
local function addSmile(pieces: { Piece }, color: Color3, glow: boolean, front: (x: number, y: number) -> number)
	for step = -4, 4 do
		local x = step * 0.058
		local y = -0.24 + x * x * 2.2
		table.insert(pieces, {
			Limb = "Head",
			Size = v(0.062, 0.05 + math.abs(step) * 0.006, 0.05),
			Place = v(x, y, front(x, y)),
			Color = color,
			Glow = glow,
		})
	end
end

-- Its shiny shell with gold joints is a 3D model. Without the model it's plain white plastic.
LOOKS.shop_mannequin = {
	Body = rgb(236, 238, 250),
	Head = rgb(236, 238, 250),
	HideAccessories = true,
	Pieces = {},
}

LOOKS.mall_shadow = {
	Body = rgb(38, 34, 80),
	Head = rgb(38, 34, 80),
	HideAccessories = true,
	Pieces = {},
}

do
	local cyan = rgb(80, 235, 255)
	local pieces: { Piece } = {
		{ Limb = "UpperTorso", Size = v(1.03, 0.09, 1.06), Place = v(0, 0.1, 0), Color = cyan, Glow = true },
	}
	for _, side in { { "Left", -1 }, { "Right", 1 } } do
		local name, out = side[1] :: string, side[2] :: number
		table.insert(pieces, { Limb = name .. "UpperArm", Size = v(1.06, 0.09, 1.06), Place = v(0, -0.1, 0), Color = cyan, Glow = true })
		table.insert(pieces, { Limb = name .. "LowerArm", Size = v(1.06, 0.09, 1.06), Place = v(0, -0.25, 0), Color = cyan, Glow = true })
		table.insert(pieces, { Limb = name .. "UpperLeg", Size = v(0.06, 0.86, 0.22), Place = v(out * 0.5, 0, 0), Color = cyan, Glow = true })
		table.insert(pieces, { Limb = name .. "LowerLeg", Size = v(0.06, 0.86, 0.22), Place = v(out * 0.5, 0, 0), Color = cyan, Glow = true })
	end
	LOOKS.neon_tracksuit = { Body = rgb(32, 28, 66), Pieces = pieces }
end

do
	local box, pen = rgb(190, 145, 92), rgb(45, 32, 26)
	local pieces: { Piece } = {
		{ Limb = "Head", Size = v(0.92, 1, 0.06), Place = v(0, 0, -0.54), Color = box },
		{ Limb = "Head", Size = v(0.17, 0.24, 0.03), Place = v(-0.2, 0.12, -0.575), Color = pen, Round = true },
		{ Limb = "Head", Size = v(0.17, 0.24, 0.03), Place = v(0.2, 0.12, -0.575), Color = pen, Round = true },
	}
	addSmile(pieces, pen, false, function()
		return -0.56
	end)
	LOOKS.cardboard_mask = { Pieces = pieces }
end

do
	local pink = rgb(255, 80, 205)
	-- How far forward the surface of the egg-shaped mask is at one spot.
	local function front(x: number, y: number): number
		return -0.4 - 0.2 * math.sqrt(math.max(0, 1 - (x / 0.44) ^ 2 - (y / 0.52) ^ 2))
	end
	local pieces: { Piece } = {
		{ Limb = "Head", Size = v(0.88, 1.04, 0.4), Place = v(0, 0, -0.4), Color = rgb(24, 18, 44), Round = true },
		{ Limb = "Head", Size = v(0.17, 0.22, 0.06), Place = v(-0.18, 0.12, front(0.18, 0.12)), Color = pink, Glow = true, Round = true },
		{ Limb = "Head", Size = v(0.17, 0.22, 0.06), Place = v(0.18, 0.12, front(0.18, 0.12)), Color = pink, Glow = true, Round = true },
	}
	addSmile(pieces, pink, true, front)
	LOOKS.neon_grin = { Pieces = pieces }
end

do
	local navy, dark, gold = rgb(52, 74, 135), rgb(26, 28, 48), rgb(255, 210, 90)
	LOOKS.mall_guard = {
		Body = navy,
		Pieces = {
			{ Limb = "LowerTorso", Size = v(1.05, 0.55, 1.1), Place = v(0, 0.1, 0), Color = dark },
			{ Limb = "LowerTorso", Size = v(0.18, 0.5, 0.1), Place = v(0, 0.1, -0.58), Color = gold },
			{ Limb = "UpperTorso", Size = v(0.16, 0.2, 0.08), Place = v(-0.24, 0.2, -0.53), Color = gold, Round = true },
			{ Limb = "UpperTorso", Size = v(0.09, 0.62, 0.05), Place = v(0, 0.08, -0.52), Color = dark },
			{ Limb = "LeftUpperArm", Size = v(1.06, 0.14, 1.06), Place = v(0, 0.2, 0), Color = gold },
			{ Limb = "RightUpperArm", Size = v(1.06, 0.14, 1.06), Place = v(0, 0.2, 0), Color = gold },
			-- The torch on the belt
			{ Limb = "RightUpperLeg", Size = v(0.28, 0.5, 0.28), Place = v(0.6, 0.25, 0), Color = dark },
			{ Limb = "RightUpperLeg", Size = v(0.34, 0.1, 0.34), Place = v(0.6, 0, 0), Color = rgb(255, 245, 190), Glow = true },
		},
	}
end

do
	local gold = rgb(255, 225, 90)
	local pieces: { Piece } = {
		{ Limb = "UpperTorso", Size = v(0.07, 1.02, 0.05), Place = v(0, 0, -0.52), Color = gold },
		{ Limb = "UpperTorso", Size = v(1.03, 0.1, 1.06), Place = v(0, -0.42, 0), Color = gold },
		{ Limb = "LeftUpperArm", Size = v(1.06, 0.16, 1.06), Place = v(0, 0.12, 0), Color = gold },
		{ Limb = "RightUpperArm", Size = v(1.06, 0.16, 1.06), Place = v(0, 0.12, 0), Color = gold },
	}
	-- Prize badges, front and back
	for index, spot in { { -0.32, 0.24 }, { -0.16, 0.08 }, { -0.32, -0.1 }, { 0.2, 0.26 }, { 0.34, 0.06 }, { 0.2, -0.12 } } do
		local color = ({ rgb(80, 230, 255), rgb(90, 235, 150), rgb(255, 150, 90) })[index % 3 + 1]
		for _, side in { -0.53, 0.53 } do
			table.insert(pieces, { Limb = "UpperTorso", Size = v(0.13, 0.16, 0.06), Place = v(spot[1], spot[2], side), Color = color, Glow = true, Round = true })
		end
	end
	LOOKS.arcade_champion = { Body = rgb(150, 42, 150), Pieces = pieces }
end

do
	local white, line = rgb(236, 240, 252), rgb(60, 66, 100)
	local function front(x: number, y: number): number
		return -0.4 - 0.2 * math.sqrt(math.max(0, 1 - (x / 0.48) ^ 2 - (y / 0.56) ^ 2))
	end
	local pieces: { Piece } = {
		{ Limb = "Head", Size = v(0.96, 1.12, 0.4), Place = v(0, 0, -0.4), Color = white, Round = true },
		{ Limb = "Head", Size = v(0.18, 0.2, 0.06), Place = v(-0.19, 0.12, front(0.19, 0.12)), Color = line, Round = true },
		{ Limb = "Head", Size = v(0.18, 0.2, 0.06), Place = v(0.19, 0.12, front(0.19, 0.12)), Color = line, Round = true },
	}
	addSmile(pieces, line, false, front)
	-- The crack runs down from the forehead past one eye
	local spot = Vector2.new(0.1, 0.42)
	for _, step in { Vector2.new(0.05, -0.07), Vector2.new(-0.04, -0.06), Vector2.new(0.07, -0.06), Vector2.new(0.05, -0.07), Vector2.new(-0.03, -0.08), Vector2.new(0.05, -0.07) } do
		spot += step
		table.insert(pieces, { Limb = "Head", Size = v(0.045, 0.085, 0.04), Place = v(spot.X, spot.Y, front(spot.X, spot.Y)), Color = line })
	end
	LOOKS.cracked_porcelain = { Pieces = pieces }
end

-- The white grinning mask of the game itself: raised by the Copycat, and worn by every Echo.
-- It isn't a shop item.
do
	local dark = rgb(20, 16, 42)
	local function front(x: number, y: number): number
		return -0.4 - 0.2 * math.sqrt(math.max(0, 1 - (x / 0.5) ^ 2 - (y / 0.6) ^ 2))
	end
	local pieces: { Piece } = {
		{ Limb = "Head", Size = v(1, 1.2, 0.4), Place = v(0, 0, -0.4), Color = rgb(245, 245, 255), Round = true },
		{ Limb = "Head", Size = v(0.2, 0.26, 0.06), Place = v(-0.2, 0.12, front(0.2, 0.12)), Color = dark, Round = true },
		{ Limb = "Head", Size = v(0.2, 0.26, 0.06), Place = v(0.2, 0.12, front(0.2, 0.12)), Color = dark, Round = true },
	}
	addSmile(pieces, dark, false, front)
	LOOKS.white_mask = { Pieces = pieces }
end

local KEPT_ACCESSORIES = {
	[Enum.AccessoryType.Hair] = true,
	[Enum.AccessoryType.Hat] = true,
	[Enum.AccessoryType.Face] = true,
	[Enum.AccessoryType.Eyebrow] = true,
	[Enum.AccessoryType.Eyelash] = true,
}

local Wardrobe = {}

-- The 3D model of an item, if it has one.
local function modelOf(itemId: string): Instance?
	local models = ReplicatedStorage:FindFirstChild("Models")
	return models and models:FindFirstChild(itemId)
end

-- Fixes one part to a limb. Its size and place are shares of the limb.
local function fix(part: BasePart, limb: BasePart, share: Vector3, place: Vector3)
	part.Size = limb.Size * share
	part.Anchored = false
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Massless = true
	local offset = CFrame.new(limb.Size * place)
	part.CFrame = limb.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0 = limb
	weld.Part1 = part
	weld.C0 = offset
	weld.Parent = part
end

-- Whether this item is finished and can be shown.
function Wardrobe.has(itemId: string?): boolean
	return itemId ~= nil and (LOOKS[itemId] ~= nil or modelOf(itemId) ~= nil)
end

-- The player's own look with an outfit over it. Doesn't change ownLook.
function Wardrobe.dressed(ownLook: HumanoidDescription, outfitId: string?): HumanoidDescription
	local result = ownLook:Clone()
	local look = outfitId and LOOKS[outfitId]
	if not look then
		return result
	end
	result.Shirt, result.Pants, result.GraphicTShirt = 0, 0, 0
	if look.Body then
		for _, part in { "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor", "TorsoColor" } do
			(result :: any)[part] = look.Body
		end
	end
	if look.Head then
		result.HeadColor = look.Head
	end
	local kept = {}
	if not look.HideAccessories then
		for _, accessory in result:GetAccessories(true) do
			if KEPT_ACCESSORIES[accessory.AccessoryType] then
				table.insert(kept, accessory)
			end
		end
	end
	result:SetAccessories(kept, true)
	return result
end

function Wardrobe.removePieces(body: Model, slot: string)
	local old = body:FindFirstChild(`Worn{slot}`)
	if old then
		old:Destroy()
	end
end

-- Fixes an item's parts to a body, in place of the ones already in that slot.
function Wardrobe.addPieces(body: Model, slot: string, itemId: string?)
	Wardrobe.removePieces(body, slot)
	if not itemId then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = `Worn{slot}`

	local model = modelOf(itemId)
	if model then
		for _, template in model:GetChildren() do
			local limb = body:FindFirstChild(template:GetAttribute("Limb") or "Head")
			if template:IsA("BasePart") and limb and limb:IsA("BasePart") then
				local part = template:Clone()
				fix(part, limb, template:GetAttribute("Share"), template:GetAttribute("Place"))
				part.Parent = folder
			end
		end
		folder.Parent = body
		return
	end

	local look = LOOKS[itemId]
	if not look or #look.Pieces == 0 then
		return
	end
	for _, piece in look.Pieces do
		local limb = body:FindFirstChild(piece.Limb)
		if not limb or not limb:IsA("BasePart") then
			continue
		end
		local part = Instance.new("Part")
		part.Name = piece.Limb
		part.Color = piece.Color
		part.Material = if piece.Glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		if piece.Round then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		fix(part, limb, piece.Size, piece.Place)
		part.Parent = folder
	end
	folder.Parent = body
end

return Wardrobe
