--!strict
local HumanoidBody = require("../src/HumanoidBody")
local Verdict = require("../src")
local expect = require("./expect")

-- Builds just enough of a Roblox character for HumanoidBody to read.
local function createCharacter(z: number): (any, any)
	local position = (require("@lune/roblox").Vector3 :: any).new(0, 0, z)
	local humanoid: any = { Health = 100, WalkSpeed = 16, JumpPower = 50, JumpHeight = 7.2 }
	local rootPart = { Parent = true, Position = position, CFrame = { LookVector = position } }

	function humanoid.TakeDamage(self: any, amount: number)
		self.Health -= amount
	end

	function rootPart.IsA(): boolean
		return true
	end

	local character = { Parent = true }

	function character.FindFirstChildOfClass(): any
		return humanoid
	end

	function character.FindFirstChild(): any
		return rootPart
	end

	return character, humanoid
end

return {
	["other scripts cannot cancel a stun, and their values survive"] = function()
		local now = 0
		local combat = Verdict.new({
			attacks = { Slash = { damage = 10, stunTime = 1, windupTime = 0, hitAngle = 360 } },
			getBody = HumanoidBody.new,
			isPathClear = function()
				return true
			end,
			clock = function()
				return now
			end,
		})
		local attacker = createCharacter(0)
		local target, humanoid = createCharacter(5)

		combat:addFighter(attacker)
		combat:addFighter(target)
		combat:startAttack(attacker, "Slash")
		combat:resolveHit(attacker, target, "Slash")
		expect(humanoid.WalkSpeed, 0)
		expect(humanoid.JumpPower, 0)
		expect(humanoid.JumpHeight, 0)

		humanoid.WalkSpeed = 24
		humanoid.JumpPower = 70
		now = 0.5
		combat:update()
		expect(humanoid.WalkSpeed, 0, "Speed after sprinting mid-stun")
		expect(humanoid.JumpPower, 0, "Jump after another script changed it")

		now = 1.1
		combat:update()
		expect(humanoid.WalkSpeed, 24, "Speed after the stun")
		expect(humanoid.JumpPower, 70)
		expect(humanoid.JumpHeight, 7.2)
	end,
}
