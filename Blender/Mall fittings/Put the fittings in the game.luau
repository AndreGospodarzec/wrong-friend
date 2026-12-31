-- For "Mall fittings.glb". Run it ONCE in Studio, in Edit mode, after the file was imported (it lands in
-- Workspace as "Scene"). Save a version first. Old solid blocks stay and only become invisible, so walking
-- stays the same. A dark solid "Core" inside every big piece keeps people from seeing through it.
local rgb = Color3.fromRGB
local LOOK = {
	Main = { rgb(235, 70, 150) }, Dark = { rgb(34, 30, 56) }, Black = { rgb(20, 17, 32) }, Grey = { rgb(112, 108, 140) }, White = { rgb(240, 236, 248) },
	Gold = { rgb(249, 203, 111), 0.08 }, Silver = { rgb(190, 194, 214), 0.05 }, Wood = { rgb(125, 87, 72) }, Cream = { rgb(226, 200, 172) },
	Leaf = { rgb(74, 168, 96) }, Leafdark = { rgb(48, 128, 76) }, Orange = { rgb(255, 140, 60) }, Purple = { rgb(98, 76, 190) }, Teal = { rgb(44, 150, 184) },
	Pink = { rgb(226, 60, 160) }, Frost = { rgb(196, 214, 240), 0.35 }, Glass = { rgb(150, 200, 235), 0.1 },
	Cyanlight = { rgb(80, 230, 255), 0, "Neon" }, Pinklight = { rgb(255, 85, 205), 0, "Neon" }, Warmlight = { rgb(255, 240, 218), 0, "Neon" },
	Redlight = { rgb(255, 60, 70), 0, "Neon" }, Mainlight = { rgb(255, 205, 80), 0, "Neon" },
}
local ORDER = { "Portal", "Leaf", "Exitdoor", "Badgearcade", "Badgetoys", "Badgemusic", "Badgephoto", "Badgefood", "Badgegarden", "Badgeservice", "Badgelost",
	"Snacks", "Drinks", "Stand", "Claw", "Boba", "Till", "Vanity", "Photobooth", "Headphones", "Wedge", "Locker", "Cone", "Fusebox", "Mopbucket", "Tree", "Flower", "Gardenbench", "Bin" }
