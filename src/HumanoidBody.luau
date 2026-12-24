--!strict
-- Lets the engine work with a normal Roblox character. This is the only file that touches Humanoids.
local Types = require("./Types")

type Body = Types.Body

local HumanoidBody = {}

function HumanoidBody.new(character: Model): Body?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootPart = character:FindFirstChild("HumanoidRootPart")

	if not humanoid or not rootPart or not rootPart:IsA("BasePart") then
		return nil
	end

	local baseSpeed = humanoid.WalkSpeed
	local appliedSpeed = baseSpeed
	local canJump = true
	local savedJumpPower, savedJumpHeight = humanoid.JumpPower, humanoid.JumpHeight
	local body = {}

	function body.exists(): boolean
		return character.Parent ~= nil and rootPart.Parent ~= nil
	end

	function body.isAlive(): boolean
		return humanoid.Health > 0
	end

	function body.getPosition(): Vector3
		return rootPart.Position
	end

	function body.getLookVector(): Vector3
		return rootPart.CFrame.LookVector
	end

	function body.takeDamage(amount: number): number
		local healthBefore = humanoid.Health

		-- TakeDamage respects ForceFields, so the real loss can be smaller than the request.
		humanoid:TakeDamage(amount)

		return math.max(healthBefore - humanoid.Health, 0)
	end

	function body.setSpeedScale(scale: number)
		-- Another script, like sprinting, changed the speed since our last write. Keep its value.
		if humanoid.WalkSpeed ~= appliedSpeed then
			baseSpeed = humanoid.WalkSpeed
		end

		humanoid.WalkSpeed = baseSpeed * scale
		appliedSpeed = humanoid.WalkSpeed
	end

	function body.setCanJump(isAllowed: boolean)
		if isAllowed and canJump then
			return
		end

		-- While jumping is off, anything above zero came from another script. Keep its value too.
		if canJump or humanoid.JumpPower > 0 then
			savedJumpPower = humanoid.JumpPower
		end

		if canJump or humanoid.JumpHeight > 0 then
			savedJumpHeight = humanoid.JumpHeight
		end

		canJump = isAllowed
		humanoid.JumpPower = if isAllowed then savedJumpPower else 0
		humanoid.JumpHeight = if isAllowed then savedJumpHeight else 0
	end

	function body.moveTo(position: Vector3)
		character:PivotTo(character:GetPivot() + (position - rootPart.Position))
		rootPart.AssemblyLinearVelocity = Vector3.zero
	end

	return body
end

return HumanoidBody
