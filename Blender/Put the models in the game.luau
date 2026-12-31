-- Puts the finished 3D models in the game. Run it ONCE in Studio, in Edit mode, after the eight
-- .glb files were imported (they land in Workspace as "Scene", so rename each one). Save a version first.
-- Nothing changes for walking: the old simple parts stay as invisible walls.
local rgb = Color3.fromRGB
-- colour, material, shine; by the last word of each part's name
local LOOK = {
	Black = { rgb(29, 29, 41), "SmoothPlastic", 0.08 }, Cabinet = { rgb(60, 48, 101), "SmoothPlastic", 0 },
	Buttons = { rgb(255, 206, 80), "Neon", 0 }, Edgelight = { rgb(255, 89, 206), "Neon", 0 }, Screenlight = { rgb(63, 231, 255), "Neon", 0 },
	Cyanlight = { rgb(63, 231, 255), "Neon", 0 }, Pinklight = { rgb(255, 69, 196), "Neon", 0 }, Gem = { rgb(255, 63, 179), "Neon", 0 }, Tear = { rgb(89, 211, 255), "Neon", 0 },
	Face = { rgb(13, 10, 22), "SmoothPlastic", 0 }, Dark = { rgb(29, 25, 48), "SmoothPlastic", 0 }, Maskdark = { rgb(13, 10, 22), "SmoothPlastic", 0 },
	Gold = { rgb(249, 203, 111), "Metal", 0.08 }, Goldseam = { rgb(249, 203, 111), "Metal", 0.08 },
	Porcelain = { rgb(231, 235, 243), "SmoothPlastic", 0.08 }, Plastic = { rgb(231, 232, 241), "SmoothPlastic", 0.08 }, Maskmarble = { rgb(239, 237, 246), "SmoothPlastic", 0.08 },
	Darkmarble = { rgb(60, 53, 89), "SmoothPlastic", 0.08 }, Lightmarble = { rgb(206, 200, 221), "SmoothPlastic", 0.08 },
	Tag = { rgb(249, 221, 173), "SmoothPlastic", 0 }, Bow = { rgb(206, 39, 144), "SmoothPlastic", 0 }, Bronze = { rgb(150, 110, 215), "SmoothPlastic", 0.12 },
}
local SHELL = { ["Copycat mask"] = rgb(239, 237, 243), ["Neon grin"] = rgb(47, 39, 69) }
-- Where the middle of each model is, seen from its own zero point (from Blender)
local MIDDLE = {
	["Copycat mask"] = Vector3.new(0, 0, 0.185), ["Cracked porcelain"] = Vector3.new(0, -0.035, 0.1485), ["Golden smile"] = Vector3.new(0, 0.152, 0.178), ["Neon grin"] = Vector3.new(0, 0.0645, 0.265),
	["Arcade machine"] = Vector3.new(0, 4.9865, -1.4155), Statue = Vector3.new(0, 3.935, 0), Fountain = Vector3.new(0, 6.225, 0), ["Shop mannequin"] = Vector3.new(0, 2.6185, 0.1975),
}
local HEAD = Vector3.new(1.159, 1.182, 1.161)
-- Middle (feet at 0) and size of the limbs the models were made for
local LIMBS = {
	Head = { Vector3.new(0, 4.586, 0), HEAD }, UpperTorso = { Vector3.new(0, 3.2, 0), Vector3.new(1.943, 1.698, 1.004) }, LowerTorso = { Vector3.new(0, 2.2, 0), Vector3.new(1.991, 0.401, 1.004) },
	UpperArm = { Vector3.new(1.5, 3.369, 0), Vector3.new(1.001, 1.242, 1.002) }, LowerArm = { Vector3.new(1.5, 2.776, 0), Vector3.new(1.001, 1.118, 1.002) }, Hand = { Vector3.new(1.5, 2.15, 0), Vector3.new(0.984, 0.316, 1.028) },
	UpperLeg = { Vector3.new(0.5, 1.579, 0), Vector3.new(0.993, 1.363, 0.973) }, LowerLeg = { Vector3.new(0.5, 0.799, 0), Vector3.new(0.993, 1.301, 0.973) }, Foot = { Vector3.new(0.5, 0.15, 0), Vector3.new(1.009, 0.312, 1.001) },
}

-- Everything is checked before anything changes.
local found = {}
for name in MIDDLE do
	found[name] = assert(workspace:FindFirstChild(name), `"{name}" isn't in Workspace yet`)
end
assert(not game.ReplicatedStorage:FindFirstChild("Models"), "The models are already in the game")

