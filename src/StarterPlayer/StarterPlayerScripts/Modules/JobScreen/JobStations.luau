--!strict
-- JobStations: what you see on the stations in the mall. The sign with the job's name, a light that
-- pulses while someone works there, and sparks when a job is finished.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JobList = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("JobList"))
local ShopLook = require(script.Parent.Parent.ShopScreen.ShopLook)

local C = ShopLook.Colors

type Sign = { Gui: BillboardGui, Label: TextLabel, Line: UIStroke }
local signs: { [string]: Sign } = {}

local JobStations = {}

local function addSign(station: Model, job: JobList.Job)
	local gui = ShopLook.make("BillboardGui", {
		Name = "Sign",
		Adornee = station.PrimaryPart,
		Enabled = false,
		LightInfluence = 0,
		MaxDistance = 70,
		Size = UDim2.fromScale(7.5, 1.5),
		StudsOffset = Vector3.new(0, 0, 4), -- toward the viewer, so the wall doesn't cut it off
		StudsOffsetWorldSpace = Vector3.new(0, if job.Id == "ArcadeMachine" then 5.4 else 9 - (station.PrimaryPart :: BasePart).Position.Y, 0),
	}, station)
	local label = ShopLook.text(gui, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.Panel,
		BackgroundTransparency = 0.1,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.94, 0.86),
		Text = job.Name,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	ShopLook.make("UICorner", { CornerRadius = UDim.new(0.25, 0) }, label)
	local line = ShopLook.outline(label, C.Cyan, 2)
	ShopLook.make("UIPadding", {
		PaddingBottom = UDim.new(0.16, 0), PaddingLeft = UDim.new(0.05, 0),
		PaddingRight = UDim.new(0.05, 0), PaddingTop = UDim.new(0.16, 0),
	}, label)
	ShopLook.make("UISizeConstraint", { MaxSize = Vector2.new(190, 38) }, label) -- in pixels, so it stays small close by
	signs[job.Id] = { Gui = gui, Label = label, Line = line }
end

local function addEffects(station: Model)
	local light = station:WaitForChild("Light") :: BasePart
	local normal = light.Color
	local sparks = ShopLook.make("ParticleEmitter", {
		Color = ColorSequence.new(normal, C.Text),
		Enabled = false,
		Lifetime = NumberRange.new(0.5, 0.9),
		LightEmission = 1,
		Size = NumberSequence.new(0.28, 0),
		Speed = NumberRange.new(6, 11),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, -14, 0),
		EmissionDirection = Enum.NormalId.Front,
	}, light)
	station:GetAttributeChangedSignal("Finishes"):Connect(function()
		sparks:Emit(18)
	end)
	local pulsing = false
	local function pulse()
		if pulsing then
			return
		end
		pulsing = true
		while (station:GetAttribute("Users") or 0) > 0 do
			ShopLook.tween(light, 0.35, { Color = normal:Lerp(C.Text, 0.5) })
			task.wait(0.35)
			ShopLook.tween(light, 0.35, { Color = normal })
			task.wait(0.35)
		end
		pulsing = false
	end
	station:GetAttributeChangedSignal("Users"):Connect(pulse)
	task.spawn(pulse)
end

-- Signs are only there while jobs can be done. Where the button already says it, the sign hides.
function JobStations.show(open: boolean, finished: { [string]: boolean }, near: string?)
	for id, sign in signs do
		sign.Gui.Enabled = open and id ~= near
		local done = finished[id] == true
		for _, job in JobList do
			if job.Id == id then
				sign.Label.Text = if done then "Done" else job.Name
			end
		end
		sign.Label.TextColor3 = if done then C.Green else C.Text
		sign.Line.Color = if done then C.Green else C.Cyan
	end
end

task.spawn(function()
	local folder = workspace:WaitForChild("Mall"):WaitForChild("Jobs")
	for _, job in JobList do
		task.spawn(function()
			local station = folder:WaitForChild(job.Id) :: Model
			while not station.PrimaryPart do
				task.wait(0.2)
			end
			addSign(station, job)
			addEffects(station)
		end)
	end
end)

return JobStations
