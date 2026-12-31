--!strict
-- Music: warm music while you wait for a round, and fast music while the red shadow runs.
-- The rest of a round has no music on purpose, because footsteps are clues.
-- Both tracks are from APM Music in Roblox's own library, free to use inside Roblox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local roundState = Shared:WaitForChild("RoundState")
local roleGiven = Shared:WaitForChild("RoleGiven") :: RemoteEvent
local checkEvent = Shared:WaitForChild("CheckEvent") :: RemoteEvent
local Options = require(script.Parent.Options)

type Track = { sound: Sound, volume: number, on: boolean, fade: Tween? }

local Music = {}

local function track(name: string, id: number, volume: number): Track
	local sound = Instance.new("Sound")
	sound.Name = `Music{name}`
	sound.SoundId = `rbxassetid://{id}`
	sound.Looped = true
	sound.Volume = 0
	sound.SoundGroup = Options.MusicGroup
	sound.Parent = SoundService
	return { sound = sound, volume = volume, on = false, fade = nil }
end

local function set(which: Track, on: boolean, seconds: number)
	if which.on == on then
		return
	end
	which.on = on
	if which.fade then
		which.fade:Cancel()
	end
	if on and not which.sound.IsPlaying then
		which.sound.TimePosition = 0
		which.sound:Play()
	end
	local fade = TweenService:Create(which.sound, TweenInfo.new(seconds), { Volume = if on then which.volume else 0 })
	which.fade = fade
	fade.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and not which.on then
			which.sound:Stop()
		end
	end)
	fade:Play()
end

function Music.Start()
	local lobby = track("Lobby", 9045460949, 0.28)
	local chase = track("Chase", 9040214529, 0.5)
	local plays = false -- part of the running round

	local function refresh()
		local phase = roundState:GetAttribute("Phase")
		local between = phase == "Waiting" or phase == "Lobby"
		set(lobby, between or (not plays and phase ~= "Roles" and phase ~= "Reveal"), if between then 2 else 1)
		if phase ~= "Main" and phase ~= "LightsOut" then
			set(chase, false, 0.8)
		end
	end
	roleGiven.OnClientEvent:Connect(function()
		plays = true
		refresh()
	end)
	roundState:GetAttributeChangedSignal("Phase"):Connect(function()
		local phase = roundState:GetAttribute("Phase")
		if phase == "Waiting" or phase == "Lobby" then
			plays = false
		end
		refresh()
	end)
	checkEvent.OnClientEvent:Connect(function(what: string)
		if what == "Cracked" then
			set(chase, true, 0.3)
		elseif what == "GotAway" then
			set(chase, false, 1.5)
		end
	end)
	refresh()
end

return Music
