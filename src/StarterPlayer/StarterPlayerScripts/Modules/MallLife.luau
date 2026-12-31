--!strict
-- MallLife: everything in the mall that moves or makes a sound but isn't part of the game itself.
-- It runs on each player's own screen and only touches decoration, so it can't change a round.
-- There are no pretend shoppers on purpose: players would mistake them for each other.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local roundState = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RoundState")
local JobSounds = require(script.Parent.JobScreen.JobSounds)
local Options = require(script.Parent.Options)
local ShopDoors = require(script.Parent.ShopDoors)

local NEAR = 100 -- in studs. Decoration farther away than this stands still, to spare phones.
local DARK = Color3.fromRGB(24, 20, 48)

-- All from Roblox's own library (Pro Sound Effects and APM), free to use inside Roblox.
-- Quiet on purpose: you must still hear footsteps.
type Loop = { id: number, volume: number, at: Vector3?, reach: number? }
local LOOPS: { [string]: Loop } = {
	Crowd = { id = 9112787272, volume = 0.6 },
	Fountain = { id = 9120557693, volume = 0.25, at = Vector3.new(0, 4, 0), reach = 60 },
	Birds = { id = 9112831284, volume = 0.3, at = Vector3.new(-17, 8, 88), reach = 60 },
	Arcade = { id = 9112816246, volume = 0.22, at = Vector3.new(-66, 6, -88), reach = 60 },
	Music = { id = 1837102300, volume = 0.22, at = Vector3.new(106, 6, 34), reach = 65 },
}
local NIGHT: Loop = { id = 9125898973, volume = 0.3 }

local MallLife = {}

local random = Random.new()
local isDark = false

local function near(place: Vector3, distance: number?): boolean
	return (workspace.CurrentCamera.CFrame.Position - place).Magnitude < (distance or NEAR)
end

local function makeLoop(name: string, loop: Loop, group: SoundGroup, holder: Instance): Sound
	local parent: Instance = SoundService
	if loop.at then
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Transparency = 1
		part.Size = Vector3.one
		part.Position = loop.at
		part.Parent = holder
		parent = part
	end
	local sound = Instance.new("Sound")
	sound.Name = `Mall{name}`
	sound.SoundId = `rbxassetid://{loop.id}`
	sound.Volume = loop.volume
	sound.Looped = true
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 12
	sound.RollOffMaxDistance = loop.reach or 1000
	sound.SoundGroup = group
	sound.Parent = parent
	sound:Play()
	return sound
end

-- The mask over the fountain drifts up and down and slowly looks round.
local function moveMask(mask: Model): (number) -> ()
	local home = mask:GetPivot()
	return function(now)
		mask:PivotTo(home * CFrame.new(0, math.sin(now * 0.8) * 0.7, 0) * CFrame.Angles(0, now * 0.25, math.sin(now * 0.5) * 0.06))
	end
end

-- The mask coins over the information stands turn.
local function moveCoins(folder: Instance): (number) -> ()
	local coins: { { model: Model, home: CFrame } } = {}
	for _, coin in folder:GetChildren() do
		if coin:IsA("Model") then
			table.insert(coins, { model = coin, home = coin:GetPivot() })
		end
	end
	return function(now)
		for _, coin in coins do
			if near(coin.home.Position) then
				coin.model:PivotTo(coin.home * CFrame.new(0, math.sin(now * 1.3) * 0.18, 0) * CFrame.Angles(0, now * 0.9, 0))
			end
		end
	end
end

