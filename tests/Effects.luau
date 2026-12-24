--!strict
local Arena = require("./Arena")
local expect = require("./expect")

return {
	["bleed ticks for its whole duration and then stops"] = function()
		local arena = Arena.new()
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		arena.strike(attacker, target, "Cut")
		expect(arena.getState(target).health, 99)

		for _ = 1, 100 do
			arena.wait(0.1)
		end

		expect(arena.getState(target).health, 91, "Four ticks of two")
	end,

	["a long frame still counts every tick"] = function()
		local arena = Arena.new()
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		arena.strike(attacker, target, "Cut")
		arena.wait(60)
		expect(arena.getState(target).health, 91)
	end,

	["bleed stacks up to its limit"] = function()
		local arena = Arena.new()
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)
		local stacks = 0

		arena.combat:onEffectTick(function(tick)
			stacks = tick.stacks
		end)

		for _ = 1, 5 do
			arena.strike(attacker, target, "Cut")
			arena.wait(0.11)
		end

		arena.wait(1)
		expect(stacks, 3)
	end,

	["slow lowers speed and gives it back"] = function()
		local arena = Arena.new()
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		arena.strike(attacker, target, "Chill")
		expect(arena.getState(target).speedScale, 0.6)
		arena.wait(2.1)
		expect(arena.getState(target).speedScale, 1)
	end,

	["a deadly tick clears everything on the target"] = function()
		local arena = Arena.new()
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)
		local ticks = 0

		arena.combat:onEffectTick(function()
			ticks += 1
		end)
		arena.getState(target).health = 2
		arena.strike(attacker, target, "Cut")
		arena.wait(60)

		expect(arena.getState(target).health, 0)
		expect(ticks, 1)
	end,

	["custom effects work as plain data"] = function()
		local arena = Arena.new({
			attacks = { Spit = { damage = 0, effects = { "Poison" } } },
			effects = { Poison = { duration = 2, tickInterval = 0.5, damagePerTick = 5, speedScale = 0.8 } },
		})
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		arena.strike(attacker, target, "Spit")
		arena.wait(1)
		expect(arena.getState(target).health, 90)
		expect(arena.getState(target).speedScale, 0.8)
	end,
}
