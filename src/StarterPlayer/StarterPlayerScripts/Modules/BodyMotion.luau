--!strict
-- BodyMotion: how everyone in the mall moves. It lies on top of Roblox's walk: leaning into a run,
-- breathing, looking at people nearby, small habits while standing, creeping in the dark, and whole
-- poses such as working, thinking, cheering or catching.
-- The joints are moved here in code, so no animation has to be uploaded.
--
-- Every body moves by the same rules, and a pose shows only what everyone may see anyway.
-- That's why studying has no pose: it would tell the others who the Copycat is.
-- The server names a pose in the body's attribute "Pose". Nothing here changes the game itself.
--
-- With Server Authority, joints can only be moved inside the simulation, which may run a step again.
-- So plan() decides once per picture how far to turn each joint, and apply() only writes it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local roundState = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RoundState")

local FAR = 130 -- studs from the camera. Farther away nobody sees the difference.
local LOOK_DISTANCE = 14 -- studs, how near someone must be to be looked at
local JOINTS = { "Waist", "Neck", "LeftShoulder", "RightShoulder", "LeftElbow", "RightElbow" }

type Turn = { number } -- degrees: x (forward or back), y (turn), z (sideways)
type Pose = { [string]: Turn }
type Maker = (time: number) -> Pose

local sin = math.sin

