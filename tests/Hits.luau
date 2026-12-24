--!strict
local Arena = require("./Arena")
local expect = require("./expect")

return {
	["a clean hit deals damage and stuns"] = function()
		local arena = Arena.new()
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5, -1)
		local verdict = arena.strike(attacker, target, "Slash")

		expect(verdict.outcome, "Hit")
		expect(verdict.damage, 10)
		expect(arena.getState(target).health, 90)
		expect(arena.getState(target).speedScale, 0, "Speed while stunned")
		expect(arena.combat:isStunned(target), true)

		arena.wait(0.31)
		expect(arena.combat:isStunned(target), false)
		expect(arena.getState(target).speedScale, 1, "Speed after the stun")
	end,

	["one swing hits each target once, but can hit several"] = function()
		local arena = Arena.new()
		local attacker = arena.addCharacter(0, 0)
		local first, second = arena.addCharacter(0, 5), arena.addCharacter(2, 5)

		expect(arena.strike(attacker, first, "Slash").outcome, "Hit")
		expect(arena.combat:resolveHit(attacker, first, "Slash").reason, "AlreadyHit")
		expect(arena.combat:resolveHit(attacker, second, "Slash").outcome, "Hit")
		expect(arena.getState(first).health, 90)
	end,

	["hits without a live swing are ignored"] = function()
		local arena = Arena.new()
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		expect(arena.combat:resolveHit(attacker, target, "Slash").reason, "NoActiveAttack")

		arena.combat:startAttack(attacker, "Slash")
		expect(arena.combat:resolveHit(attacker, target, "Smash").reason, "NoActiveAttack", "Another attack's name")

		arena.wait(0.4)
		expect(arena.combat:resolveHit(attacker, target, "Slash").reason, "NoActiveAttack", "After the window")
		expect(arena.getState(target).health, 100)
	end,

	["cooldowns and overlapping swings are refused"] = function()
		local arena = Arena.new()
		local attacker = arena.addCharacter(0, 0)
		local combat = arena.combat

		expect(combat:startAttack(attacker, "Slash"), true)
		expect(select(2, combat:startAttack(attacker, "Smash")), "AlreadyAttacking")

		arena.wait(0.45)
		expect(select(2, combat:startAttack(attacker, "Slash")), "OnCooldown")

		arena.wait(0.1)
		expect(combat:startAttack(attacker, "Slash"), true)
	end,

	["being stunned cancels a swing in progress"] = function()
		local arena = Arena.new()
		local first, second = arena.addCharacter(0, 0), arena.addCharacter(0, 5, -1)

		arena.combat:startAttack(second, "Slash")
		arena.strike(first, second, "Slash")

		expect(arena.combat:resolveHit(second, first, "Slash").reason, "NoActiveAttack")
		expect(select(2, arena.combat:startAttack(second, "Smash")), "Stunned")
	end,

	["impossible hits come back with a reason"] = function()
		local arena = Arena.new({
			canHit = function(_, target)
				return not target.isFriendly
			end,
		})
		local attacker = arena.addCharacter(0, 0)
		local distant, friend, corpse = arena.addCharacter(0, 50), arena.addCharacter(0, 5), arena.addCharacter(0, 4)
		local combat = arena.combat

		friend.isFriendly = true
		arena.getState(corpse).health = 0
		combat:startAttack(attacker, "Slash")

		expect(combat:resolveHit(attacker, distant, "Slash").reason, "OutOfRange")
		expect(combat:resolveHit(attacker, friend, "Slash").reason, "NotAllowed")
		expect(combat:resolveHit(attacker, corpse, "Slash").reason, "Dead")
		expect(combat:resolveHit(attacker, attacker, "Slash").reason, "SelfHit")
		expect(combat:resolveHit(attacker, {} :: any, "Slash").reason, "NotAFighter")
		expect(combat:resolveHit(attacker, friend, "Nope").reason, "UnknownAttack")
	end,

	["a broken canHit refuses the hit without stopping the hitbox"] = function()
		local arena = Arena.new({
			canHit = function()
				error("broken rule")
			end,
		})
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		expect(arena.strike(attacker, target, "Slash").reason, "NotAllowed")
		expect(arena.getState(target).health, 100)
	end,

	["a dodge avoids the whole swing"] = function()
		local arena = Arena.new()
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		arena.combat:grantInvincibility(target, 0.2)
		expect(arena.strike(attacker, target, "Slash").reason, "Invincible")

		arena.wait(0.25)
		expect(arena.combat:resolveHit(attacker, target, "Slash").reason, "AlreadyHit")
		expect(arena.getState(target).health, 100)
	end,

	["modifyDamage changes damage, and a broken one is survivable"] = function()
		local rule: any = function(damage: number)
			return damage * 2
		end
		local arena = Arena.new({
			modifyDamage = function(...)
				return rule(...)
			end,
		})
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		expect(arena.strike(attacker, target, "Slash").damage, 20)

		rule = function()
			return 0 / 0
		end
		arena.wait(1)
		expect(arena.strike(attacker, target, "Slash").damage, 10, "After returning NaN")

		rule = function()
			error("broken rule")
		end
		arena.wait(1)
		expect(arena.strike(attacker, target, "Slash").damage, 10, "After throwing")
	end,

	["damage reports the health really lost"] = function()
		local arena = Arena.new()
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		arena.getState(target).health = 4
		expect(arena.strike(attacker, target, "Slash").damage, 4)
	end,
}