-- The toy train drives a loop on its shelf under the ceiling of the toy shop.
local function moveTrain(train: Instance): (number) -> ()
	local left, right, back, front, height = -14, 58, -105, -71, 12.5
	local wide, deep = right - left, front - back
	local round = 2 * (wide + deep)
	local cars = {}
	for index = 0, 3 do
		local car = train:FindFirstChild(`Car{index}`)
		if car then
			table.insert(cars, car :: Model)
		end
	end
	local function placeAt(way: number): CFrame
		way %= round
		if way < wide then
			return CFrame.new(left + way, height, front)
		elseif way < wide + deep then
			return CFrame.new(right, height, front - (way - wide)) * CFrame.Angles(0, math.pi / 2, 0)
		elseif way < 2 * wide + deep then
			return CFrame.new(right - (way - wide - deep), height, back) * CFrame.Angles(0, math.pi, 0)
		end
		return CFrame.new(left, height, back + (way - 2 * wide - deep)) * CFrame.Angles(0, -math.pi / 2, 0)
	end
	return function(now)
		if not isDark and near(Vector3.new(22, height, -88)) then
			for index, car in cars do
				car:PivotTo(placeAt(now * 7 - (index - 1) * 2.8))
			end
		end
	end
end

-- A small cleaning robot that circles the fountain. Everyone sees it in the same place.
local function makeRobot(holder: Instance): (number) -> ()
	local robot = Instance.new("Model")
	robot.Name = "CleaningRobot"
	local function piece(name: string, diameter: number, height: number, y: number, color: Color3, material: Enum.Material)
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = Enum.PartType.Cylinder
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Size = Vector3.new(height, diameter, diameter)
		part.CFrame = CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2)
		part.Color, part.Material = color, material
		part.Parent = robot
	end
	piece("Brush", 2.3, 0.14, 0.12, Color3.fromRGB(80, 230, 255), Enum.Material.Neon)
	piece("Body", 2.1, 0.45, 0.4, Color3.fromRGB(240, 236, 250), Enum.Material.SmoothPlastic)
	piece("Top", 1.1, 0.2, 0.7, DARK, Enum.Material.SmoothPlastic)
	robot.WorldPivot = CFrame.new()
	robot.Parent = holder
	return function(now)
		if near(Vector3.zero) then
			local angle = now * 0.11 + math.sin(now * 0.2) * 0.3
			local radius = 21.5 + math.sin(now * 0.9) * 0.6
			robot:PivotTo(CFrame.new(math.cos(angle) * radius, 0.1, math.sin(angle) * radius) * CFrame.Angles(0, -angle, 0))
		end
	end
end

