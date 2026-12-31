--!strict
-- JobScreen: the button at a job's station, and the window every mini-game runs in.
-- It shows right and wrong at once, but it only reports moves. The server decides what counts,
-- and "Done!" appears only after the server has said so.
-- Each mini-game is a ModuleScript inside this one, named after the job's Id in JobList.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameSettings = require(Shared:WaitForChild("GameSettings"))
local JobList = require(Shared:WaitForChild("JobList"))
local jobEvent = Shared:WaitForChild("JobEvent") :: RemoteEvent
local JobSounds = require(script.JobSounds)
local JobStations = require(script.JobStations)
local ShopLook = require(script.Parent.ShopScreen.ShopLook)
local Moments = require(script.Parent.Moments)
local Toast = require(script.Parent.Toast)

local make, text, C = ShopLook.make, ShopLook.text, ShopLook.Colors
local WIDTH, HEIGHT = 300, 340 -- every mini-game is drawn in this size and then scaled to the screen
local LISTS = 0.3 -- the share of the screen the lists on the left and on the right take

-- What a mini-game gets to work with.
export type Game = {
	Box: Frame, -- 276 x 218, to draw in
	Show: any,
	Answers: { number },
	Tolerance: number,
	Try: (slot: number, value: number) -> boolean, -- reports a move. Returns whether it's right.
	Say: (message: string, color: Color3?) -> (),
	Shake: () -> (),
	SetProgress: (done: number) -> (),
	IsOpen: () -> boolean,
	Ending: number, -- seconds its last animation needs before "Done!" may appear
	Connections: { RBXScriptConnection }, -- disconnected when the window closes
}
type Window = { Number: number, Job: JobList.Job, Panel: Frame, Content: Frame, Finishing: boolean, Connections: { RBXScriptConnection }, Game: Game?, LastMove: number }

local jobs: { [string]: JobList.Job } = {}
for _, job in JobList do
	jobs[job.Id] = job
end

local gui: ScreenGui
local area: Frame
local window: Window? = nil
local isOpen = false -- whether jobs can be done now
local covered = false -- a Memory Check window is in front
local finished: { [string]: boolean } = {}
local near: JobList.Job? = nil
local refreshTracker: () -> ()

local JobScreen = {}

-- Between the two lists on a computer or a phone held sideways. On a phone held upright there is no
-- room between them, so there it covers them, but it stays above the walking and jumping controls.
local function fit(panel: Frame)
	local space = area.AbsoluteSize
	local upright = space.Y > space.X
	local top = math.max(space.Y * 0.085, 24)
	local wide = if upright then space.X - 16 else space.X * (1 - LISTS * 2) - 28
	local tall = space.Y - top - (if upright then 150 else 8)
	local size = math.clamp(math.min(wide / WIDTH, tall / HEIGHT), 0.6, 1.5)
	panel.Position = UDim2.new(0.5, 0, 0, top + math.min(tall, math.max(HEIGHT * size, tall * 0.94)) / 2)
	return size
end

-- The lines at the top left. A mini-game leaves room for them, except on a phone held upright.
function JobScreen.showsLines(): boolean
	return not covered and (window == nil or area.AbsoluteSize.X >= area.AbsoluteSize.Y)
end

-- Your lines at the top left, and the signs in the mall
local function refresh()
	refreshTracker()
	JobStations.show(isOpen and not window and not covered, finished, near and near.Id)
	for _, name in { "NotesScreen", "Coach" } do
		local screen = Players.LocalPlayer.PlayerGui:FindFirstChild(name) :: ScreenGui?
		if screen then
			screen.Enabled = JobScreen.showsLines()
		end
	end
end

local function close()
	local old = window
	if not old then
		return
	end
	window = nil
	refresh()
	GuiService.SelectedObject = nil
	for _, connection in old.Connections do
		connection:Disconnect()
	end
	local scale = old.Panel:FindFirstChildOfClass("UIScale") :: UIScale
	ShopLook.tween(scale, 0.12, { Scale = scale.Scale * 0.8 })
	task.delay(0.12, old.Panel.Destroy, old.Panel)
end

