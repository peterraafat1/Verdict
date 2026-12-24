--!strict
local Facing = {}

-- Tells whether a point lies inside an arc in front of someone. Height is ignored, so slopes never matter.
function Facing.isInFront(position: Vector3, lookVector: Vector3, point: Vector3, angle: number): boolean
	local offsetX, offsetZ = point.X - position.X, point.Z - position.Z
	local lengths = math.sqrt(offsetX ^ 2 + offsetZ ^ 2) * math.sqrt(lookVector.X ^ 2 + lookVector.Z ^ 2)

	-- Two characters inside each other have no direction between them, so count it as in front.
	if lengths < 1e-4 then
		return true
	end

	local alignment = (offsetX * lookVector.X + offsetZ * lookVector.Z) / lengths

	return alignment >= math.cos(math.rad(math.min(angle, 360) / 2))
end

return Facing