-- Shoulder x lifts the arm forward, elbow x bends it. A negative waist or neck leans forward.
-- For the right arm +z is away from the body, for the left arm -z.
local POSES: { [string]: Maker } = {
	Work = function(t) -- both hands on the machine
		return {
			Waist = { -9, sin(t * 1.7) * 4, 0 }, Neck = { -13, sin(t * 1.1) * 7, 0 },
			RightShoulder = { 48 + sin(t * 8) * 6, 0, -5 }, RightElbow = { 38 + sin(t * 8 + 1) * 10, 0, 0 },
			LeftShoulder = { 48 + sin(t * 6.3 + 2) * 6, 0, 5 }, LeftElbow = { 38 + sin(t * 6.3 + 3) * 10, 0, 0 },
		}
	end,
	WorkGuitar = function(t) -- one hand on the neck, the other strums
		return {
			Waist = { -4, 10, sin(t * 2.4) * 3 }, Neck = { -16, 14 + sin(t * 1.2) * 5, sin(t * 4.8) * 3 },
			RightShoulder = { 26 + sin(t * 9.6) * 9, 0, -12 }, RightElbow = { 72 + sin(t * 9.6) * 12, 0, 0 },
			LeftShoulder = { 58, 0, -22 + sin(t * 1.6) * 7 }, LeftElbow = { 74, 0, 0 },
		}
	end,
	WorkFoodOrder = function(t) -- both hands stack things on the plate in turn
		local right, left = math.max(0, sin(t * 4)), math.max(0, -sin(t * 4))
		return {
			Waist = { -11, sin(t * 4) * 9, 0 }, Neck = { -15, sin(t * 4) * 8, 0 },
			RightShoulder = { 40 + right * 30, 0, -4 - right * 12 }, RightElbow = { 62 - right * 34, 0, 0 },
			LeftShoulder = { 40 + left * 30, 0, 4 + left * 12 }, LeftElbow = { 62 - left * 34, 0, 0 },
		}
	end,
	WorkLostClothes = function(t) -- shakes out a shirt and folds it
		local fold = 0.5 + 0.5 * sin(t * 2.6)
		return {
			Waist = { -10 - fold * 7, sin(t * 1.3) * 5, 0 }, Neck = { -18, sin(t * 1.3) * 6, 0 },
			RightShoulder = { 46 + fold * 22, 0, 16 - fold * 32 }, RightElbow = { 34 + sin(t * 10.4) * 5, 0, 0 },
			LeftShoulder = { 46 + fold * 22, 0, -16 + fold * 32 }, LeftElbow = { 34 - sin(t * 10.4) * 5, 0, 0 },
		}
	end,
	Think = function(t) -- a hand at the chin, the other arm under it
		return {
			Waist = { 2, sin(t * 0.9) * 5, 0 }, Neck = { -6 + sin(t * 1.3) * 3, sin(t * 0.7) * 12, 6 },
			RightShoulder = { 42, 0, -16 }, RightElbow = { 118 + sin(t * 3) * 4, 0, 0 },
			LeftShoulder = { 22, 34, 0 }, LeftElbow = { 82, 0, 0 },
		}
	end,
	Hide = function(t) -- hands over the face while a look changes
		return {
			Waist = { -12, 0, sin(t * 21) * 1.5 }, Neck = { -20, sin(t * 17) * 4, 0 },
			RightShoulder = { 92, 62, -15 }, RightElbow = { 58, 0, 0 },
			LeftShoulder = { 92, -62, 15 }, LeftElbow = { 58, 0, 0 },
		}
	end,
	Catch = function(t) -- arms spread wide beside the raised mask
		local shiver = sin(t * 30) * 2
		return {
			Waist = { -14, 0, 0 }, Neck = { 9, 0, sin(t * 5) * 7 },
			RightShoulder = { 98 + shiver, 0, 38 }, RightElbow = { 42, 0, 0 },
			LeftShoulder = { 98 - shiver, 0, -38 }, LeftElbow = { 42, 0, 0 },
		}
	end,
	Flee = function(t) -- the red shadow: low, arms swept back
		local swing = sin(t * 14) * 5
		return {
			Waist = { -27, 0, 0 }, Neck = { 20, 0, 0 },
			RightShoulder = { -52 + swing, 0, 13 }, RightElbow = { 9, 0, 0 },
			LeftShoulder = { -52 - swing, 0, -13 }, LeftElbow = { 9, 0, 0 },
		}
	end,
	Caught = function(t) -- thrown back, then the strength goes
		local back = math.max(0, 1 - t / 0.55)
		return {
			Waist = { 26 * back - 24 * (1 - back), 0, 0 }, Neck = { 18 * back - 30 * (1 - back), 0, 0 },
			RightShoulder = { 70 * back, 0, 50 * back + 4 }, RightElbow = { 25 * back + 4, 0, 0 },
			LeftShoulder = { 70 * back, 0, -50 * back - 4 }, LeftElbow = { 25 * back + 4, 0, 0 },
		}
	end,
	Win = function(t) -- two fists in the air, pumping in turn
		local beat = sin(t * 9)
		return {
			Waist = { 5, beat * 7, beat * 4 }, Neck = { 12, -beat * 7, 0 },
			RightShoulder = { 158 + beat * 14, 0, 14 }, RightElbow = { 34 - beat * 24, 0, 0 },
			LeftShoulder = { 158 - beat * 14, 0, -14 }, LeftElbow = { 34 + beat * 24, 0, 0 },
		}
	end,
	WinHold = function(t) -- the cup held up high in both hands, swaying
		local beat = sin(t * 4.5)
		return {
			Waist = { 8, beat * 14, beat * 5 }, Neck = { 22, beat * 6, 0 },
			RightShoulder = { 164 + math.abs(beat) * 6, 0, -9 }, RightElbow = { 14 + math.abs(beat) * 10, 0, 0 },
			LeftShoulder = { 164 + math.abs(beat) * 6, 0, 9 }, LeftElbow = { 14 + math.abs(beat) * 10, 0, 0 },
		}
	end,
	LoseFace = function(t) -- a hand over the eyes, the other arm hangs
		return {
			Waist = { -13 + sin(t * 1.2) * 2, 6, 0 }, Neck = { -24, sin(t * 2.6) * 11, 5 },
			RightShoulder = { 92, 66, -15 }, RightElbow = { 58 + sin(t * 1.2) * 3, 0, 0 },
			LeftShoulder = { 8, 0, 3 }, LeftElbow = { 10, 0, 0 },
		}
	end,
	Lose = function(t) -- hanging arms, a slow shake of the head
		return {
			Waist = { -19 + sin(t * 1.4) * 2, 0, 0 }, Neck = { -25, sin(t * 2.2) * 15, 0 },
			RightShoulder = { 14 + sin(t * 1.4) * 4, 0, -2 }, RightElbow = { 6, 0, 0 },
			LeftShoulder = { 14 + sin(t * 1.4) * 4, 0, 2 }, LeftElbow = { 6, 0, 0 },
		}
	end,
}
-- These end when the body walks off or dances. The others go on while it runs.
local STANDING = { Work = true, WorkGuitar = true, WorkFoodOrder = true, WorkLostClothes = true, Think = true, Win = true, WinHold = true, Lose = true, LoseFace = true }

