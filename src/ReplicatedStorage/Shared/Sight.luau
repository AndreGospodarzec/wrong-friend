--!strict
-- Sight: can one body see another? Used for studying, watching and marking.
-- Only solid parts of the mall block a view. The railings are see-through.

local Sight = {}

function Sight.clear(from: Vector3, to: Vector3): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Mall }
	-- Goes on behind every see-through part. Ten is far more than any line in the mall crosses.
	for _ = 1, 10 do
		local direction = to - from
		local hit = workspace:Raycast(from, direction, params)
		if not hit then
			return true
		end
		if hit.Instance.Transparency < 0.5 then
			return false
		end
		from = hit.Position + direction.Unit * 0.05
	end
	return false
end

-- From head to head.
function Sight.between(watcher: Model, seen: Model, maxDistance: number): boolean
	local a = watcher:FindFirstChild("Head") :: BasePart?
	local b = seen:FindFirstChild("Head") :: BasePart?
	return a ~= nil
		and b ~= nil
		and (b.Position - a.Position).Magnitude <= maxDistance
		and Sight.clear(a.Position, b.Position)
end

return Sight
