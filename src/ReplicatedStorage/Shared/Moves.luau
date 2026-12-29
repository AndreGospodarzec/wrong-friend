--!strict
-- Moves: the animations for emotes and for moments in a round. All are Roblox's own R15 animations,
-- which every game may use, so nothing has to be uploaded.
-- Emotes use the same Id as their item in the Catalog.

export type Move = { Animation: string, Time: number, Loop: boolean? }

local function asset(id: number): string
	return `rbxassetid://{id}`
end

local Moves: { [string]: Move } = {
	big_wave = { Animation = asset(507770239), Time = 2.5 },
	point_out = { Animation = asset(507770453), Time = 2.5 },
	big_laugh = { Animation = asset(507770818), Time = 3.5 },
	loud_cheer = { Animation = asset(507770677), Time = 3.5 },
	disco_steps = { Animation = asset(507771019), Time = 9, Loop = true },
	escalator_shuffle = { Animation = asset(507776043), Time = 9, Loop = true },
	mall_groove = { Animation = asset(507777268), Time = 9, Loop = true },
	-- Not emotes
	Take = { Animation = asset(507768375), Time = 0.7 },
	Win = { Animation = asset(507770677), Time = 6, Loop = true },
}

return Moves
