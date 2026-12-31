--!strict
-- SightingsScreen: the "Who is missing?" list, and tapping a person to mark them.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ShopLook = require(script.Parent.ShopScreen.ShopLook)
local Toast = require(script.Parent.Toast)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameSettings = require(Shared:WaitForChild("GameSettings"))
local Sight = require(Shared:WaitForChild("Sight"))
local markPerson = Shared:WaitForChild("MarkPerson") :: RemoteEvent
local sightingsList = Shared:WaitForChild("SightingsList") :: RemoteEvent

local C = ShopLook.Colors
local YELLOW = C.Gold
local GREY = Color3.fromRGB(150, 150, 178)
local roundState = Shared:WaitForChild("RoundState")
local FINGER = 30 -- a tap this near to a person, in pixels, still counts
local TAP_MOVE = 12 -- in pixels
local TAP_TIME = 0.8 -- in seconds, roomy for slow devices

type Place = { area: string, at: number }
type Entry = { name: string, places: { Place }, status: string? }

local SightingsScreen = {}

local function style(text: any, order: number, parent: Instance)
	text.LayoutOrder = order
	text.BackgroundColor3 = C.Panel
	text.BackgroundTransparency = 0.35
	text.BorderSizePixel = 0
	text.FontFace = ShopLook.Medium
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextTruncate = Enum.TextTruncate.AtEnd
	text.TextXAlignment = Enum.TextXAlignment.Left
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = text
	ShopLook.round(text, 6)
	-- A coloured line at the left: blue is seen lately, gold is not seen for a while, grey is out
	ShopLook.make("Frame", { Name = "Mark", BackgroundColor3 = C.Cyan, Position = UDim2.fromOffset(-7, 3), Size = UDim2.new(0, 2, 1, -6) }, text)
	text.Parent = parent
end

local function describe(entry: Entry, since: number, isShort: boolean): (string, Color3)
	if entry.status then
		return `{entry.name}: {entry.status}`, GREY
	end
	local now = workspace:GetServerTimeNow()
	local parts = {}
	for _, place in entry.places do
		table.insert(parts, `{place.area} {math.max(0, math.floor(now - place.at))}s`)
	end
	local newest = if entry.places[1] then entry.places[1].at else since
	local missing = now - newest >= GameSettings.Sightings.NotSeenAfter
	if missing and isShort then
		parts[2] = nil -- leaves room for "missing" on a phone
	end
	local text = if #parts > 0 then table.concat(parts, ", ") else "not seen yet"
	return `{entry.name}: {text}{if missing and #parts > 0 then " (missing)" else ""}`, if missing then YELLOW else Color3.new(1, 1, 1)
end

-- The nearest visible person whose body is under the tap.
local function personAt(point: Vector2): Model?
	local camera = workspace.CurrentCamera
	local folder = workspace:FindFirstChild("Bodies")
	local best: Model?, bestDepth = nil, math.huge
	for _, body in if folder then folder:GetChildren() else {} do
		local head = body:FindFirstChild("Head") :: BasePart?
		if body == Players.LocalPlayer.Character or not head then
			continue
		end
		local bottom = (body :: Model):GetPivot().Position - Vector3.new(0, 3, 0)
		local high = camera:WorldToViewportPoint(head.Position + Vector3.new(0, 1, 0))
		local low = camera:WorldToViewportPoint(bottom)
		if high.Z <= 0 or high.Z >= bestDepth then
			continue
		end
		local half = math.max(FINGER, math.abs(low.Y - high.Y) * 0.3)
		local extra = math.max(0, FINGER - math.abs(low.Y - high.Y) / 2)
		if
			math.abs(point.X - high.X) <= half
			and point.Y >= high.Y - extra
			and point.Y <= low.Y + extra
			and Sight.clear(camera.CFrame.Position, head.Position)
		then
			best, bestDepth = body :: Model, high.Z
		end
	end
	return best
end