local SHADOW = { Snacks_Main = true, Drinks_Main = true, Stand_Dark = true, Claw_Main = true, Boba_Main = true, Boba_Dark = true, Photobooth_Main = true, Tree_Leaf = true, Gardenbench_Wood = true }
local SHOPS = { -- the light of every shop
	Arcade = { "Badgearcade", rgb(255, 85, 205) }, ["Toy shop"] = { "Badgetoys", rgb(255, 205, 80) }, ["Music store"] = { "Badgemusic", rgb(40, 190, 255) },
	["Photo studio"] = { "Badgephoto", rgb(255, 120, 220) }, ["Food court"] = { "Badgefood", rgb(255, 150, 70) }, Garden = { "Badgegarden", rgb(120, 230, 140) },
	["Service hall"] = { "Badgeservice", rgb(255, 220, 80) }, ["Lost and found"] = { "Badgelost", rgb(80, 230, 255) },
}
local scene = assert(workspace:FindFirstChild("Scene"), "Import the file first")
local mall, look = workspace.Mall, workspace.Mall.Look
local origin = scene:GetPivot().Position
local pieces, count = {}, {}
for index, name in ORDER do
	local zero = origin - Vector3.new((index - 1) * 20, 0, 0)
	pieces[name] = {}
	for _, part in scene:GetDescendants() do
		local kind = part:IsA("MeshPart") and part.Name:match(`^{name}_(%a+)$`)
		if kind then
			local copy = part:Clone()
			copy:ClearAllChildren()
			local color = LOOK[kind]
			copy.Color, copy.Reflectance, copy.Material = color[1], color[2] or 0, Enum.Material[color[3] or "SmoothPlastic"]
			copy.Transparency = if kind == "Glass" then 0.72 else 0
			copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery, copy.CastShadow = true, false, false, false, SHADOW[part.Name] == true
			copy.CFrame = CFrame.new(part.Position - zero)
			table.insert(pieces[name], copy)
		end
	end
	assert(#pieces[name] > 0, `{name} has no parts`)
end
-- Puts a piece down. Its front looks where the CFrame looks.
local function put(name, at, parent, colors, scale)
	scale = scale or 1
	local made = {}
	for _, part in ipairs(pieces[name]) do
		local new = part:Clone()
		new.Size *= scale
		new.CFrame = at * CFrame.new(part.Position * scale)
		local kind = part.Name:match("_(%a+)$")
		if colors and colors[kind] then
			new.Color = colors[kind]
		end
		new.Parent = parent
		made[kind] = new
	end
	count[name] = (count[name] or 0) + 1
	return made
end
local function facing(x, y, z, dx, dz)
	return CFrame.lookAlong(Vector3.new(x, y, z), Vector3.new(dx, 0, dz))
end
local function every(folder, ...)
	local names, result = { ... }, {}
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") and table.find(names, part.Name) then
			table.insert(result, part)
		end
	end
	return result
end
local function clear(folder, ...)
	for _, part in every(folder, ...) do
		part:Destroy()
	end
end
local function core(at, size, parent)
	local part = Instance.new("Part")
	part.Name, part.Anchored, part.Size, part.CFrame = "Core", true, size, at
	part.Color, part.Material, part.CastShadow, part.CanTouch = LOOK.Dark[1], Enum.Material.SmoothPlastic, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end
local function things(room)
	return mall.Rooms[room].Decor.Things
end

-- 1. Cores: nobody looks through the arcade rows, the fountain or the speakers any more
for _, row in mall.Rooms.Arcade:GetChildren() do
	if row.Name == "Machines" then
		core(row.CFrame, Vector3.new(1.5, 9.6, row.Size.Z - 0.4), things("Arcade"))
	end
end
local column = core(CFrame.new(0, 5.6, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(10.4, 2.4, 2.4), look.FountainTrim)
column.Shape, column.Color = Enum.PartType.Cylinder, rgb(200, 192, 220)
for _, speaker in every(things("Music store"), "Speaker") do
	core(speaker.CFrame, Vector3.new(1.9, 4.4, 1.5), speaker.Parent)
end

-- 2. Shop doors
local doors = Instance.new("Folder")
doors.Name = "SlidingDoors"
doors.Parent = look
local centers = {}
for _, room in mall.Rooms:GetChildren() do
	centers[room.Name] = room.FloorColor
end
local function roomAt(place)
	for name, floor in centers do
		local offset = place - floor.Position
		if math.abs(offset.X) <= floor.Size.X / 2 and math.abs(offset.Z) <= floor.Size.Z / 2 then
			return name
		end
	end
	return nil
end
for _, plate in every(look.Doors, "Threshold") do
	local middle = Vector3.new(plate.Position.X, 0.1, plate.Position.Z)
	local out = if plate.Size.X > plate.Size.Z then Vector3.zAxis else Vector3.xAxis
	if roomAt(middle + out * 4) and not roomAt(middle - out * 4) then
		out = -out -- the front looks at the hall
	end
	local room = roomAt(middle - out * 4)
	local other = roomAt(middle + out * 4)
	local at = CFrame.lookAlong(middle, out)
	local light = { Mainlight = SHOPS[room][2] }
	put("Portal", at, look.Doors, light)
	local door = Instance.new("Model")
	door.Name = `{room} door`
	for side = -1, 1, 2 do
		local half = Instance.new("Model")
		half.Name = if side < 0 then "Left" else "Right"
		put("Leaf", at * CFrame.new(side * 2.5, 0, 0) * CFrame.Angles(0, if side < 0 then math.pi else 0, 0), half, light)
		half.Parent = door
	end
	door.WorldPivot = at
	door.Parent = doors
	if not other then
		put(SHOPS[room][1], CFrame.lookAlong(middle + out * 1.02 + Vector3.yAxis * 12.35, out), look.Doors, light)
	end
end
clear(look.Doors, "Jamb", "Glow", "Threshold")
for _, z in { -45, -29 } do
	put("Badgefood", facing(63.98, 8.6, z, -1, 0), look.Doors, { Mainlight = SHOPS["Food court"][2] }, 0.66)
end

-- 3. Exits: the old door stays behind the new one, because the script lights it up
look.ExitTrim:ClearAllChildren()
for _, exit in mall.Exits:GetChildren() do
	local door = exit.Door
	local out = if door.Position.Z < 0 then 1 else -1
	put("Exitdoor", facing(door.Position.X, 0.05, door.Position.Z + out * 0.2, 0, out), look.ExitTrim)
	door.Color, door.Material = rgb(44, 58, 122), Enum.Material.SmoothPlastic
end

-- 4. Vending machines
local shown = every(look.Greenery, "VendingScreen", "Slot", "Row", "Can")
for _, box in every(mall.Furniture, "Vending machine") do
	for _, part in shown do
		if part.Parent and (part.Position - box.Position).Magnitude < 4 and math.abs(box.CFrame:PointToObjectSpace(part.Position).X) < 1.6 then
			part:Destroy()
		end
	end
	local pink = box.Color.R > box.Color.G
	put(if pink then "Snacks" else "Drinks", box.CFrame * CFrame.new(0, -3.6, 0), look.Greenery, {
		Main = if pink then rgb(196, 52, 150) else rgb(38, 132, 168), Warmlight = rgb(196, 190, 214), Mainlight = rgb(255, 205, 80) })
	core(box.CFrame * CFrame.new(0, 0, 0.45), Vector3.new(3, 6.7, 1.1), look.Greenery)
	box.Transparency = 1
end

-- 5. Information stands
clear(look.KioskTrim, "ScreenFrame", "Plinth", "CrownGlow", "Crown", "Head")
for _, box in every(mall.Fountain, "Kiosk") do
	put("Stand", CFrame.new(box.Position.X, 0.05, box.Position.Z), look.KioskTrim)
	core(CFrame.new(box.Position), Vector3.new(7, 9.2, 7), look.KioskTrim)
	box.Transparency = 1
	for _, part in every(look.KioskTrim, "Screen", "Info") do
		local offset = part.Position - box.Position
		if offset.Magnitude < 12 then
			local out = (offset * Vector3.new(1, 0, 1)).Unit
			local across = Vector3.new(math.abs(out.Z), 0, math.abs(out.X))
			local depth = Vector3.new(math.abs(out.X), 0, math.abs(out.Z))
			if part.Name == "Screen" then
				part.Size = across * 5.7 + Vector3.yAxis * 5.3 + depth * 0.12
				part.Position = Vector3.new(box.Position.X, 6.15, box.Position.Z) + out * 3.86
			else
				part.Size = across * 5.2 + Vector3.yAxis * 1.6 + depth * 0.05
				part.Position = Vector3.new(box.Position.X, 11.35, box.Position.Z) + out * 2.89
			end
		end
	end
end

-- 6. Hall bins
clear(look.Greenery, "BinRing")
for _, bin in every(mall.Furniture, "Bin") do
	local to = -(bin.Position * Vector3.new(1, 0, 1)).Unit
	put("Bin", CFrame.lookAlong(Vector3.new(bin.Position.X, 0.05, bin.Position.Z), to), look.Greenery, { Main = rgb(86, 70, 160) }, 0.9)
	bin.Transparency = 1
end

-- 7. Arcade
local arcade = things("Arcade")
for index, base in every(arcade, "ClawBase") do
	put("Claw", facing(base.Position.X, 0.1, base.Position.Z, 0, 1), arcade, { Main = if index == 1 then rgb(206, 48, 152) else rgb(44, 140, 184), Mainlight = if index == 1 then rgb(255, 205, 80) else rgb(255, 120, 220) })
end
clear(arcade, "ClawBase", "ClawGlass", "ClawTop", "Claw", "Prize")

-- 8. Food court
local food = things("Food court")
local bar = mall.Rooms["Food court"].Kiosk
put("Boba", CFrame.new(bar.Position.X, 0.1, bar.Position.Z), food, { Main = rgb(112, 74, 200) })
core(bar.CFrame, Vector3.new(12.4, 9.4, 0.42), food)
bar.Transparency = 1
clear(food, "Awning", "Hatch", "HatchShelf")
for _, part in every(food, "Cup", "Band", "Lid", "Straw", "Cream", "Cherry") do
	local offset = part.Position - bar.Position
	if math.abs(offset.X) < 7 and math.abs(offset.Z) < 4 then
		part.Position += Vector3.new(0, 0.05, if offset.Z > 0 then -0.95 else 0.95)
	end
end
for _, till in every(food, "Till") do
	put("Till", facing(107.8, 4.18, till.Position.Z, -1, 0), food)
end
clear(food, "Till", "TillScreen")

-- 9. Photo studio
local photo = things("Photo studio")
clear(photo, "Mirror", "MirrorFrame", "MirrorShelf", "Pot", "Bulb")
put("Vanity", facing(60.5, 0.1, 66.3, 0, 1), photo)
local booth = facing(55.6, 0.1, 110, 0, -1)
put("Photobooth", booth, photo, { Main = rgb(124, 72, 200) })
local block = core(booth * CFrame.new(0, 4.3, 0), Vector3.new(6.6, 8.6, 3.6), photo)
block.Name, block.Transparency = "Collider", 1
local sign = core(booth * CFrame.new(0, 8.05, -1.83), Vector3.new(5.6, 0.8, 0.05), photo)
sign.Name, sign.CanCollide, sign.CanQuery = "BoothSign", false, false
local gui = Instance.new("SurfaceGui")
gui.Face, gui.SizingMode, gui.PixelsPerStud, gui.LightInfluence, gui.MaxDistance = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50, 0, 120
local label = Instance.new("TextLabel")
label.Size, label.BackgroundTransparency, label.Text, label.TextColor3 = UDim2.fromScale(1, 1), 1, "PHOTO STRIPS", rgb(255, 120, 220)
label.FontFace, label.TextScaled = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic), true
label.Parent = gui
gui.Parent = sign

-- 10. Music store
local music = things("Music store")
for _, post in every(music, "Post") do
	local color
	for _, ear in every(music, "Ear") do
		if math.abs(ear.Position.Z - post.Position.Z) < 1.2 then
			color = ear.Color
		end
	end
	put("Headphones", facing(66.45, 6.35, post.Position.Z, 1, 0), music, { Main = color })
end
clear(music, "Ear", "Band")
for index, old in every(music, "Monitor") do
	put("Wedge", facing(99.2, 2, old.Position.Z, -1, 0), music, { Mainlight = if index == 1 then rgb(255, 85, 205) else rgb(80, 230, 255) })
end
clear(music, "Monitor", "MonitorCone")

-- 11. Service hall
local service = things("Service hall")
for _, old in every(service, "Locker") do
	put("Locker", old.CFrame * CFrame.new(0, -3, 0), service, { Main = old.Color })
end
for _, old in every(service, "FuseBox") do
	put("Fusebox", old.CFrame * CFrame.new(0, -1.8, 0), service)
end
for _, old in every(service, "Cone") do
	if old.Size.X > 1.6 and old.Size.Y < 0.3 then
		put("Cone", CFrame.new(old.Position.X, 0.1, old.Position.Z), service)
	end
end
put("Mopbucket", facing(-69.6, 0.1, 76, -1, 0), service, { Gold = rgb(255, 200, 70) })
clear(service, "Locker", "LockerSlot", "LockerGrip", "FuseBox", "FuseLight", "Cone", "Bucket", "MopHead", "MopStick")

-- 12. Garden
local garden = things("Garden")
for index, trunk in every(garden, "Trunk") do
	put("Tree", CFrame.new(trunk.Position.X, 0.1, trunk.Position.Z) * CFrame.Angles(0, index * 1.9, 0), garden)
	trunk.Transparency = 1
end
for index, old in every(garden, "Flower") do
	put("Flower", CFrame.new(old.Position.X, 0.08, old.Position.Z) * CFrame.Angles(0, index, 0), garden, { Main = old.Color }, 0.95 + (index % 4) * 0.12)
end
clear(garden, "Leaves", "Flower", "Stalk", "BenchArm", "BenchBack")
local bench = mall.Rooms.Garden.Bench
put("Gardenbench", CFrame.new(bench.Position.X, 0.1, bench.Position.Z), garden)
bench.Transparency = 1

-- 13. The last block toys and boxes get the models that are already in the game
local MADE = { -- middle and size, from "Parts.luau" and "Parts 2.luau" of the shop pieces
	Plush = {
		Main = { Vector3.new(0, 0.785, -0.075), Vector3.new(1.1367, 1.57, 0.89) }, Cream = { Vector3.new(0, 0.795, -0.2725), Vector3.new(0.7631, 1.43, 0.5031) },
		Black = { Vector3.new(0, 1.1588, -0.3771), Vector3.new(0.396, 0.2025, 0.1553) }, Bow = { Vector3.new(-0.0097, 0.8, -0.3929), Vector3.new(0.4482, 0.1617, 0.1108) },
	},
	Robot = {
		Main = { Vector3.new(0, 0.75, -0.015), Vector3.new(0.7, 1.5, 0.51) }, Black = { Vector3.new(0, 1.29, -0.225), Vector3.new(0.48, 0.28, 0.06) },
		White = { Vector3.new(0, 0.74, -0.235), Vector3.new(0.42, 0.3, 0.05) }, Silver = { Vector3.new(0.0013, 0.935, -0.0377), Vector3.new(1.1839, 1.57, 0.3155) },
		Cyanlight = { Vector3.new(0, 1.0559, -0.265), Vector3.new(0.37, 0.6318, 0.03) }, Gold = { Vector3.new(0, 0.86, 0.0275), Vector3.new(1.1789, 1.04, 0.5651) },
		Redlight = { Vector3.new(0.0404, 1.2725, -0.1166), Vector3.new(0.1792, 1.065, 0.3268) }, Pinklight = { Vector3.new(-0.1, 0.78, -0.265), Vector3.new(0.06, 0.08, 0.03) },
	},
}
local toys, lost = things("Toy shop"), things("Lost and found")
local function again(name, at, scale, parent, color)
	for kind, made in MADE[name] do
		local new = toys:FindFirstChild(`{name}_{kind}`, true):Clone()
		new.Size, new.CFrame = made[2] * scale, at * CFrame.new(made[1] * scale)
		if kind == "Main" and color then
			new.Color = color
		end
		new.Parent = parent
	end
	count[name] = (count[name] or 0) + 1
end
local function turn(degrees)
	return CFrame.Angles(0, math.rad(degrees), 0)
end
clear(toys, "Teddy", "Eye", "Nose", "Snout")
again("Plush", CFrame.new(59, 0.1, -107.5) * turn(145), 4.8, toys, rgb(196, 140, 86))
clear(lost, "Teddy", "Eye", "Nose", "Snout", "Robot", "Arm", "Leg", "Chest", "Eyes", "Antenna")
again("Plush", CFrame.new(-105.2, 7.4, -21) * turn(-90), 1.6, lost, rgb(120, 170, 220))
again("Robot", CFrame.new(-110, 0.1, 8) * turn(-90), 2.4, lost, rgb(130, 150, 176))
local bits = every(look.Windows, "Robot", "Arm", "Leg", "Chest", "Eyes", "Antenna", "Tip")
for _, old in bits do
	if old.Name == "Robot" and old.Size.X > 1.1 and old.Parent then
		local middle = old.Position
		again("Robot", CFrame.new(middle.X, 1.6, middle.Z) * old.CFrame.Rotation, if old.Size.X > 1.3 then 1.9 else 1.65, look.Windows, old.Color)
		for _, bit in bits do
			if bit.Parent and (bit.Position - middle).Magnitude < 2.6 then
				bit:Destroy()
			end
		end
	end
end
-- Every part of a door remembers where it belongs when the door is closed
for _, part in doors:GetDescendants() do
	if part:IsA("BasePart") then
		part:SetAttribute("Home", part.CFrame)
	end
end
scene:Destroy()
return game.HttpService:JSONEncode(count)