-- Small habits of someone who stands still. Everyone has all of them, at moments of their own.
-- They only move the joints they name, and fade in and out by themselves.
local HABIT_EVERY, HABIT_TIME = 8, 3 -- seconds
local HABITS: { Maker } = {
	function(t) -- a look over one shoulder, then over the other
		local side = sin(t / HABIT_TIME * 2 * math.pi)
		return { Waist = { 0, side * 24, 0 }, Neck = { 2, side * 48, 0 } }
	end,
	function(t) -- a look at the watch
		return { Waist = { -3, 5, 0 }, Neck = { -24, 16, 0 }, LeftShoulder = { 44, 0, 22 }, LeftElbow = { 96 + sin(t * 7) * 3, 0, 0 } }
	end,
	function(t) -- a hand scratches the back of the head
		return { Neck = { -9, -8, -7 }, RightShoulder = { 142, 0, 16 }, RightElbow = { 112 + sin(t * 15) * 9, 0, 0 } }
	end,
	function(t) -- a good stretch
		return {
			Waist = { 9, sin(t * 2) * 7, 0 }, Neck = { 14, 0, 0 },
			RightShoulder = { 168, 0, 8 }, RightElbow = { 22, 0, 0 }, LeftShoulder = { 168, 0, -8 }, LeftElbow = { 22, 0, 0 },
		}
	end,
	function(t) -- hands on the hips, a slow look round
		return {
			Neck = { 3, sin(t * 2.1) * 30, 0 },
			RightShoulder = { -14, 0, 42 }, RightElbow = { 82, 0, 0 }, LeftShoulder = { -14, 0, -42 }, LeftElbow = { 82, 0, 0 },
		}
	end,
}
-- Creeping in the dark: bent low, hands in front, the head turns quickly from side to side
local function creep(t: number): Pose
	local glance = math.clamp(sin(t * 1.5) * 2.2, -1, 1) * 34
	return {
		Waist = { -15, glance * 0.25, 0 }, Neck = { 9, glance, 0 },
		RightShoulder = { 34 + sin(t * 3.1) * 4, 0, -6 }, RightElbow = { 58, 0, 0 },
		LeftShoulder = { 26 + sin(t * 2.7 + 1) * 4, 0, 6 }, LeftElbow = { 70, 0, 0 },
	}
end

type Mover = {
	body: Model,
	root: BasePart,
	humanoid: Humanoid,
	joints: { [string]: any },
	written: { [string]: CFrame }, -- what we set last, to tell it from a new value of Roblox's animation
	base: { [string]: CFrame },
	offset: number, -- so that not everyone breathes at the same moment
	run: number, -- 0 standing to 1 running, smoothed
	turn: number,
	heading: number,
	look: Vector2, -- degrees
	lookGoal: Vector2,
	landing: number,
	wasInAir: boolean,
	calm: number, -- 1 while an emote plays, which must look like itself
	isEmoting: boolean,
	pose: string?,
	poseAt: number,
	weight: number,
	fear: number, -- 0 in the light to 1 in the dark, smoothed
	strength: number, -- how much of the targets is used
	station: string?, -- the job it stands at
	cup: Model?,
	cupAt: number,
	swing: number, -- degrees between the legs
	turns: { [string]: CFrame }, -- the plan for each joint
	targets: { [string]: CFrame }, -- the pose for each joint, if there is one
}

local BodyMotion = {}

local movers: { [Instance]: Mover } = {}
local isDark = false

local function toCFrame(turn: Turn): CFrame
	return CFrame.Angles(math.rad(turn[1]), math.rad(turn[2]), math.rad(turn[3]))
end

