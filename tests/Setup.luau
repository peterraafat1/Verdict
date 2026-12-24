--!strict
local Arena = require("./Arena")
local Verdict = require("../src")
local expect = require("./expect")

local function expectSetupError(options: any, fragment: string)
	local succeeded, message = pcall(Verdict.new, options)

	expect(succeeded, false, "Setup success")
	assert(string.find(tostring(message), fragment, 1, true), `Unclear message: {message}`)
end

return {
	["mistakes in the data fail at startup"] = function()
		expectSetupError({ attacks = { Slash = { damge = 5 } } }, 'unknown field "damge"')
		expectSetupError({ attacks = { Slash = {} } }, "needs a damage value")
		expectSetupError({ attacks = { Slash = { damage = -1 } } }, "zero or a positive number")
		expectSetupError({ attacks = { Slash = { damage = 0 / 0 } } }, "zero or a positive number")
		expectSetupError({ attacks = { Slash = { damage = 1, effects = { "Freeze" } } } }, 'unknown effect "Freeze"')
		expectSetupError({ attacks = {}, effects = { Acid = { duration = 1, damagePerTick = 1 } } }, "tickInterval")
		expectSetupError({ attacks = {}, guard = { maxGaurd = 5 } }, 'unknown field "maxGaurd"')
	end,

	["listeners hear verdicts until they disconnect"] = function()
		local arena = Arena.new()
		local attacker, target = arena.addCharacter(0, 0), arena.addCharacter(0, 5)
		local heard = 0

		arena.combat:onVerdict(function()
			error("a broken listener")
		end)
		local disconnect = arena.combat:onVerdict(function()
			heard += 1
		end)

		arena.strike(attacker, target, "Slash")
		disconnect()
		arena.wait(1)
		arena.strike(attacker, target, "Slash")

		expect(heard, 1)
	end,

	["fighters leave when removed or gone from the game"] = function()
		local arena = Arena.new()
		local first, second = arena.addCharacter(0, 0), arena.addCharacter(0, 5)

		arena.strike(first, second, "Chill")
		arena.combat:removeFighter(second)
		expect(arena.getState(second).speedScale, 1, "Speed after leaving")

		arena.getState(first).isPresent = false
		arena.wait(0.1)
		expect(select(2, arena.combat:startAttack(first, "Slash")), "NotAFighter")
	end,

	["characters without a body are refused"] = function()
		local arena = Arena.new()

		expect(arena.combat:addFighter({} :: any), false)
	end,
}
