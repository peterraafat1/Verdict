--!strict
-- A tiny stand-in for the game: fake characters and a clock the tests move by hand.
local roblox = require("@lune/roblox")

local Verdict = require("../src")

local Vector3 = roblox.Vector3 :: any

local Arena = {}

function Arena.new(options: any?)
	local arena = { now = 100, hasWall = false }
	local states: { [any]: any } = {}

	-- Tests about timing set their own windup and recovery. The rest hit right away.
	local settings = table.clone(options or {}) :: any
	settings.attacks = settings.attacks
		or {
			Slash = { damage = 10 },
			Smash = { damage = 30, guardDamage = 100, blockedDamageScale = 0.5, canBeParried = false },
			Grab = { damage = 5, canBeBlocked = false },
			Cut = { damage = 1, cooldown = 0, activeTime = 0.1, stunTime = 0, effects = { "Bleed" } },
			Chill = { damage = 1, stunTime = 0, effects = { "Slow" } },
		}
	settings.isPathClear = function()
		return not arena.hasWall
	end
	settings.clock = function()
		return arena.now
	end
	settings.getBody = function(character: any)
		local state = states[character]

		return if state then state.body else nil
	end

	for _, attack in settings.attacks do
		attack.windupTime = attack.windupTime or 0
		attack.recoveryTime = attack.recoveryTime or 0
		attack.hitAngle = attack.hitAngle or 360
	end

	local combat = Verdict.new(settings)
	arena.combat = combat

	-- Everyone looks toward +Z by default. x and z place the character on the ground.
	function arena.addCharacter(x: number, z: number, lookZ: number?): any
		local character = {}
		local state =
			{ health = 100, speedScale = 1, position = Vector3.new(x, 0, z), isPresent = true, canJump = true }

		state.body = {
			exists = function()
				return state.isPresent
			end,
			isAlive = function()
				return state.health > 0
			end,
			getPosition = function()
				return state.position
			end,
			getLookVector = function()
				return Vector3.new(0, 0, lookZ or 1)
			end,
			takeDamage = function(amount: number): number
				local dealt = math.min(amount, state.health)
				state.health -= dealt

				return dealt
			end,
			setSpeedScale = function(scale: number)
				state.speedScale = scale
			end,
			setCanJump = function(canJump: boolean)
				state.canJump = canJump
			end,
			moveTo = function(position: any)
				state.position = position
			end,
		}

		states[character] = state
		combat:addFighter(character :: any)

		return character
	end

	function arena.getState(character: any): any
		return states[character]
	end

	function arena.wait(seconds: number)
		arena.now += seconds
		combat:update()
	end

	-- Starts an attack and reports one touch, the way a hitbox would.
	function arena.strike(attacker: any, target: any, attackName: string): Verdict.Verdict
		local hasStarted, reason = combat:startAttack(attacker, attackName)
		assert(hasStarted, `Could not start {attackName}: {reason}`)

		return combat:resolveHit(attacker, target, attackName)
	end

	return arena
end

return Arena