-- Roblox replaces the joints when a look changes, so they are looked up again when one is gone.
local function findJoints(mover: Mover)
	table.clear(mover.joints)
	table.clear(mover.written)
	table.clear(mover.base)
	for _, joint in mover.body:GetDescendants() do
		if (joint:IsA("AnimationConstraint") or joint:IsA("Motor6D")) and (table.find(JOINTS, joint.Name) or joint.Name == "LeftHip" or joint.Name == "RightHip") then
			mover.joints[joint.Name] = joint
		end
	end
end

local function wantedPose(mover: Mover): string?
	local body = mover.body
	local named = body:GetAttribute("Pose")
	if named == "Caught" then
		return "Caught"
	elseif body:FindFirstChild("CatchGlow") then
		return "Catch"
	elseif body:FindFirstChild("ShadowEffect") then
		return "Flee"
	elseif body:FindFirstChild("ChangeEffect") then
		return "Hide"
	end
	if type(named) ~= "string" then
		return nil
	end
	local second = mover.offset % 2 >= 1 -- half of the people cheer and mourn in another way
	if named == "Work" and mover.station and POSES["Work" .. mover.station] then
		return "Work" .. mover.station
	elseif named == "Win" then
		return if second then "WinHold" else "Win"
	elseif named == "Lose" then
		return if second then "LoseFace" else "Lose"
	end
	return if POSES[named] then named else nil
end

-- The winners' cup floats over their hands at the Reveal. Only this screen makes it.
local function carryCup(mover: Mover, clock: number)
	local wins = mover.body:GetAttribute("Pose") == "Win" and mover.root.Parent ~= nil
	local head = mover.body:FindFirstChild("Head") :: BasePart?
	if not wins or not head then
		if mover.cup then
			mover.cup:Destroy()
			mover.cup = nil
		end
		return
	end
	local cup = mover.cup
	if not cup then
		local models = ReplicatedStorage:FindFirstChild("Models")
		local source = models and models:FindFirstChild("winner_trophy")
		if not source then
			return
		end
		cup = source:Clone() :: Model
		cup:ScaleTo(0.6)
		cup.Parent = workspace
		mover.cup = cup
		mover.cupAt = clock
	end
	local age = clock - mover.cupAt
	local rise = 1 - math.exp(-age * 5)
	local flat = mover.root.CFrame.Rotation
	;(cup :: Model):PivotTo(CFrame.new(head.Position + Vector3.new(0, 0.6 + rise * 1.1 + sin(age * 4.5) * 0.12, 0)) * flat * CFrame.Angles(0, (1 - rise) * 9 + sin(age * 1.6) * 0.5, 0))
end

-- A few times a second: whom to look at, and whether an emote plays.
local function lookAround()
	local mall = workspace:FindFirstChild("Mall")
	local jobs = mall and mall:FindFirstChild("Jobs")
	for _, mover in movers do
		mover.station = nil
		if jobs and mover.body:GetAttribute("Pose") == "Work" then
			local nearest = 16
			for _, station in jobs:GetChildren() do
				local distance = (station:GetPivot().Position - mover.root.Position).Magnitude
				if distance < nearest then
					mover.station, nearest = station.Name, distance
				end
			end
		end
		local best, bestDistance = nil, LOOK_DISTANCE
		for _, other in movers do
			local distance = (other.root.Position - mover.root.Position).Magnitude
			if other ~= mover and distance < bestDistance then
				best, bestDistance = other, distance
			end
		end
		local goal = Vector2.zero
		if best then
			local there = mover.root.CFrame:PointToObjectSpace(best.root.Position)
			local side = math.deg(math.atan2(-there.X, -there.Z))
			if math.abs(side) < 100 and bestDistance > 1 then
				goal = Vector2.new(math.clamp(side, -48, 48), math.clamp(math.deg(math.atan2(there.Y, bestDistance)), -20, 20))
			end
		end
		mover.lookGoal = goal
		mover.isEmoting = false
		local animator = mover.humanoid:FindFirstChildOfClass("Animator")
		for _, track in if animator then animator:GetPlayingAnimationTracks() else {} do
			if track.Priority == Enum.AnimationPriority.Action then
				mover.isEmoting = true
			end
		end
	end
