-- Puts the shop pieces in the game. Run it ONCE in Studio, in Edit mode, after "Shop pieces.glb" was
-- imported (it lands in Workspace as "Scene"). Save a version first: that version is the way back.
-- Every piece takes the place of the simple shapes it replaces. Blocks you can bump into stay.
-- After this, import "Shelf pieces.glb" and run "Put the shelf pieces in the game.luau".
local rgb = Color3.fromRGB
local LOOK = {
	Dark = { rgb(34, 30, 56), "SmoothPlastic", 0 }, Black = { rgb(20, 17, 32), "SmoothPlastic", 0 }, Grey = { rgb(112, 108, 140), "SmoothPlastic", 0 },
	White = { rgb(240, 236, 248), "SmoothPlastic", 0 }, Gold = { rgb(249, 203, 111), "Metal", 0.08 }, Silver = { rgb(205, 208, 224), "Metal", 0.05 },
	Wood = { rgb(150, 100, 64), "SmoothPlastic", 0 }, Cream = { rgb(226, 200, 172), "SmoothPlastic", 0 }, Leaf = { rgb(74, 168, 96), "SmoothPlastic", 0 },
	Cyanlight = { rgb(63, 231, 255), "Neon", 0 }, Pinklight = { rgb(255, 69, 196), "Neon", 0 }, Warmlight = { rgb(255, 240, 218), "Neon", 0 }, Redlight = { rgb(255, 60, 70), "Neon", 0 },
	Main = { rgb(235, 70, 150), "SmoothPlastic", 0.04 },
}
local SHADOW = { Drums_Main = true, Amp_Dark = true, Camera_Dark = true, Bench_Wood = true, Plant_Main = true }
local ORDER = { "Guitar", "Acoustic", "Drums", "Amp", "Keyboard", "Microphone", "Camera", "Softbox", "Spotlight", "Reflector", "Teddy", "Robot", "Loco", "Wagon", "Umbrella", "Watcher", "Coin", "Trophy", "Bench", "Plant" }

local scene = assert(workspace:FindFirstChild("Scene"), "Import the file first")
assert(not workspace.Mall.Look:FindFirstChild("Watchers"), "The pieces are already in the game")
local models = game.ReplicatedStorage.Models
local rooms = workspace.Mall.Rooms
local look = workspace.Mall.Look
local origin = scene:GetPivot().Position

