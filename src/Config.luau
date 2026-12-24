--!strict
-- Default numbers. Override them per attack, or through Verdict.new, instead of editing this file.
local Config = {}

Config.attack = table.freeze({
	guardDamage = 20,
	stunTime = 0.3,
	cooldown = 0.5,
	windupTime = 0.1,
	activeTime = 0.3,
	recoveryTime = 0.1,
	range = 10,
	hitAngle = 180, -- Full width of the arc in front of the attacker, in degrees
	blockedDamageScale = 0,
	canBeBlocked = true,
	canBeParried = true,
	ignoresWalls = false,
})

Config.guard = table.freeze({
	maxGuard = 100,
	regenPerSecond = 20,
	regenDelay = 2,
	blockingRegenScale = 0, -- Share of the regeneration kept while the guard is up
	blockAngle = 140, -- Full width of the protected arc, in degrees
	breakStunTime = 1.5,
	parryWindow = 0.2,
	parryCooldown = 1, -- Stops players from tapping block to parry everything
	parryStunTime = 1,
})

Config.stun = table.freeze({
	maxChain = 3, -- Stuns in a row before the target gets a break
	chainResetTime = 1,
	immunityTime = 1.5,
	maxDrift = 12, -- Studs a stunned character may move. Raise it for long knockback
})

Config.dodge = table.freeze({
	invincibleTime = 0.35,
	cooldown = 1.5,
})

Config.effects = table.freeze({
	Bleed = { duration = 4, tickInterval = 1, damagePerTick = 2, maxStacks = 3 },
	Burn = { duration = 3, tickInterval = 0.5, damagePerTick = 1.5 },
	Slow = { duration = 2, speedScale = 0.6 },
})

return Config
