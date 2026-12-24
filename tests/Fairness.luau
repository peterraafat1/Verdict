--!strict
-- The tricks players and exploiters reach for first.
local roblox = require("@lune/roblox")

local Arena = require("./Arena")
local expect = require("./expect")

local Vector3 = roblox.Vector3 :: any

return {
	["repeated stuns leave a gap to escape"] = function()
		local arena = Arena.new({ attacks = { Jab = { damage = 1, stunTime = 0.6, activeTime = 0.3 } } })
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)
		local freeMoments = 0

		for _ = 1, 40 do
			expect(arena.strike(attacker, target, "Jab").damage, 1, "Damage while immune")
			arena.wait(0.51)
			freeMoments += if arena.combat:isStunned(target) then 0 else 1
		end

		assert(freeMoments >= 10, `Only free {freeMoments} times out of 40`)
	end,

	["stuns far apart never build immunity"] = function()
		local arena = Arena.new()
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		for _ = 1, 10 do
			expect(arena.strike(attacker, target, "Slash").stunTime, 0.3)
			arena.getState(target).health = 100
			arena.wait(2)
		end
	end,

	["a parry stuns even an attacker who is immune"] = function()
		local arena = Arena.new({ stun = { maxChain = 1, immunityTime = 60 } })
		local first, second = arena.addCharacter(0, 0), arena.addCharacter(0, 5, -1)

		arena.strike(first, second, "Slash")
		arena.wait(1)
		arena.combat:setBlocking(first, true)

		expect(arena.strike(second, first, "Slash").outcome, "Parried")
		expect(arena.combat:isStunned(second), true)
	end,

	["dodging needs a free fighter and has a cooldown"] = function()
		local arena = Arena.new()
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)
		local combat = arena.combat

		expect(combat:startDodge(target), true)
		expect(select(2, combat:startDodge(target)), "OnCooldown")
		expect(arena.strike(attacker, target, "Slash").reason, "Invincible")

		arena.wait(2)
		arena.strike(attacker, target, "Slash")
		expect(select(2, combat:startDodge(target)), "Stunned")
		expect(select(2, combat:startDodge(attacker)), "AlreadyAttacking")
	end,

	["walls stop hits unless the attack ignores them"] = function()
		local arena = Arena.new({
			attacks = { Slash = { damage = 10 }, Quake = { damage = 10, ignoresWalls = true } },
		})
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		arena.hasWall = true
		expect(arena.strike(attacker, target, "Slash").reason, "BehindWall")
		arena.wait(1)
		expect(arena.strike(attacker, target, "Quake").outcome, "Hit")
	end,

	["attacks only reach what is in front"] = function()
		local arena = Arena.new({ attacks = { Slash = { damage = 10, hitAngle = 180 } } })
		local attacker = arena.addCharacter(0, 0)
		local ahead, behind = arena.addCharacter(0, 5), arena.addCharacter(0, -5)

		expect(arena.strike(attacker, behind, "Slash").reason, "OutsideAngle")
		expect(arena.combat:resolveHit(attacker, ahead, "Slash").outcome, "Hit")
	end,

	["an attack winds up, hits, then recovers"] = function()
		local arena = Arena.new({
			attacks = {
				Slow = { damage = 10, windupTime = 0.3, activeTime = 0.2, recoveryTime = 0.4 },
				Quick = { damage = 1 },
			},
		})
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)
		local combat = arena.combat

		expect(arena.strike(attacker, target, "Slow").reason, "WindingUp")
		arena.wait(0.35)
		expect(combat:resolveHit(attacker, target, "Slow").outcome, "Hit")
		arena.wait(0.2)
		expect(select(2, combat:startAttack(attacker, "Quick")), "Recovering")
		arena.wait(0.4)
		expect(combat:startAttack(attacker, "Quick"), true)
	end,

	["guard does not refill while it is held up"] = function()
		local arena = Arena.new()
		local attacker, defender = arena.addCharacter(0, 5), arena.addCharacter(0, 0)

		arena.combat:setBlocking(defender, true)
		arena.wait(0.5)
		arena.strike(attacker, defender, "Slash")
		arena.wait(10)
		expect((arena.combat:getGuard(defender)), 80)

		arena.combat:setBlocking(defender, false)
		arena.wait(0.5)
		expect((arena.combat:getGuard(defender)), 90)
	end,

	["a held block returns after a stun, without a parry"] = function()
		local arena = Arena.new()
		local attacker, defender = arena.addCharacter(0, 5), arena.addCharacter(0, 0)

		arena.strike(attacker, defender, "Slash")
		expect(select(2, arena.combat:setBlocking(defender, true)), "Stunned")
		arena.wait(0.6)
		expect(arena.strike(attacker, defender, "Slash").outcome, "Blocked")

		arena.combat:setBlocking(defender, false)
		arena.wait(0.6)
		expect(arena.strike(attacker, defender, "Slash").outcome, "Hit", "After letting go")
	end,

	["a stunned fighter cannot jump or run away"] = function()
		local arena = Arena.new({ attacks = { Slash = { damage = 10, stunTime = 1 } } })
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)
		local state = arena.getState(target)

		arena.strike(attacker, target, "Slash")
		expect(state.canJump, false)

		state.position = Vector3.new(0, 0, 12)
		arena.wait(0.1)
		expect(state.position.Z, 12, "Small knockback")

		state.position = Vector3.new(0, -50, 5)
		arena.wait(0.1)
		expect(state.position.Y, -50, "Falling")

		state.position = Vector3.new(0, 0, 60)
		arena.wait(0.1)
		expect(state.position.Z, 5, "Running away")

		arena.wait(1)
		state.position = Vector3.new(0, 0, 60)
		arena.wait(0.1)
		expect(state.position.Z, 60, "Free again")
		expect(state.canJump, true)
	end,

	["a game rule that waits cannot make one swing land twice"] = function()
		local arena = Arena.new({
			canHit = function()
				coroutine.yield()
				return true
			end,
		})
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		expect(arena.strike(attacker, target, "Slash").reason, "NotAllowed")
		expect(arena.combat:resolveHit(attacker, target, "Slash").reason, "NotAllowed")
		expect(arena.getState(target).health, 100)
	end,

	["a damage rule that waits falls back to the plain damage"] = function()
		local arena = Arena.new({
			modifyDamage = function()
				coroutine.yield()
				return 50
			end,
		})
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		expect(arena.strike(attacker, target, "Slash").damage, 10)
	end,

	["breaking a guard stuns through immunity"] = function()
		local arena = Arena.new({ stun = { maxChain = 1, immunityTime = 60 } })
		local attacker, defender = arena.addCharacter(0, 5), arena.addCharacter(0, 0)

		arena.strike(attacker, defender, "Slash")
		arena.wait(1)
		arena.combat:setBlocking(defender, true)

		local verdict = arena.strike(attacker, defender, "Smash")
		expect(verdict.outcome, "GuardBroken")
		expect(verdict.stunTime, 1.5)
		expect(arena.combat:isStunned(defender), true)
	end,

	["leaving combat does not clear cooldowns"] = function()
		local arena = Arena.new({ attacks = { Ultimate = { damage = 50, cooldown = 60 } } })
		local fighter = arena.addCharacter(0, 0)
		local combat = arena.combat

		combat:startAttack(fighter, "Ultimate")
		arena.wait(1)
		combat:removeFighter(fighter)
		combat:addFighter(fighter)
		expect(select(2, combat:startAttack(fighter, "Ultimate")), "OnCooldown")

		arena.wait(60)
		expect(combat:startAttack(fighter, "Ultimate"), true)
	end,

	["cooldowns follow the owner through a respawn"] = function()
		local arena = Arena.new({
			attacks = { Ultimate = { damage = 50, cooldown = 60 } },
			getOwner = function()
				return "Player"
			end,
		})
		local first = arena.addCharacter(0, 0)

		arena.combat:startAttack(first, "Ultimate")
		arena.getState(first).isPresent = false
		arena.wait(1)

		local second = arena.addCharacter(0, 0)
		expect(select(2, arena.combat:startAttack(second, "Ultimate")), "OnCooldown")
	end,

	["a five hit combo stuns to the end"] = function()
		local arena = Arena.new()
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		for hit = 1, 5 do
			expect(arena.strike(attacker, target, "Slash").stunTime, 0.3, `Hit {hit}`)
			arena.wait(0.51)
		end

		expect(arena.strike(attacker, target, "Slash").stunTime, 0, "Hit 6")
	end,
}