end

local function ease(elapsed: number, speed: number): number
	return 1 - math.exp(-elapsed * speed)
end

local function plan(mover: Mover, clock: number, elapsed: number)
	local waist = mover.joints.Waist
	if not waist or not waist:IsDescendantOf(mover.body) then
		findJoints(mover)
		if not mover.joints.Waist then
			return
		end
	end

	-- How it moves
	local velocity = mover.root.AssemblyLinearVelocity
	local speed = (velocity * Vector3.new(1, 0, 1)).Magnitude
	mover.run += (math.clamp(speed / 16, 0, 1.2) - mover.run) * ease(elapsed, 9)
	local forward = mover.root.CFrame.LookVector
	local heading = math.atan2(-forward.X, -forward.Z)
	local turned = (heading - mover.heading + math.pi) % (2 * math.pi) - math.pi
	mover.heading = heading
	mover.turn += (math.clamp(turned / math.max(elapsed, 1 / 240), -7, 7) - mover.turn) * ease(elapsed, 7)
	local inAir = mover.humanoid.FloorMaterial == Enum.Material.Air
	if mover.wasInAir and not inAir then
		mover.landing = 1
	end
	mover.wasInAir = inAir
	mover.landing *= 1 - ease(elapsed, 9)
	mover.look = mover.look:Lerp(mover.lookGoal * (1 - 0.6 * math.min(mover.run, 1)), ease(elapsed, 5))
	mover.calm += ((if mover.isEmoting then 1 else 0) - mover.calm) * ease(elapsed, 8)

	-- Which pose, and how strongly
	local wanted = wantedPose(mover)
	if wanted and STANDING[wanted] and (mover.run > 0.25 or mover.isEmoting) then
		wanted = nil
	end
	if wanted and wanted ~= mover.pose then
		mover.pose, mover.poseAt = wanted, clock
		mover.weight = math.min(mover.weight, 0.35)
	end
	mover.weight += ((if wanted then 1 else 0) - mover.weight) * ease(elapsed, if wanted == "Caught" then 22 else 11)
	if not wanted and mover.weight < 0.01 then
		mover.pose, mover.weight = nil, 0
	end
	local pose: Pose? = if mover.pose then POSES[mover.pose](clock - mover.poseAt) else nil
	mover.strength = mover.weight

	local t = clock + mover.offset
	mover.fear += ((if isDark then 1 else 0) - mover.fear) * ease(elapsed, 3)
	if not pose and mover.calm < 0.3 then
		local still = math.clamp(1 - mover.run * 4, 0, 1)
		if mover.fear > 0.02 then
			-- running stays running, but bent and careful
			pose = creep(t)
			mover.strength = mover.fear * (0.4 + 0.45 * still)
		elseif still > 0 then
			local turn = math.floor(t / HABIT_EVERY)
			local passed = t - turn * HABIT_EVERY
			if passed < HABIT_TIME then
				local pick = (turn * 7919 + math.floor(mover.offset * 50) * 104729) % 1009
				pose = HABITS[pick % #HABITS + 1](passed)
				mover.strength = still * (1 - mover.calm) * math.clamp(math.min(passed, HABIT_TIME - passed) * 2.2, 0, 1)
			end
		end
	end

	local run, own = math.min(mover.run, 1), 1 - mover.calm
	local still = 1 - run
	local breath = sin(t * 1.9)
	local shift = sin(t * 0.43) * still -- slowly from one leg to the other
	local layer: Pose = {
		Waist = {
			-8 * run + breath * 1.3 * still - 15 * mover.landing + (if inAir then 5 else 0),
			mover.swing * 0.1 * run + mover.look.X * 0.18 + shift * 3,
			mover.turn * 2.2 * run + shift * 1.6,
		},
		Neck = {
			5 * run - breath * 0.8 * still + mover.look.Y + 6 * mover.landing,
			mover.look.X * 0.75 - mover.swing * 0.08 * run,
			-mover.turn * 1.2 * run - shift * 1.2,
		},
		RightShoulder = { mover.swing * 0.12 * run + breath * 1.2 * still, 0, 2 + breath * 0.9 * still + 9 * mover.landing + (if inAir then 14 else 0) },
		LeftShoulder = { -mover.swing * 0.12 * run + breath * 1.2 * still, 0, -2 - breath * 0.9 * still - 9 * mover.landing - (if inAir then 14 else 0) },
		RightElbow = { 26 * run + 5 * still, 0, 0 },
		LeftElbow = { 26 * run + 5 * still, 0, 0 },
	}

	table.clear(mover.targets)
	for _, name in JOINTS do
		local turn = layer[name]
		mover.turns[name] = toCFrame({ turn[1] * own, turn[2] * own, turn[3] * own })
		if pose and pose[name] then
			mover.targets[name] = toCFrame(pose[name])
		end
	end
end

local function apply(mover: Mover)
	local animator = mover.humanoid:FindFirstChildOfClass("Animator")
	if not animator or animator.EvaluationThrottled then
		return
	end
	-- The legs of Roblox's walk give the beat, so the upper body never falls out of step.
	local left, right = mover.joints.LeftHip, mover.joints.RightHip
	if left and right then
		mover.swing = math.deg((left.Transform:ToEulerAnglesXYZ()) - (right.Transform:ToEulerAnglesXYZ()))
	end
	for _, name in JOINTS do
		local joint, turn = mover.joints[name], mover.turns[name]
		if not joint or not turn then
			continue
		end
		-- Without a playing animation Roblox leaves the joint as we set it. Then we start from the
		-- old value, or the turns would add up.
		local current: CFrame = joint.Transform
		if mover.written[name] and current:FuzzyEq(mover.written[name], 1e-4) then
			current = mover.base[name]
		else
			mover.base[name] = current
		end
		local result = current * turn
		local target = mover.targets[name]
		if target then
			result = result:Lerp(target, mover.strength)
		end
		mover.written[name] = result
		joint.Transform = result
	end
end

local function add(body: Instance)
	local root = body:WaitForChild("HumanoidRootPart", 30)
	local humanoid = body:WaitForChild("Humanoid", 30)
	if not root or not humanoid or not body.Parent then
		return
	end
	local number = 0
	for index = 1, #body.Name do
		number = (number * 31 + string.byte(body.Name, index)) % 1000
	end
	movers[body] = {
		body = body :: Model, root = root :: BasePart, humanoid = humanoid :: Humanoid,
		joints = {}, written = {}, base = {}, offset = number / 50,
		run = 0, turn = 0, heading = 0, look = Vector2.zero, lookGoal = Vector2.zero,
		landing = 0, wasInAir = false, calm = 0, isEmoting = false,
		pose = nil, poseAt = 0, weight = 0, fear = 0, strength = 0, station = nil, cup = nil, cupAt = 0, swing = 0, turns = {}, targets = {},
	}
end

function BodyMotion.Start()
	local bodies = workspace:WaitForChild("Bodies")
	bodies.ChildAdded:Connect(add)
	bodies.ChildRemoved:Connect(function(body)
		local mover = movers[body]
		if mover and mover.cup then
			mover.cup:Destroy()
		end
		movers[body] = nil
	end)
	for _, body in bodies:GetChildren() do
		task.spawn(add, body)
	end
	task.spawn(function()
		while true do
			task.wait(0.2)
			lookAround()
		end
	end)
	local near: { Mover } = {}
	RunService.PreAnimation:Connect(function(elapsed: number)
		local clock = os.clock()
		local eye = workspace.CurrentCamera.CFrame.Position
		table.clear(near)
		isDark = roundState:GetAttribute("Phase") == "LightsOut" or roundState:GetAttribute("PowerCut") == true
		for _, mover in movers do
			carryCup(mover, clock)
			if mover.root.Parent and (mover.root.Position - eye).Magnitude < FAR then
				plan(mover, clock, elapsed)
				table.insert(near, mover)
			end
		end
	end)
	RunService:BindToSimulation(function()
		for _, mover in near do
			apply(mover)
		end
	end, Enum.StepFrequency.Hz60)
end

return BodyMotion
