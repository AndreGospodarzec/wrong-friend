-- Second part, for "Shelf pieces.glb". Run it ONCE in Studio, in Edit mode, after the shop pieces are in
-- the game and this file was imported (it lands in Workspace as "Scene"). Save a version first.
local rgb = Color3.fromRGB
local LOOK = {
	Main = { rgb(235, 70, 150), "SmoothPlastic", 0.03 }, Dark = { rgb(34, 30, 56), "SmoothPlastic", 0 }, Black = { rgb(20, 17, 32), "SmoothPlastic", 0 },
	White = { rgb(240, 236, 248), "SmoothPlastic", 0 }, Gold = { rgb(249, 203, 111), "SmoothPlastic", 0.05 }, Wood = { rgb(125, 87, 72), "SmoothPlastic", 0 },
	Cream = { rgb(226, 200, 172), "SmoothPlastic", 0 }, Bow = { rgb(206, 39, 144), "SmoothPlastic", 0 },
	Cyanlight = { rgb(80, 220, 245), "SmoothPlastic", 0 }, Pinklight = { rgb(255, 85, 205), "SmoothPlastic", 0 },
}
local ORDER = { "RecordsA", "RecordsB", "RecordsC", "Toybox", "Toyblock", "Toycube", "Carton", "Suitcase", "Booth", "Plush" }
-- The size each piece was made in. It stands on its zero point.
local MADE = {
	Records = Vector3.new(1.3, 1.5, 0.7), Toybox = Vector3.new(1.5, 1.4, 0.8), Toyblock = Vector3.one * 0.75, Toycube = Vector3.one * 0.75,
	Carton = Vector3.new(1.7, 1.3, 0.8), Suitcase = Vector3.new(1.52, 1.04, 0.52), Booth = Vector3.new(8, 1.6, 1.7),
}
local scene = assert(workspace:FindFirstChild("Scene"), "Import the file first")
local mall = workspace.Mall
local origin = scene:GetPivot().Position
local pieces = {}
for index, name in ORDER do
	local model = Instance.new("Model")
	model.Name = name
	local zero = origin - Vector3.new((index - 1) * 20, 0, 0)
	for _, part in scene:GetDescendants() do
		local kind = part:IsA("MeshPart") and part.Name:match(`^{name}_(%a+)$`)
		if kind then
			local copy = part:Clone()
			copy:ClearAllChildren()
			copy.Color, copy.Material, copy.Reflectance = LOOK[kind][1], Enum.Material[LOOK[kind][2]], LOOK[kind][3]
			copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery, copy.CastShadow = true, false, false, false, false
			copy.CFrame = CFrame.new(part.Position - zero)
			copy.Parent = model
		end
	end
	assert(#model:GetChildren() > 0, `{name} has no parts`)
	model.WorldPivot = CFrame.new()
	pieces[name] = model
end
pieces.Booth.Booth_Pinklight.Material = Enum.Material.Neon
local count = {}
-- Takes the place of a box: same middle, same size
local function instead(box, name, made)
	local model = pieces[name]:Clone()
	local share = box.Size / made
	local foot = box.CFrame * CFrame.new(0, -box.Size.Y / 2, 0)
	for _, part in model:GetChildren() do
		part.Size *= share
		part.CFrame = foot * CFrame.new(part.Position * share)
		if part.Name:match("_Main$") then
			part.Color = box.Color
		end
	end
	model.WorldPivot = foot
	model.Parent = box.Parent
	count[name] = (count[name] or 0) + 1
	return model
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
local function nearAway(all, place, distance)
	for _, part in all do
		if part.Parent and (part.Position - place).Magnitude < distance then
			part:Destroy()
		end
	end
end

local random = Random.new(7)
for _, box in every(mall.Rooms["Music store"].Decor.Things, { "Records" }) do
	instead(box, ORDER[random:NextInteger(1, 3)], MADE.Records)
	box:Destroy()
end
local toys = mall.Rooms["Toy shop"].Decor.Things
local labels = every(toys, { "Label" })
for _, box in every(toys, { "Toy box" }) do
	instead(box, "Toybox", MADE.Toybox)
	nearAway(labels, box.Position, 0.6)
	box:Destroy()
end
for _, box in every(toys, { "Block" }) do
	instead(box, "Toycube", MADE.Toycube)
	box:Destroy()
end
for _, box in every(toys, { "BigBlock" }) do
	instead(box, "Toyblock", MADE.Toyblock)
	box:Destroy()
end
local lost = mall.Rooms["Lost and found"].Decor.Things
for _, box in every(lost, { "Lost box" }) do
	local new = instead(box, "Carton", MADE.Carton)
	new.Carton_Gold.Color = rgb(232, 206, 150)
	box:Destroy()
end
local straps = every(lost, { "Strap" })
for _, box in every(lost, { "Case" }) do
	instead(box, "Suitcase", MADE.Suitcase)
	nearAway(straps, box.Position, box.Size.X * 0.4)
	box:Destroy()
end
for _, seat in every(mall.Rooms["Food court"].Decor.Things, { "Seat" }) do
	local place = Instance.new("Part") -- the seat floats a little, the new one stands on the floor
	place.Size = Vector3.new(seat.Size.X, 1.55, seat.Size.Z)
	place.CFrame = seat.CFrame * CFrame.new(0, 1.6 - 0.775 - seat.Position.Y, 0)
	place.Color, place.Parent = seat.Color, seat.Parent
	instead(place, "Booth", MADE.Booth)
	place:Destroy()
	seat.Transparency = 1 -- still a block you can bump into
end
-- Softer teddies in place of the first ones
for _, folder in { mall.Rooms, mall.Look } do
	for _, old in folder:GetDescendants() do
		if old:IsA("Model") and old.Name == "Teddy" then
			local new = pieces.Plush:Clone()
			new.Name = "Teddy"
			new.Plush_Main.Color = old.Teddy_Main.Color
			new:ScaleTo(old:GetScale())
			new:PivotTo(old:GetPivot())
			new.Parent = old.Parent
			old:Destroy()
			count.Plush = (count.Plush or 0) + 1
		end
	end
end
-- The guitar in the shop window
for _, part in every(mall.Look.Windows, { "Body", "Hole", "Neck", "Head" }) do
	if part.Position.X > 62 and math.abs(part.Position.Z - 28) < 1 and part.Size.X < 2 then
		part:Destroy()
	end
end
local guitar = mall.Jobs.Guitar.Acoustic:Clone()
guitar:ScaleTo(1)
guitar.Acoustic_Main.Color = rgb(225, 140, 70)
local at = Vector3.new(63.2, 3.08, 28)
guitar:PivotTo(CFrame.lookAt(at, at - Vector3.xAxis))
guitar.Parent = mall.Look.Windows
scene:Destroy()
return game.HttpService:JSONEncode(count)
-- Afterwards the loose shelf things were taken out of their models (544 fewer objects): every child of a
-- model named after a piece, except Drums, Keyboard, Microphone, Amp, Camera, Plant, Bench, Watcher and Coin,
-- was moved to the folder the model was in.
-- The bear on the fountain stand (Look.StandTrim) was also replaced by a Plush, 2.3 studs high, by hand.
