--!strict
-- Cosmetics: puts equipped outfits and masks on players' bodies, but only in the lobby.
-- A round gives everyone a new body in their own look, so nothing here can be seen while the
-- Copycat is copying people. As a second safety, anything still worn is taken off when a round starts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local Bodies = require(script.Parent.Bodies)
local Inventory = require(script.Parent.Inventory)
local Round = require(script.Parent.Round)

type Worn = { Body: Model, Outfit: string?, Mask: string?, Title: string? }

local worn: { [Player]: Worn } = {}
local busy: { [Player]: boolean } = {}

local Cosmetics = {}

-- The title floats above the name. Only between rounds, like everything else here.
local function showTitle(body: Model, itemId: string?)
	local old = body:FindFirstChild("WornTitle")
	if old then
		old:Destroy()
	end
	local item = itemId and Catalog.get(itemId)
	local head = body:FindFirstChild("Head")
	if not item or not head then
		return
	end
	local sign = Instance.new("BillboardGui")
	sign.Name = "WornTitle"
	sign.Adornee = head
	sign.Size = UDim2.fromScale(5, 0.7)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 3.1, 0)
	sign.MaxDistance = 60
	sign.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 1)
	text.Position = UDim2.fromScale(0.5, 1)
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
	text.Text = item.Name
	text.TextColor3 = Catalog.Rarities[item.Rarity].Color
	text.TextStrokeColor3 = Color3.fromRGB(15, 13, 34)
	text.TextStrokeTransparency = 0.2
	text.TextScaled = true
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(190, 26) -- in pixels, so it stays small close by
	limit.Parent = text
	text.Parent = sign
	sign.Parent = body
end

local function wantedBy(player: Player): { [string]: string }
	local phase = Round.phaseName()
	local state = Inventory.stateOf(player)
	return if state and (phase == "Waiting" or phase == "Lobby") then state.Equipped else {}
end

-- Makes the body match what is equipped. Changing clothes takes a moment, so this checks again
-- until nothing has changed meanwhile. That way the last choice always wins.
local function dress(player: Player)
	if busy[player] then
		return
	end
	busy[player] = true
	while player.Parent == Players do
		local body = Bodies.of(player)
		if not body then
			break
		end
		local current = worn[player]
		if not current or current.Body ~= body then
			current = { Body = body }
			worn[player] = current
		end
		local wanted = wantedBy(player)
		local outfit, mask, title = wanted.Outfit, wanted.Mask, wanted.Title
		if current.Title ~= title then
			current.Title = title
			showTitle(body, title)
		elseif current.Mask ~= mask then
			current.Mask = mask
			Wardrobe.addPieces(body, "Mask", mask)
		elseif current.Outfit ~= outfit then
			current.Outfit = outfit
			Wardrobe.removePieces(body, "Outfit")
			local ok, problem = pcall(function()
				local humanoid = body:FindFirstChildOfClass("Humanoid") :: Humanoid
				humanoid:ApplyDescriptionAsync(Wardrobe.dressed(Bodies.lookOf(player), outfit))
			end)
			if ok then
				Wardrobe.addPieces(body, "Outfit", outfit)
			elseif body.Parent then
				warn(`[Wrong Friend] Couldn't put on an outfit: {problem}`)
			end
		else
			break
		end
	end
	busy[player] = nil
	if player.Parent ~= Players then
		worn[player] = nil
	end
end

function Cosmetics.Start()
	Inventory.onEquipped(dress)
	Bodies.onGiven(dress)
	Round.onPhase(function()
		for _, player in Players:GetPlayers() do
			task.spawn(dress, player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		worn[player] = nil
	end)
end

return Cosmetics