local function addWindow(number: number, job: JobList.Job, show: any, answers: { number }, tolerance: number)
	close()
	local panel = make("Frame", {
		Name = "Job",
		Active = true, -- taps on it don't mark people behind it
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.Panel,
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
	}, area)
	ShopLook.round(panel, 14)
	local line = ShopLook.outline(panel, C.Text, 2.5)
	make("UIGradient", { Color = ColorSequence.new(C.Cyan, C.Pink), Rotation = 25 }, line)
	ShopLook.glow(panel, C.Violet, 24)
	local size = fit(panel)
	local scale = make("UIScale", { Scale = size * 0.8 }, panel)
	ShopLook.tween(scale, 0.22, { Scale = size }, Enum.EasingStyle.Back)

	local title = text(panel, {
		Name = "Title",
		FontFace = ShopLook.Title,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.fromOffset(222, 28),
		Text = job.Name,
		TextScaled = true,
	})
	make("UIGradient", { Color = ColorSequence.new(C.Cyan, C.Pink), Rotation = 10 }, title)
	text(panel, {
		Name = "Hint",
		FontFace = ShopLook.Medium,
		Position = UDim2.fromOffset(12, 38),
		Size = UDim2.fromOffset(276, 18),
		Text = job.Hint,
		TextColor3 = C.SoftText,
		TextSize = 14,
	})
	local exit = make("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		AutoButtonColor = false,
		BackgroundColor3 = C.Pink,
		FontFace = ShopLook.Bold,
		Modal = true, -- frees the mouse for players in first person
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(46, 42),
		Text = "X",
		TextColor3 = C.Text,
		TextSize = 17,
	}, panel)
	ShopLook.round(exit, 8)
	ShopLook.springy(exit)
	exit.Activated:Connect(JobScreen.cancel)

	-- One small bar for every answer
	local bars = make("Frame", {
		Name = "Progress",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 64),
		Size = UDim2.fromOffset(276, 7),
	}, panel)
	local pieces: { Frame } = {}
	local pieceWidth = (276 - (#answers - 1) * 4) / #answers
	for index = 1, #answers do
		pieces[index] = make("Frame", {
			BackgroundColor3 = C.BoxLight,
			Position = UDim2.fromOffset((index - 1) * (pieceWidth + 4), 0),
			Size = UDim2.fromOffset(pieceWidth, 7),
		}, bars)
		ShopLook.round(pieces[index], 4)
	end
	local content = make("CanvasGroup", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 80),
		Size = UDim2.fromOffset(276, 222),
	}, panel)
	local message = text(panel, {
		Name = "Message",
		Position = UDim2.fromOffset(12, 308),
		Size = UDim2.fromOffset(276, 22),
		Text = "",
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local mine: Window = {
		Number = number,
		Job = job,
		Panel = panel,
		Content = content,
		Finishing = false,
		Game = nil,
		LastMove = 0,
		Connections = {},
	}
	window = mine
	refresh()

	local function say(words: string, color: Color3?)
		message.Text = words
		message.TextColor3 = color or C.SoftText
	end
	local function shake()
		task.spawn(function()
			for _, x in { 8, -7, 5, -3, 0 } do
				ShopLook.tween(content, 0.05, { Position = UDim2.fromOffset(12 + x, 80) })
				task.wait(0.05)
			end
		end)
	end
	local miniGame: Game = {
		Box = content,
		Show = show,
		Answers = answers,
		Tolerance = tolerance,
		Try = function(slot, value)
			local right = math.abs(value - answers[slot]) <= tolerance
			jobEvent:FireServer("Move", number, slot, value)
			mine.LastMove = os.clock()
			if not right then
				JobSounds.wrong()
				shake()
			end
			return right
		end,
		Say = say,
		Shake = shake,
		SetProgress = function(done)
			for index, piece in pieces do
				ShopLook.tween(piece, 0.15, { BackgroundColor3 = if index <= done then C.Green else C.BoxLight })
			end
		end,
		IsOpen = function()
			return window == mine and not mine.Finishing
		end,
		Ending = 0.3,
		Connections = mine.Connections,
	}
	mine.Game = miniGame
	local module: any = script:FindFirstChild(job.Id)
	require(module).start(miniGame)

	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = content:FindFirstChildWhichIsA("GuiButton", true) or exit
	end
end

-- The tick, the ring and the sparks after a finished job
local function celebrate(mine: Window, total: number)
	mine.Finishing = true
	local panel = mine.Panel
	task.wait(math.max(0, mine.LastMove + (mine.Game :: Game).Ending - os.clock()))
	if window ~= mine then
		return
	end
	JobSounds.done(mine.Job.Id)
	ShopLook.tween(mine.Content, 0.25, { GroupTransparency = 1 })
	local message = panel:FindFirstChild("Message") :: TextLabel
	message.Text = `Noted: {mine.Job.Note}`
	message.TextColor3 = C.SoftText

	local middle = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(150, 170),
		Size = UDim2.fromOffset(110, 110),
	}, panel)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, middle)
	ShopLook.outline(middle, C.Green, 7)
	ShopLook.glow(middle, C.Green, 26)
	local pop = make("UIScale", { Scale = 0.2 }, middle)
	ShopLook.tween(pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	for _, stroke in { { 36, 62, 34, 45 }, { 65, 52, 62, -52 } } do
		local bar = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = C.Green,
			Position = UDim2.fromOffset(stroke[1], stroke[2]),
			Rotation = stroke[4],
			Size = UDim2.fromOffset(stroke[3], 11),
		}, middle)
		ShopLook.round(bar, 5)
	end
	for index = 1, 12 do
		local angle = index / 12 * math.pi * 2
		local spark = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = ({ C.Cyan, C.Pink, C.Gold })[index % 3 + 1],
			Position = UDim2.fromOffset(150, 170),
			Rotation = index * 30,
			Size = UDim2.fromOffset(10, 10),
		}, panel)
		ShopLook.round(spark, 3)
		ShopLook.tween(spark, 0.7, {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(150 + math.cos(angle) * 118, 170 + math.sin(angle) * 95),
			Rotation = index * 30 + 200,
		})
	end
	local done = text(panel, {
		FontFace = ShopLook.Title,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(150, 238),
		Size = UDim2.fromOffset(276, 40),
		Text = "Done!",
		TextSize = 34,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	text(panel, {
		Position = UDim2.fromOffset(12, 280),
		Size = UDim2.fromOffset(276, 22),
		Text = `Jobs done: {total} of {#JobList}`,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	done.TextTransparency = 1
	ShopLook.tween(done, 0.3, { TextTransparency = 0 })
	task.delay(1.6, function()
		if window == mine then
			close()
			local station = workspace.Mall.Jobs:FindFirstChild(mine.Job.Id) :: Model?
			if station then
				Moments.coins(station:GetPivot().Position + Vector3.new(0, 3, 0), 5)
			end
		end
	end)
end

-- CheckScreen's window has the same size and place, so it uses the same function.
JobScreen.fit = fit

function JobScreen.isBusy(): boolean
	return window ~= nil
end

-- Hides everything that would lie behind a Memory Check window.
function JobScreen.setCovered(isCovered: boolean)
	covered = isCovered
	refresh()
end

function JobScreen.cancel()
	local current = window
	if current and not current.Finishing then
		jobEvent:FireServer("Stop")
		close()
	end
end

local function startNear()
	if near and not window then
		JobSounds.click()
		jobEvent:FireServer("Start", near.Id)
	end
end

-- The nearest job within reach that isn't done yet
local function findNear(): JobList.Job?
	local body = Players.LocalPlayer.Character
	local mall = workspace:FindFirstChild("Mall")
	local stations = mall and mall:FindFirstChild("Jobs")
	if not isOpen or window or covered or not body or not stations then
		return nil
	end
	local best, bestDistance = nil, GameSettings.Jobs.Distance
	for _, station in stations:GetChildren() do
		local main = (station :: Model).PrimaryPart
		if main and not finished[station.Name] then
			local offset = body:GetPivot().Position - main.Position
			local distance = (offset * Vector3.new(1, 0, 1)).Magnitude
			if distance <= bestDistance and math.abs(offset.Y) < 8 then
				best, bestDistance = jobs[station.Name], distance
			end
		end
	end
	return best
end

local function addPrompt()
	local size = Vector2.new(290, 54)
	local prompt = make("TextButton", {
		Name = "StartJob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(size.X, size.Y),
		Text = "",
		Visible = false,
	}, area)
	local fitScale = make("UIScale", {}, prompt)
	ShopLook.slant(prompt, size, 12)(C.Panel, C.Cyan)
	local key = text(prompt, {
		Name = "Key",
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = C.Cyan,
		BackgroundTransparency = 0,
		Position = UDim2.new(0, 20, 0.5, 0),
		Size = UDim2.fromOffset(42, 34),
		TextColor3 = C.Panel,
		TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	ShopLook.round(key, 8)
	local name = text(prompt, {
		FontFace = ShopLook.Title,
		Position = UDim2.fromOffset(72, 0),
		Size = UDim2.new(1, -90, 1, 0),
		TextScaled = true,
	})
	make("UITextSizeConstraint", { MaxTextSize = 20 }, name)
	prompt.Activated:Connect(startNear)

	local function showKey()
		local input = UserInputService.PreferredInput
		key.Text = if input == Enum.PreferredInput.Touch then "Tap" elseif input == Enum.PreferredInput.Gamepad then "Y" else "E"
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(showKey)
	showKey()

	RunService.Heartbeat:Connect(function()
		local before = near
		near = findNear()
		if near == before then
			return
		end
		prompt.Visible = near ~= nil
		refresh()
		if near then
			name.Text = near.Name
			local size = ShopLook.promptSlot(prompt)
			fitScale.Scale = size * 0.8
			ShopLook.tween(fitScale, 0.2, { Scale = size }, Enum.EasingStyle.Back)
		end
	end)
end

local function addKeys()
	local context = make("InputContext", { Name = "JobContext" }, nil)
	for actionName, keys in { StartJob = { Enum.KeyCode.E, Enum.KeyCode.ButtonY }, StopJob = { Enum.KeyCode.ButtonB } } do
		local action = make("InputAction", { Name = actionName, Type = Enum.InputActionType.Bool }, context)
		for _, key in keys do
			make("InputBinding", { KeyCode = key }, action)
		end
		action.Pressed:Connect(if actionName == "StartJob" then startNear else JobScreen.cancel)
	end
	context.Parent = gui
end

-- The first line at the top left: which jobs are left
local function addTracker(): () -> ()
	local label = text(area, {
		Name = "Jobs",
		Visible = false,
		ZIndex = 0,
	})
	ShopLook.hudLine(label, 1, C.Cyan)
	return function()
		label.Visible = isOpen and JobScreen.showsLines()
		local places = {}
		for _, job in JobList do
			if not finished[job.Id] then
				table.insert(places, job.Area)
			end
		end
		label.Text = if #places > 0 then `Jobs: {table.concat(places, ", ")}` else "All jobs done"
	end
end

function JobScreen.Start()
	gui = make("ScreenGui", {
		Name = "JobScreen",
		DisplayOrder = 3,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, nil)
	area = make("Frame", { Name = "Area", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	addPrompt()
	addKeys()
	refreshTracker = addTracker()

	jobEvent.OnClientEvent:Connect(function(what: string, ...: any)
		if what == "Opened" then
			isOpen, finished = true, {}
			refresh()
		elseif what == "Closed" then
			isOpen = false
			refresh()
		elseif what == "Started" then
			local number, jobId, show, answers, tolerance = ...
			addWindow(number, jobs[jobId], show, answers, tolerance)
		elseif what == "Stopped" then
			local number, reason = ...
			if window and window.Number == number then
				close()
			end
			if reason then
				Toast.show(reason, C.Gold)
			end
		elseif what == "Finished" then
			local number, jobId, total = ...
			finished[jobId] = true
			refresh()
			if window and window.Number == number then
				celebrate(window, total)
			end
		end
	end)

	area:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if window then
			local scale = window.Panel:FindFirstChildOfClass("UIScale") :: UIScale
			scale.Scale = fit(window.Panel)
		end
		refresh()
	end)
end

return JobScreen