local function moveEqualizer(things: Instance): (number) -> ()
	local bars: { { part: BasePart, foot: Vector3, seed: number } } = {}
	for _, part in things:GetChildren() do
		if part.Name == "Equalizer" and part:IsA("BasePart") then
			table.insert(bars, { part = part, foot = part.Position - Vector3.new(0, part.Size.Y / 2, 0), seed = #bars * 1.7 })
		end
	end
	return function(now)
		if isDark or not near(Vector3.new(106, 5, 34)) then
			return
		end
		for _, bar in bars do
			local height = 1 + math.abs(math.sin(now * 3.1 + bar.seed) + math.sin(now * 5.3 + bar.seed * 2.3)) * 2.6
			bar.part.Size = Vector3.new(bar.part.Size.X, height, bar.part.Size.Z)
			bar.part.Position = bar.foot + Vector3.new(0, height / 2, 0)
		end
	end
end

-- The little squares on the arcade screens jump about.
local function movePixels(things: Instance): (number) -> ()
	local pixels: { { part: BasePart, home: CFrame } } = {}
	for _, part in things:GetChildren() do
		if part.Name == "Pixel" and part:IsA("BasePart") then
			table.insert(pixels, { part = part, home = part.CFrame })
		end
	end
	return function()
		if #pixels > 0 and not isDark and near(Vector3.new(-66, 6, -88)) then
			for _ = 1, 3 do
				local pixel = pixels[random:NextInteger(1, #pixels)]
				pixel.part.CFrame = pixel.home * CFrame.new(random:NextNumber(-0.35, 0.35), random:NextNumber(-0.3, 0.3), 0)
			end
		end
	end
end

-- A market stand and its name disappear while the camera is at it, so they never block your view.
-- The names show only until everyone has picked. After that they would cover the shop signs.
local function clearStands(trim: Instance, stands: Instance): () -> ()
	local parts: { BasePart } = {}
	for _, part in trim:GetChildren() do
		if part:IsA("BasePart") and part.Position.Y > 3 then
			table.insert(parts, part)
		end
	end
	return function()
		local eye = workspace.CurrentCamera.CFrame.Position
		local phase = roundState:GetAttribute("Phase")
		local named = phase == "Waiting" or phase == "Lobby" or phase == "Roles" or phase == "Fountain"
		for _, part in parts do
			local goal = if near(part.Position, 9) or (eye.Y > part.Position.Y and near(part.Position, 14)) then 1 else 0
			if part.LocalTransparencyModifier ~= goal then
				part.LocalTransparencyModifier = goal
			end
		end
		for _, stand in stands:GetChildren() do
			local label = stand:FindFirstChild("Label")
			if label and stand:IsA("BasePart") then
				(label :: BillboardGui).Enabled = named and not near(stand.Position + Vector3.new(0, 7, 0), 16)
			end
		end
	end
end

-- Now and then a flat shadow walks past an upstairs window. Nobody can get up there.
local function shadowWalk(panes: { BasePart }, holder: Instance)
	local pane = panes[random:NextInteger(1, #panes)]
	local shadow = Instance.new("Model")
	shadow.Name = "WindowShadow"
	local parts: { BasePart } = {}
	local function piece(size: Vector3, y: number, round: boolean)
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Size, part.Color, part.Material, part.Transparency = size, DARK, Enum.Material.SmoothPlastic, 1
		part.CFrame = CFrame.new(0, y, 0)
		if round then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.Parent = shadow
		table.insert(parts, part)
	end
	piece(Vector3.new(1.3, 1.5, 0.08), 1, true)
	piece(Vector3.new(2.2, 2.8, 0.08), -1.2, true)
	piece(Vector3.new(1.7, 1.4, 0.08), -2.1, false)
	shadow.WorldPivot = CFrame.new()
	shadow.Parent = holder
	local side = if random:NextNumber() < 0.5 then -1 else 1
	local seconds = random:NextNumber(5, 8)
	local passed = 0
	while passed < seconds do
		passed += RunService.Heartbeat:Wait()
		local share = passed / seconds
		shadow:PivotTo(pane.CFrame * CFrame.new(side * (share * 2 - 1) * 4.2, math.abs(math.sin(passed * 5)) * 0.12, -0.17))
		local seen = math.clamp(math.min(share, 1 - share) * 8, 0, 1)
		for _, part in parts do
			part.Transparency = 1 - seen * 0.75
		end
	end
	shadow:Destroy()
end

-- Lights out: every lamp and neon line goes off, shop by shop, and comes back afterwards.
local function lightSwitch(mall: Instance): (boolean) -> ()
	type Group = { lights: { Light }, neon: { BasePart }, sparks: { ParticleEmitter } }
	local groups: { Group } = {}
	local function collect(folder: Instance)
		local group: Group = { lights = {}, neon = {}, sparks = {} }
		for _, thing in folder:GetDescendants() do
			if thing:IsA("Light") then
				table.insert(group.lights, thing)
			elseif thing:IsA("BasePart") and thing.Material == Enum.Material.Neon then
				table.insert(group.neon, thing)
			elseif thing:IsA("ParticleEmitter") then
				table.insert(group.sparks, thing)
			end
		end
		table.insert(groups, group)
	end
	local run = 0
	return function(on: boolean)
		run += 1
		local mine = run
		if #groups == 0 then
			collect(mall:WaitForChild("Look"))
			for _, room in mall:WaitForChild("Rooms"):GetChildren() do
				local decor = room:FindFirstChild("Decor")
				if decor then
					collect(decor)
				end
			end
		end
		for _, group in groups do
			if run ~= mine then
				return
			end
			for _, light in group.lights do
				light.Enabled = on
			end
			for _, part in group.neon do
				part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
			for _, spark in group.sparks do
				spark.Enabled = on
			end
			task.wait(0.06)
		end
	end
end

function MallLife.Start()
	task.spawn(function()
		if not game:IsLoaded() then
			game.Loaded:Wait() -- before this, half of the lamps don't exist on this screen yet
		end
		local mall = workspace:WaitForChild("Mall")
		-- The mall arrives in pieces on a slow device. Start once nothing new has come for a second.
		local count, startedAt = -1, os.clock()
		while count ~= #mall:GetDescendants() and os.clock() - startedAt < 20 do
			count = #mall:GetDescendants()
			task.wait(1)
		end
		local look = mall:WaitForChild("Look")
		local rooms = mall:WaitForChild("Rooms")
		local holder = Instance.new("Folder")
		holder.Name = "MallLife"
		holder.Parent = workspace

		local function things(room: string): Instance
			return rooms:WaitForChild(room):WaitForChild("Decor"):WaitForChild("Things")
		end
		local mask = moveMask(look:WaitForChild("Mask"):WaitForChild("FloatingMask") :: Model)
		local coins = moveCoins(look:WaitForChild("MaskCoins"))
		local train = moveTrain(things("Toy shop"):WaitForChild("Train"))
		local robot = makeRobot(holder)
		local equalizer = moveEqualizer(things("Music store"))
		local pixels = movePixels(things("Arcade"))
		local stands = clearStands(look:WaitForChild("StandTrim"), mall:WaitForChild("Stands"))
		local doors = ShopDoors.make(look:WaitForChild("SlidingDoors"))
		local switch = lightSwitch(mall)
		local panes: { BasePart } = {}
		for _, part in look:WaitForChild("Upstairs"):GetChildren() do
			if part.Name == "Pane" then
				table.insert(panes, part :: BasePart)
			end
		end

		local day = Instance.new("SoundGroup")
		day.Name = "MallDay"
		day.Parent = Options.MusicGroup
		local night = Instance.new("SoundGroup")
		night.Name = "MallNight"
		night.Volume = 0
		night.Parent = Options.MusicGroup
		for name, loop in LOOPS do
			makeLoop(name, loop, day, holder)
		end
		makeLoop("Night", NIGHT, night, holder)

		local lastPhase: string? = nil
		local function onPhase()
			local phase = roundState:GetAttribute("Phase")
			local dark = phase == "LightsOut" or roundState:GetAttribute("PowerCut") == true
			if phase ~= lastPhase and (phase == "Fountain" or phase == "Main") then
				-- The three notes of a shop announcement
				for index, step in { 7, 4, 0 } do
					task.delay((index - 1) * 0.28, JobSounds.note, step, 0.3)
				end
			end
			lastPhase = phase
			if dark ~= isDark then
				isDark = dark
				TweenService:Create(day, TweenInfo.new(0.6), { Volume = if dark then 0 else 1 }):Play()
				TweenService:Create(night, TweenInfo.new(1.5), { Volume = if dark then 1 else 0 }):Play()
				task.spawn(switch, not dark)
			end
		end
		roundState:GetAttributeChangedSignal("Phase"):Connect(onPhase)
		roundState:GetAttributeChangedSignal("PowerCut"):Connect(onPhase)
		onPhase()

		local waited = 0
		RunService.RenderStepped:Connect(function(elapsed)
			local now = workspace:GetServerTimeNow() % 100000 -- the same on every screen
			mask(now)
			coins(now)
			train(now)
			robot(now)
			doors(elapsed, isDark)
			waited += elapsed
			if waited >= 0.08 then -- these don't need to be smooth
				waited = 0
				equalizer(now)
				pixels(now)
				stands()
			end
		end)
		while #panes > 0 do
			task.wait(random:NextNumber(3, 8))
			if near(Vector3.new(0, 10, 0), 80) and not isDark then
				task.spawn(shadowWalk, panes, holder)
			end
		end
	end)
end

return MallLife
