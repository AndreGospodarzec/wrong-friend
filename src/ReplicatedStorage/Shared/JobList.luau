--!strict
-- JobList: every job in the mall. Both the server and the players' devices read it.
--
-- To add a job:
-- 1. Add an entry here.
-- 2. Put a station in Workspace.Mall.Jobs, named after the Id, with a PrimaryPart and a part "Light".
-- 3. Add a puzzle with the same Id to ServerScriptService.Modules.Jobs.Puzzles.
-- 4. Add a mini-game with the same Id as a ModuleScript inside JobScreen.

export type Job = {
	Id: string,
	Name: string, -- on the station and above the mini-game
	Note: string, -- the short name in everyone's notes, for the Memory Check
	Area: string, -- the shop it's in
	Hint: string,
}

local JobList: { Job } = {
	{
		Id = "ArcadeMachine",
		Name = "Fix the machine",
		Note = "Arcade machine",
		Area = "Arcade",
		Hint = "Watch the lights, then repeat them",
	},
	{
		Id = "Guitar",
		Name = "Tune the guitar",
		Note = "Guitar",
		Area = "Music store",
		Hint = "Drag each needle into the green",
	},
	{
		Id = "FoodOrder",
		Name = "Prepare an order",
		Note = "Food order",
		Area = "Food court",
		Hint = "Add everything in the order shown",
	},
	{
		Id = "LostClothes",
		Name = "Fold the clothes",
		Note = "Lost clothes",
		Area = "Lost and found",
		Hint = "Match the pattern, not the color",
	},
}

return JobList
