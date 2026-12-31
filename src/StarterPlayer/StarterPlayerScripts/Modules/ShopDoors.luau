--!strict
-- ShopDoors: the glass doors of the shops slide open for anyone who comes near and close behind them.
-- Only a look: it runs on each player's own screen and the glass never blocks anybody, so a slow phone
-- can't leave someone standing in front of a closed door. Silent, so a door gives nobody away by sound.

local OPEN_AT = Vector3.new(7, 0, 11) -- half the area that opens a door: along the wall, and in front of it
local CLOSE_AT = Vector3.new(8.5, 0, 13.5) -- a door stays open while someone is in this bigger area
local CLEAR_FOR = 0.9 -- seconds the doorway must be empty before the door closes
local SLIDE = 4.8 -- how far each half slides into the wall
local OPEN_TIME, CLOSE_TIME = 0.4, 0.75
local NEAR = 110 -- in studs. Doors farther from the camera stand still, to spare phones.

type Half = { part: BasePart, home: CFrame, way: Vector3 }
type Door = { at: CFrame, halves: { Half }, open: boolean, clearFor: number, share: number }

local ShopDoors = {}

local function smooth(share: number): number
	return share * share * (3 - 2 * share)
end

local function makeDoor(model: Model): Door
	local at = model.WorldPivot
	local halves: { Half } = {}
	for name, side in { Left = -1, Right = 1 } do
		for _, part in model:WaitForChild(name):GetChildren() do
			local home = part:GetAttribute("Home")
			if part:IsA("BasePart") and home then
				table.insert(halves, { part = part, home = home :: CFrame, way = at.RightVector * side * SLIDE })
			end
		end
	end
	return { at = at, halves = halves, open = false, clearFor = 0, share = 0 }
end

-- Is anybody within this area around the doorway?
local function someoneAt(door: Door, places: { Vector3 }, area: Vector3): boolean
	for _, place in places do
		local offset = door.at:PointToObjectSpace(place)
		if math.abs(offset.X) < area.X and math.abs(offset.Z) < area.Z then
			return true
		end
	end
	return false
end

-- Returns the function that moves the doors, to call every frame. When the power is out, all doors stay open.
function ShopDoors.make(folder: Instance): (elapsed: number, dark: boolean) -> ()
	local doors: { Door } = {}
	for _, model in folder:GetChildren() do
		if model:IsA("Model") then
			table.insert(doors, makeDoor(model))
		end
	end
	local bodies = workspace:WaitForChild("Bodies")
	local waited = 0
	return function(elapsed, dark)
		local eye = workspace.CurrentCamera.CFrame.Position
		waited += elapsed
		if waited >= 0.1 then
			local places: { Vector3 } = {}
			for _, body in bodies:GetChildren() do
				if body:IsA("Model") then
					table.insert(places, body:GetPivot().Position)
				end
			end
			for _, door in doors do
				if dark or someoneAt(door, places, if door.open then CLOSE_AT else OPEN_AT) then
					door.open, door.clearFor = true, 0
				elseif door.open then
					door.clearFor += waited
					door.open = door.clearFor < CLEAR_FOR
				end
			end
			waited = 0
		end
		local parts: { BasePart }, places: { CFrame } = {}, {}
		for _, door in doors do
			local goal = if door.open then 1 else 0
			if door.share ~= goal and (door.at.Position - eye).Magnitude < NEAR then
				-- One number per door, so opening and closing can never work against each other
				door.share = if goal == 1
					then math.min(1, door.share + elapsed / OPEN_TIME)
					else math.max(0, door.share - elapsed / CLOSE_TIME)
				local share = smooth(door.share)
				for _, half in door.halves do
					table.insert(parts, half.part)
					table.insert(places, half.home + half.way * share)
				end
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

return ShopDoors
