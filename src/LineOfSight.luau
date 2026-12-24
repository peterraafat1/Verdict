--!strict
local LineOfSight = {}

-- Looks for a solid wall between two points. Fighters never shield each other.
function LineOfSight.isClear(from: Vector3, to: Vector3, ignored: { Model }): boolean
	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = ignored :: { Instance }
	raycastParams.RespectCanCollide = true

	return workspace:Raycast(from, to - from, raycastParams) == nil
end

return LineOfSight
