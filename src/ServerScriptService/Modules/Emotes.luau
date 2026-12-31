--!strict
-- Emotes: plays animations on a body. Emotes work only between rounds and at the Reveal, so they can
-- never give a disguise away: a Copycat can't copy what someone else would dance.
-- The server plays them, so everyone sees the same thing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Moves = require(ReplicatedStorage.Shared.Moves)
local Bodies = require(script.Parent.Bodies)
local Feats = require(script.Parent.Feats)
local Inventory = require(script.Parent.Inventory)
local People = require(script.Parent.People)
local Round = require(script.Parent.Round)

local emoteEvent = ReplicatedStorage.Shared.EmoteEvent
local roundState = ReplicatedStorage.Shared.RoundState
local WAIT = 0.8 -- between two emotes of one player

local animations: { [string]: Animation } = {}
local playing: { [Model]: AnimationTrack } = {}
local nextAt: { [Player]: number } = {}

local Emotes = {}

local function stop(body: Model)
	local track = playing[body]
	if track then
		playing[body] = nil
		track:Stop(0.25)
	end
end

-- Plays one of the Moves on a body. stopWhenWalking: ends as soon as the body walks off.
function Emotes.play(body: Model, name: string, stopWhenWalking: boolean)
	local move = Moves[name]
	local humanoid = body:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not move or not humanoid or not animator then
		return
	end
	stop(body)
	local animation = animations[name]
	if not animation then
		animation = Instance.new("Animation")
		animation.AnimationId = move.Animation
		animations[name] = animation
	end
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = move.Loop == true
	playing[body] = track
	track:Play(0.2)
	task.spawn(function()
		local endsAt = os.clock() + move.Time
		task.wait(0.3)
		while playing[body] == track and os.clock() < endsAt and body.Parent do
			if stopWhenWalking and humanoid.MoveDirection.Magnitude > 0.2 then
				break
			end
			task.wait(0.1)
		end
		if playing[body] == track then
			stop(body)
		end
		task.wait(0.5)
		track:Destroy()
	end)
end

local function mayEmote(): boolean
	local phase = Round.phaseName()
	return phase == "Waiting" or phase == "Lobby" or phase == "Reveal"
end

local function onRequest(player: Player, itemId: any)
	local item = if type(itemId) == "string" then Catalog.get(itemId) else nil
	local state = Inventory.stateOf(player)
	local body = Bodies.of(player)
	if not item or item.Type ~= "Emote" or not state or not body or not mayEmote() or os.clock() < (nextAt[player] or 0) then
		return
	end
	local status = Catalog.statusOf(item, state)
	if status == "Owned" or status == "Equipped" then
		nextAt[player] = os.clock() + WAIT
		Emotes.play(body, item.Id, true)
	end
end

-- The winners cheer at the Reveal, with their own victory effect if they have one.
local function celebrate()
	local winner = roundState:GetAttribute("Winner")
	for _, player in People.list() do
		local group = Round.groupOf(player)
		local body = Bodies.of(player)
		local won = body and group and group ~= "Left" and winner == (if group == "Copycat" then "Copycat" else "Friends")
		if body and group and group ~= "Left" and winner then
			Bodies.setPose(player, if won then "Win" else "Lose")
		end
		if body and won then
			local effect = if People.isBot(player) then nil else Inventory.wornBy(player, "Victory")
			if effect == "confetti_pop" then
				local root = body:FindFirstChild("Head")
				local emitter = Instance.new("ParticleEmitter")
				emitter.Name = "Confetti"
				emitter.Rate = 60
				emitter.Lifetime = NumberRange.new(1.5, 2.6)
				emitter.Speed = NumberRange.new(14, 22)
				emitter.SpreadAngle = Vector2.new(35, 35)
				emitter.Acceleration = Vector3.new(0, -18, 0)
				emitter.Drag = 2
				emitter.Rotation = NumberRange.new(0, 360)
				emitter.RotSpeed = NumberRange.new(-300, 300)
				emitter.Size = NumberSequence.new(0.28)
				emitter.Squash = NumberSequence.new(0.8)
				for _, color in { Color3.fromRGB(255, 205, 80), Color3.fromRGB(80, 230, 255), Color3.fromRGB(255, 85, 205), Color3.fromRGB(90, 235, 150) } do
					local one = emitter:Clone()
					one.Color = ColorSequence.new(color)
					one.Parent = root
					task.delay(0.5, function()
						one.Enabled = false
					end)
					task.delay(4, one.Destroy, one)
				end
				emitter:Destroy()
			end
		end
	end
end

function Emotes.Start()
	People.listen(emoteEvent, onRequest)
	Feats.listen(function(kind, player)
		local body = Bodies.of(player)
		if kind == "Pick" and body then
			Emotes.play(body, "Take", true) -- everyone's arm reaches out in the same way
		end
	end)
	Round.onPhase(function(phase)
		if phase ~= "Reveal" then
			for _, player in People.list() do
				Bodies.setPose(player, nil)
			end
		end
		if phase == "Roles" then
			for body in playing do
				stop(body)
			end
		elseif phase == "Reveal" then
			task.wait(0.4) -- the last disguise is taken off first
			celebrate()
		end
	end)
	People.onRemoving(function(player)
		nextAt[player] = nil
	end)
end

return Emotes