function SightingsScreen.Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SightingsScreen"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	local list = Instance.new("Frame")
	list.Name = "List"
	list.AutomaticSize = Enum.AutomaticSize.Y
	list.BackgroundTransparency = 1
	list.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = list
	local title = Instance.new("TextButton")
	title.Name = "Title"
	style(title, 0, list)
	title.FontFace = ShopLook.Title
	title.TextColor3 = C.Cyan
	title.AutoButtonColor = false
	ShopLook.outline(title, C.Cyan, 1, 0.5)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local entries: { Entry }? = nil
	local since = 0
	local isOpen: () -> boolean
	local toggle: () -> ()
	local rows: { TextLabel } = {}

	-- Upright the list lies open over the mall for a moment, so there its rows are taller.
	-- On a phone held sideways the rows get lower when they would reach the walking control.
	local function fitRows()
		local hud = ShopLook.hud(gui.AbsoluteSize)
		local height = if not hud.Small then math.floor(20 * hud.Scale) elseif hud.Upright then 22 else 16
		local titleHeight = if not hud.Small then math.floor(24 * hud.Scale) elseif hud.Upright then 32 else 24
		local textSize, gap = hud.Text, 2
		if hud.Small and not hud.Upright then
			local count = if entries then #entries else 0
			if ShopLook.linesEnd() + 30 + count * 18 > gui.AbsoluteSize.Y * 0.72 then
				height, titleHeight, textSize, gap = 13, 18, 10, 1
			end
		end
		layout.Padding = UDim.new(0, gap)
		title.Size, title.TextSize = UDim2.new(1, 0, 0, titleHeight), textSize
		for _, row in rows do
			row.Size, row.TextSize = UDim2.new(1, 0, 0, height), textSize
		end
	end

	local function draw()
		local current = entries or {}
		local open = isOpen()
		local gone = 0
		for _, entry in current do
			local newest = if entry.places[1] then entry.places[1].at else since
			if not entry.status and workspace:GetServerTimeNow() - newest >= GameSettings.Sightings.NotSeenAfter then
				gone += 1
			end
		end
		local folded = not open and gui.AbsoluteSize.Y > gui.AbsoluteSize.X
		title.Text = if folded then `Missing: {gone}` else `Who is missing?  {if open then "-" else `{gone}  +`}`
		title.TextColor3 = if folded and gone > 0 then YELLOW else C.Cyan
		for index = 1, math.max(#rows, #current) do
			local row = rows[index]
			if not row then
				row = Instance.new("TextLabel")
				style(row, index, list)
				rows[index] = row
			end
			local entry = current[index]
			row.Visible = open and entry ~= nil
			if entry then
				local words, color = describe(entry, since, ShopLook.hud(gui.AbsoluteSize).Small)
				row.Text, row.TextColor3 = words, color;
				(row:FindFirstChild("Mark") :: Frame).BackgroundColor3 = if color == YELLOW or color == GREY then color else C.Cyan
			end
		end
		fitRows()
	end

	isOpen, toggle = ShopLook.dock(gui, list, "Left", false, function()
		if isOpen then
			draw()
		end
	end)
	title.Activated:Connect(toggle)
	sightingsList.OnClientEvent:Connect(function(newEntries: { Entry }?, newSince: number)
		entries, since = newEntries, newSince
		gui.Enabled = newEntries ~= nil
		draw()
	end)
	markPerson.OnClientEvent:Connect(function(worked: boolean, text: string, delay: number?)
		Toast.show(if worked then `Marked {text}. On the list in {delay} s` else text, if worked then C.Green else C.Gold)
	end)

	-- During the reveal the result says it all, and the Shop button needs the space.
	local function onPhase()
		list.Visible = roundState:GetAttribute("Phase") ~= "Reveal"
	end
	roundState:GetAttributeChangedSignal("Phase"):Connect(onPhase)
	onPhase()

	local function mark(point: Vector2)
		local body = if entries then personAt(point) else nil
		if body then
			markPerson:FireServer(body)
		end
	end
	-- A tap is a short press that hardly moves. Dragging turns the camera.
	local presses: { [InputObject]: { at: number, position: Vector3 } } = {}
	local function isPointer(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if isPointer(input) then
			presses[input] = { at = os.clock(), position = input.Position }
		elseif input.KeyCode == Enum.KeyCode.ButtonX then
			mark(workspace.CurrentCamera.ViewportSize / 2)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local press = presses[input]
		presses[input] = nil
		if press and os.clock() - press.at < TAP_TIME and (input.Position - press.position).Magnitude < TAP_MOVE then
			-- Roblox measures these from below its top bar, and the camera from the top of the screen.
			mark(Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset())
		end
	end)

	local waited = 0
	RunService.Heartbeat:Connect(function(elapsed)
		waited += elapsed
		if waited >= 0.5 and entries then
			waited = 0
			draw()
		end
	end)
end

return SightingsScreen