-- Copies an imported model with its zero point back in place, coloured and ready.
local function ready(name)
	local source = found[name]
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	local parts = {}
	for _, part in source:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
			low, high = low:Min(part.Position - part.Size / 2), high:Max(part.Position + part.Size / 2)
		end
	end
	local shift = MIDDLE[name] - (low + high) / 2
	local result = Instance.new("Model")
	result.Name = name
	for _, part in parts do
		local copy = part:Clone()
		copy:ClearAllChildren()
		local kind = copy.Name:match("([^_]+)$")
		local look = LOOK[kind] or { SHELL[name], "SmoothPlastic", 0.08 }
		copy.Color, copy.Material, copy.Reflectance = look[1], Enum.Material[look[2]], look[3]
		copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery = true, false, false, false
		copy.Position += shift
		copy.Parent = result
	end
	result.WorldPivot = CFrame.new()
	return result
end

-- Things players wear
local models = Instance.new("Folder")
models.Name = "Models"
for name, itemId in { ["Copycat mask"] = "white_mask", ["Golden smile"] = "golden_smile", ["Neon grin"] = "neon_grin", ["Cracked porcelain"] = "cracked_porcelain", ["Shop mannequin"] = "shop_mannequin" } do
	local model = ready(name)
	model.Name = itemId
	for _, part in model:GetChildren() do
		local limb = if itemId == "shop_mannequin" then part.Name:match("^([^_]+)_") else "Head"
		local side, kind = limb:match("^(Left)(.+)$")
		if not side then
			side, kind = limb:match("^(Right)(.+)$")
		end
		local spot = LIMBS[kind or limb]
		local middle = if itemId == "shop_mannequin" then spot[1] * Vector3.new(if side == "Left" then -1 else 1, 1, 1) else Vector3.new(0, 0, 0.72)
		part:SetAttribute("Limb", limb)
		part:SetAttribute("Share", part.Size / spot[2])
		part:SetAttribute("Place", (part.Position - middle) / spot[2])
	end
	model.Parent = models
end
models.Parent = game.ReplicatedStorage

-- Fountain
local mall = workspace.Mall
for _, name in { "Basin", "Column" } do
	mall.Fountain[name].Transparency = 1
end
for _, part in mall.Look.FountainTrim:GetChildren() do
	if not table.find({ "Water", "WaterGlow", "BowlWater", "Beam" }, part.Name) then
		part:Destroy()
	end
end
ready("Fountain").Parent = mall.Look.FountainTrim -- its lights go off with the others there

-- The mask that floats above it keeps its model, so it still moves
local floating = mall.Look.Mask.FloatingMask
local home = floating:GetPivot()
for _, part in floating:GetChildren() do
	if part:IsA("BasePart") then
		part:Destroy()
	end
end
local big = ready("Copycat mask")
big:ScaleTo(4.7)
big:PivotTo(CFrame.new(0, 27, 0))
for _, part in big:GetChildren() do
	part.Parent = floating
end
floating.WorldPivot = home

-- Arcade machines, each where an old one was
local arcade = mall.Rooms.Arcade
local things = arcade.Decor.Things
local machine, count = ready("Arcade machine"), 0
for _, sign in things:GetChildren() do
	if sign.Name ~= "Marquee" then
		continue
	end
	for _, block in arcade:GetChildren() do
		local spot = block.Name == "Machines" and block.CFrame:PointToObjectSpace(sign.Position)
		if spot and math.abs(spot.X) < 4 and math.abs(spot.Z) < block.Size.Z / 2 + 3 then
			count += 1
			local side = math.sign(spot.X)
			local new = machine:Clone()
			local at = (block.CFrame * CFrame.new(side * 0.05, -5, spot.Z)).Position
			new:PivotTo(CFrame.lookAt(at, at + block.CFrame.RightVector * side))
			for _, part in new:GetChildren() do
				if part.Name:find("Edge") then
					part.Color = sign.Color
				elseif part.Name:find("Screen") then
					part.Color = Color3.fromHSV(count * 0.37 % 1, 0.55, 1)
				end
			end
			new.Parent = things
			break
		end
	end
end
for _, block in arcade:GetChildren() do
	if block.Name == "Machines" then
		block.Transparency = 1
	end
end
for _, part in things:GetChildren() do
	if table.find({ "Marquee", "Screen", "Front", "Deck", "Knob", "Pixel", "Cap" }, part.Name) then
		part:Destroy()
	end
end

-- Statue on the street, with a simple wall around its foot
local statue = ready("Statue")
statue:PivotTo(CFrame.new(-17, 0, 144) * CFrame.Angles(0, math.rad(130), 0))
local foot = Instance.new("Part")
foot.Name, foot.Shape, foot.Size = "Foot", Enum.PartType.Cylinder, Vector3.new(8, 6.6, 6.6)
foot.CFrame = CFrame.new(-17, 4, 144) * CFrame.Angles(0, 0, math.rad(90))
foot.Transparency, foot.Anchored, foot.CastShadow = 1, true, false
foot.Parent = statue
statue.Parent = mall.Outside.Street

for _, source in found do
	source:Destroy()
end
print(`Done: 5 things to wear, the fountain, the floating mask, {count} arcade machines and the statue`)
