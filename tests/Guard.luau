--!strict
local Arena = require("./Arena")
local expect = require("./expect")

return {
	["a raised guard blocks from the front and not from behind"] = function()
		local arena = Arena.new()
		local front, back = arena.addCharacter(0, 5), arena.addCharacter(0, -5)
		local defender = arena.addCharacter(0, 0)

		arena.combat:setBlocking(defender, true)
		arena.wait(0.5)

		local verdict = arena.strike(front, defender, "Slash")
		expect(verdict.outcome, "Blocked")
		expect(verdict.damage, 0)
		expect((arena.combat:getGuard(defender)), 80)
		expect(arena.strike(back, defender, "Slash").outcome, "Hit")
	end,

	["an early block parries and stuns the attacker"] = function()
		local arena = Arena.new()
		local attacker, defender = arena.addCharacter(0, 5), arena.addCharacter(0, 0)

		arena.combat:setBlocking(defender, true)
		expect(arena.strike(attacker, defender, "Slash").outcome, "Parried")
		expect(arena.combat:isStunned(attacker), true)
		expect(arena.getState(defender).health, 100)
		expect((arena.combat:getGuard(defender)), 100)
	end,

	["tapping block does not reopen the parry window"] = function()
		local arena = Arena.new()
		local attacker, defender = arena.addCharacter(0, 5), arena.addCharacter(0, 0)

		arena.combat:setBlocking(defender, true)
		arena.wait(0.3)
		arena.combat:setBlocking(defender, false)
		arena.combat:setBlocking(defender, true)

		expect(arena.strike(attacker, defender, "Slash").outcome, "Blocked")
	end,

	["unparryable attacks are blocked, unblockable ones land"] = function()
		local arena = Arena.new({
			attacks = {
				Heavy = { damage = 10, blockedDamageScale = 0.5, canBeParried = false },
				Grab = { damage = 5, canBeBlocked = false },
			},
		})
		local first, second = arena.addCharacter(0, 5), arena.addCharacter(1, 5)
		local defender = arena.addCharacter(0, 0)

		arena.combat:setBlocking(defender, true)
		arena.wait(0.1)

		local blocked = arena.strike(first, defender, "Heavy")
		expect(blocked.outcome, "Blocked")
		expect(blocked.damage, 5, "Chip damage")

		arena.wait(0.5)
		expect(arena.strike(second, defender, "Grab").outcome, "Hit")
	end,

	["an empty guard breaks, stuns, then refills"] = function()
		local arena = Arena.new()
		local attacker, defender = arena.addCharacter(0, 5), arena.addCharacter(0, 0)

		arena.combat:setBlocking(defender, true)
		local verdict = arena.strike(attacker, defender, "Smash")

		expect(verdict.outcome, "GuardBroken")
		expect(verdict.damage, 30)
		expect(verdict.stunTime, 1.5)
		expect(select(2, arena.combat:setBlocking(defender, true)), "Stunned")
		expect((arena.combat:getGuard(defender)), 100)
	end,

	["guard comes back only after the delay"] = function()
		local arena = Arena.new()
		local attacker, defender = arena.addCharacter(0, 5), arena.addCharacter(0, 0)

		arena.combat:setBlocking(defender, true)
		arena.wait(0.5)
		arena.strike(attacker, defender, "Slash")
		arena.combat:setBlocking(defender, false)

		arena.wait(1.9)
		expect((arena.combat:getGuard(defender)), 80)
		arena.wait(0.6)
		expect((arena.combat:getGuard(defender)), 90)
		arena.wait(10)
		expect((arena.combat:getGuard(defender)), 100)
	end,

	["nobody can attack while blocking"] = function()
		local arena = Arena.new()
		local fighter = arena.addCharacter(0, 0)

		arena.combat:setBlocking(fighter, true)
		expect(select(2, arena.combat:startAttack(fighter, "Slash")), "Blocking")

		arena.combat:setBlocking(fighter, false)
		expect(arena.combat:startAttack(fighter, "Slash"), true)
		expect(select(2, arena.combat:setBlocking(fighter, true)), "AlreadyAttacking")
	end,
}