-- One clean model of every piece, with its zero point as pivot
local pieces = {}
for index, name in ORDER do
	local model = Instance.new("Model")
	model.Name = name
	local zero = origin - Vector3.new((index - 1) * 20, 0, 0) -- they lie 20 studs apart
	for _, part in scene:GetDescendants() do
		local kind = part:IsA("MeshPart") and part.Name:match(`^{name}_(%a+)$`)
		if kind then
			local copy = part:Clone()
			copy:ClearAllChildren()
			local style = LOOK[kind]
			copy.Color, copy.Material, copy.Reflectance = style[1], Enum.Material[style[2]], style[3]
			copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery = true, false, false, false
			copy.CastShadow = SHADOW[part.Name] == true
			copy.CFrame = CFrame.new(part.Position - zero)
			copy.Parent = model
		end
	end
	assert(#model:GetChildren() > 0, `{name} has no parts`)
	model.WorldPivot = CFrame.new()
	pieces[name] = model
end

local count = {}
local function put(name, at, parent, color, scale)
	local model = pieces[name]:Clone()
	if scale and scale ~= 1 then
		model:ScaleTo(scale)
	end
	if color then
		for _, part in model:GetChildren() do
			if part.Name:match("_Main$") then
				part.Color = color
			end
		end
	end
	model:PivotTo(at)
	model.Parent = parent
	count[name] = (count[name] or 0) + 1
	return model
end
local gone = 0
local function away(part)
	part:Destroy()
	gone += 1
end
local function every(folder, names)
	local result = {}
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") and table.find(names, part.Name) then
			table.insert(result, part)
		end
	end
	return result
end
local function facing(at, direction)
	return CFrame.lookAt(at, at + direction * Vector3.new(1, 0, 1))
end

-- Music store: guitars on the rack, half of them acoustic
local music = rooms["Music store"].Decor.Things
local number = 0
for _, neck in every(music, { "Neck" }) do
	local at = neck.CFrame
	local color
	for _, part in every(music, { "Body", "Hole", "Head" }) do
		local from = part.Position - at.Position
		if math.abs(from.X) < 0.9 and math.abs(from.Z) < 0.9 and math.abs(from.Y) < 3.2 then
			color = if part.Name == "Body" then part.Color else color
			away(part)
		end
	end
	number += 1
	local z = if at.Position.Z < 54 then 51.82 else 56.18
	local acoustic = math.round((at.Position.X - 90.9) / 3.35) % 2 == (if at.Position.Z < 54 then 0 else 1)
	put(if acoustic then "Acoustic" else "Guitar", facing(Vector3.new(at.Position.X, 3.85, z), at.LookVector), music, color)
	away(neck)
end
-- The stage
for _, part in every(music, { "Drum", "Skin", "Cymbal", "CymbalStand", "Mic", "MicStand", "Cone" }) do
	away(part)
end
put("Drums", facing(Vector3.new(106.2, 2, 34), -Vector3.xAxis), music, rgb(124, 80, 213))
put("Microphone", facing(Vector3.new(101, 2, 34), Vector3.xAxis), music, rgb(255, 85, 205))
put("Keyboard", facing(Vector3.new(103.6, 2, 28.4), Vector3.xAxis), music, rgb(255, 205, 80))
for index, speaker in every(music, { "Speaker" }) do
	speaker.Transparency = 1 -- still a block you can bump into
	put("Amp", facing(Vector3.new(speaker.Position.X, 2, speaker.Position.Z), -Vector3.xAxis), music, if index == 1 then rgb(255, 85, 205) else rgb(80, 200, 235))
end
-- The guitar you tune
local tune = workspace.Mall.Jobs.Guitar
for _, part in every(tune, { "Body", "Neck", "Hole", "Head", "String" }) do
	assert(part ~= tune.PrimaryPart, "That part is needed")
	away(part)
end
put("Acoustic", facing(Vector3.new(109.55, 1.85, 10), -Vector3.xAxis) * CFrame.Angles(math.rad(6), 0, 0), tune, rgb(225, 140, 70), 1.3)

-- Photo studio
local photo = rooms["Photo studio"].Decor.Things
for index, camera in every(photo, { "Camera" }) do
	put("Camera", facing(Vector3.new(camera.Position.X, 0, camera.Position.Z), Vector3.zAxis), photo, ({ rgb(255, 85, 205), rgb(80, 200, 235), rgb(255, 205, 80) })[index])
end
for _, part in every(photo, { "Camera", "Top", "Lens", "Glass", "Flash", "Tripod" }) do
	away(part)
end
local stands = every(photo, { "SoftboxStand" })
for _, box in every(photo, { "Softbox" }) do
	table.sort(stands, function(a, b)
		return (a.Position - box.Position).Magnitude < (b.Position - box.Position).Magnitude
	end)
	local foot = stands[1].Position * Vector3.new(1, 0, 1)
	local direction = -box.CFrame.LookVector
	for _, glow in every(photo, { "SoftboxGlow" }) do
		if (glow.Position - box.Position).Magnitude < 1 then
			direction = glow.Position - box.Position
		end
	end
	put("Softbox", facing(foot, direction), photo, rgb(150, 95, 255))
end
for _, part in every(photo, { "Softbox", "SoftboxGlow", "SoftboxStand" }) do
	away(part)
end
for _, spot in every(photo, { "Spotlight" }) do
	for _, glow in every(photo, { "SpotGlow" }) do
		if (glow.Position - spot.Position).Magnitude < 1.5 then
			local lamp = put("Spotlight", facing(Vector3.new(spot.Position.X, 13.86, spot.Position.Z), glow.Position - spot.Position), glow.Parent, glow.Color)
			lamp.Spotlight_Main.Material = Enum.Material.Neon
			for _, light in glow:GetChildren() do
				light.Parent = lamp.Spotlight_Main
			end
			away(glow)
			break
		end
	end
	away(spot)
end
for _, disc in every(photo, { "Reflector" }) do
	put("Reflector", CFrame.new(disc.Position) * CFrame.Angles(math.rad(10), 0, math.rad(8)), disc.Parent, disc.Color)
	away(disc)
end

-- Teddies and robots, wherever they sit. The very big ones stay as they are.
local function inside(at, part, k, high)
	local from = at:PointToObjectSpace(part.Position)
	return math.abs(from.X) < 0.62 * k and math.abs(from.Z) < 0.62 * k and from.Y > -0.1 and from.Y < high * k
end
for _, folder in { rooms["Toy shop"].Decor, rooms["Lost and found"].Decor, look.Windows } do
	local soft = every(folder, { "Teddy", "Snout", "Eye", "Nose" })
	for _, snout in every(folder, { "Snout" }) do
		local k = snout.Size.X / 0.29
		if k < 2.3 and k ~= 0 and (snout.Position - Vector3.new(-104.73, 9.09, -21)).Magnitude > 1 then
			local at = snout.CFrame * CFrame.new(0, -1.04 * k, 0.29 * k)
			local color
			for _, part in soft do
				if part.Parent and inside(at, part, k, 1.7) then
					color = if part.Name == "Teddy" then part.Color else color
					away(part)
				end
			end
			put("Teddy", at, folder:FindFirstChild("Things") or folder, color, k)
		end
	end
end
local toys = rooms["Toy shop"].Decor.Things
local tin = every(toys, { "Robot", "Arm", "Leg", "Eyes" })
for _, body in every(toys, { "Robot" }) do
	if body.Parent and math.abs(body.Size.X - 0.72) < 0.01 then
		local at = body.CFrame * CFrame.new(0, -0.64, 0)
		local color = body.Color
		for _, part in tin do
			if part.Parent and inside(at, part, 1, 1.6) then
				away(part)
			end
		end
		put("Robot", at, toys, color, 0.85)
	end
end
-- The train keeps its four cars, because they are moved by name
for index = 0, 3 do
	local car = toys.Train[`Car{index}`]
	local home = car:GetPivot()
	local color = car.Body.Color
	for _, part in car:GetChildren() do
		away(part)
	end
	local new = put(if index == 0 then "Loco" else "Wagon", home * CFrame.new(0, -0.08, 0) * CFrame.Angles(0, if index == 0 then math.pi else 0, 0), nil, color)
	for _, part in new:GetChildren() do
		part.Parent = car
	end
	car.PrimaryPart = nil
	car.WorldPivot = home
end

-- Umbrellas in Lost and found
local lost = rooms["Lost and found"].Decor.Things
for _, cover in every(lost, { "Cover" }) do
	put("Umbrella", cover.CFrame, lost, cover.Color, 0.87)
	away(cover)
end
for _, stick in every(lost, { "Stick" }) do
	away(stick)
end

-- Big plants in pots, all over the mall
for _, pot in every(rooms, { "Pot" }) do
	if pot.Size.Y > 2.2 then
		for _, leaf in every(pot.Parent, { "Leaf" }) do
			if ((leaf.Position - pot.Position) * Vector3.new(1, 0, 1)).Magnitude < 1.6 then
				away(leaf)
			end
		end
		put("Plant", CFrame.new(pot.Position.X, 0.1, pot.Position.Z) * CFrame.Angles(0, pot.Position.X, 0), pot.Parent, pot.Color, 0.95)
		away(pot)
	end
end
-- Benches: you still sit against the same blocks, but they are invisible now
local benches = Instance.new("Folder")
benches.Name = "Benches"
benches.Parent = look
for _, seat in every(workspace.Mall.Furniture, { "Seat" }) do
	seat.Transparency = 1
	put("Bench", CFrame.new(seat.Position * Vector3.new(1, 0, 1)) * seat.CFrame.Rotation, benches)
end
for _, leg in every(workspace.Mall.Furniture, { "SeatLeg" }) do
	leg.Transparency = 1
end

-- Four security cameras with the Copycat's ears, high on the pillars
local watchers = Instance.new("Folder")
watchers.Name = "Watchers"
watchers.Parent = look
for _, spot in { Vector3.new(60, 10.4, -14), Vector3.new(-60, 10.4, 14), Vector3.new(-17, 10.4, -60), Vector3.new(17, 10.4, 60) } do
	local out = if math.abs(spot.X) > math.abs(spot.Z) then Vector3.new(math.sign(spot.X), 0, 0) else Vector3.new(0, 0, math.sign(spot.Z))
	local hit = workspace:Raycast(spot - out * 25, out * 20)
	assert(hit and hit.Instance.Name == "Pillar", `No pillar at {spot}`)
	put("Watcher", facing(hit.Position, hit.Normal), watchers, nil, 1.5)
end
-- A turning mask coin over each information stand
local coins = Instance.new("Folder")
coins.Name = "MaskCoins"
coins.Parent = look
for _, head in every(look.KioskTrim, { "Head" }) do
	put("Coin", CFrame.new(head.Position.X, 14.2, head.Position.Z), coins, nil, 1.5)
end
-- For the big moments, shown by each player's own screen
for id, name in { reward_coin = "Coin", winner_trophy = "Trophy" } do
	local model = pieces[name]:Clone()
	model.Name = id
	model.Parent = models
end
scene:Destroy()
return game.HttpService:JSONEncode(count) .. ` removed {gone}`
