--!strict
-- Options: how loud the game is for this player, and whether it flashes and shakes.
-- The server keeps the choices for the next visit. They only change this device.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local progressEvent = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ProgressEvent") :: RemoteEvent

local Options = {}

Options.values = { Music = 1, Effects = 1, Calm = false } :: { [string]: any }

local function group(name: string): SoundGroup
	local new = Instance.new("SoundGroup")
	new.Name = name
	new.Volume = 1
	new.Parent = SoundService
	return new
end
Options.MusicGroup = group("Music") -- the mall's music and background sounds
Options.EffectsGroup = group("Effects") -- buttons, jobs, messages. Footsteps stay: they are clues.

local function apply()
	Options.MusicGroup.Volume = Options.values.Music
	Options.EffectsGroup.Volume = Options.values.Effects
end

function Options.set(name: string, value: any)
	Options.values[name] = value
	apply()
	progressEvent:FireServer("Setting", name, value)
end

function Options.Start()
	local loaded = false
	progressEvent.OnClientEvent:Connect(function(what: string, state: any)
		if what == "State" and not loaded then -- later ones could be older than a change you just made
			loaded = true
			for name in Options.values do
				if state.Settings[name] ~= nil then
					Options.values[name] = state.Settings[name]
				end
			end
			apply()
		end
	end)
	progressEvent:FireServer("State")
end

return Options
