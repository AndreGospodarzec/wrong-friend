--!strict
-- HeadGuard: gives a body a simple head when Roblox refuses to send the real one.
-- Roblox's newer heads are protected. In a place that isn't on Roblox yet they can't be loaded
-- ("Authentication required"), so bodies had no head at all. The stand-in is made of parts every
-- device already has. It depends only on what loaded, never on who someone is.

local ContentProvider = game:GetService("ContentProvider")

local HeadGuard = {}

local NAME = "HeadStandIn"
local FACE = "rbxasset://textures/face.png"

local function failed(head: MeshPart): boolean
	local status = ContentProvider:GetAssetFetchStatus(head.MeshId)
	return status == Enum.AssetFetchStatus.Failure or status == Enum.AssetFetchStatus.TimedOut
end

local function addStandIn(head: MeshPart)
	local size = head.Size.Y / 1.2
	local part = Instance.new("Part")
	part.Name = NAME
	part.Size = Vector3.new(2, 1, 1) * size
	part.Color = head.Color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, true
	part.CFrame = head.CFrame
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.one * 1.25
	mesh.Parent = part
	local face = Instance.new("Decal")
	face.Texture = FACE
	face.Parent = part
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = head, part
	weld.Parent = part
	part.Parent = head
end

-- Looks at one body and adds, updates or removes the stand-in.
function HeadGuard.look(body: Instance)
	local head = body:FindFirstChild("Head")
	if not head or not head:IsA("MeshPart") then
		return
	end
	local standIn = head:FindFirstChild(NAME) :: BasePart?
	if failed(head) then
		if not standIn then
			addStandIn(head)
		else
			standIn.Color, standIn.Transparency = head.Color, head.Transparency
		end
	elseif standIn then
		standIn:Destroy() -- another look with a head that does load
	end
end

function HeadGuard.Start()
	local bodies = workspace:WaitForChild("Bodies")
	task.spawn(function()
		while true do
			for _, body in bodies:GetChildren() do
				HeadGuard.look(body)
			end
			task.wait(0.3)
		end
	end)
end

return HeadGuard
