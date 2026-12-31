--!strict
-- Souvenirs: taking one souvenir and one drink from the stands round the fountain.
-- Each choice becomes a note. Whoever hasn't picked in time gets one by chance,
-- so a Memory Check always has two things to ask about.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local Bodies = require(script.Parent.Bodies)
local Notes = require(script.Parent.Notes)
local People = require(script.Parent.People)
local Round = require(script.Parent.Round)
local Feats = require(script.Parent.Feats)

local takeItem = ReplicatedStorage.Shared.TakeItem
local SETTINGS = GameSettings.Fountain
local KINDS = { "Souvenir", "Drink" }

local random = Random.new()
local taken: { [Player]: { [string]: string } } = {}

local BIGGEST_SIGN = Vector2.new(130, 34) -- in pixels, so a sign close by can't fill a phone screen

local Souvenirs = {}

-- The item's name above the head, for everyone near enough to read it. Jobs uses this too.
function Souvenirs.showItem(player: Player, item: string)
	local body = Bodies.of(player)
	local head = body and body:FindFirstChild("Head")
	if not body or not head then
		return
	end
	local old = body:FindFirstChild("TakenItem")
	if old then
		old:Destroy()
	end
	local sign = Instance.new("BillboardGui")
	sign.Name = "TakenItem"
	sign.Adornee = head
	sign.Size = UDim2.fromScale(6, 1.6)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	sign.MaxDistance = SETTINGS.WatchDistance
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 1)
	text.Position = UDim2.fromScale(0.5, 1)
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = Color3.fromRGB(16, 14, 34)
	text.BackgroundTransparency = 0.2
	text.TextColor3 = Color3.fromRGB(255, 210, 90)
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.Text = item
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = text
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = BIGGEST_SIGN
	limit.Parent = text
	text.Parent = sign
	sign.Parent = body
	task.delay(SETTINGS.ItemShownTime, sign.Destroy, sign)
end

local function take(player: Player, kind: string, item: string)
	taken[player][kind] = item
	Souvenirs.showItem(player, item)
	Notes.add(player, kind, item, SETTINGS.ItemShownTime)
end

local function onRequest(player: Player, stand: any)
	local own = taken[player]
	if not own or Round.phaseName() ~= "Fountain" then
		return
	end
	if typeof(stand) ~= "Instance" or stand.Parent ~= workspace.Mall.Stands then
		return
	end
	local body = Bodies.of(player)
	local humanoid = body and body:FindFirstChildOfClass("Humanoid")
	local kind = stand:GetAttribute("Kind")
	if not body or not humanoid or humanoid.Health <= 0 or own[kind] then
		return
	end
	local distance = ((body:GetPivot().Position - stand.Position) * Vector3.new(1, 0, 1)).Magnitude
	if distance <= SETTINGS.TakeDistance + 1 then -- 1 stud of patience for slow internet
		take(player, kind, stand:GetAttribute("Item"))
		Feats.report("Pick", player)
	end
end

local function pickForTheRest()
	for player, own in taken do
		for _, kind in KINDS do
			if not own[kind] and People.isHere(player) and Round.groupOf(player) then
				local items = {}
				for _, stand in workspace.Mall.Stands:GetChildren() do
					if stand:GetAttribute("Kind") == kind then
						table.insert(items, stand:GetAttribute("Item"))
					end
				end
				take(player, kind, items[random:NextInteger(1, #items)])
			end
		end
	end
end

function Souvenirs.Start()
	People.listen(takeItem, onRequest)
	Round.onPhase(function(phase)
		if phase == "Fountain" then
			taken = {}
			for _, player in People.list() do
				if Round.groupOf(player) then
					taken[player] = {}
				end
			end
		elseif phase == "Main" then
			pickForTheRest()
			taken = {}
		end
	end)
end

return Souvenirs
