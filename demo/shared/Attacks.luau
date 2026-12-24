--!strict
-- The two demo attacks. The server judges with them and the client only reads their names.
local Verdict = require(game:GetService("ReplicatedStorage").Verdict)

local Attacks: { [string]: Verdict.AttackDefinition } = {
	LightSlash = {
		damage = 8,
		cooldown = 0.45,
		windupTime = 0.08,
		activeTime = 0.2,
		effects = { "Bleed" },
	},

	HeavySlash = {
		damage = 25,
		guardDamage = 60,
		stunTime = 0.8,
		cooldown = 2,
		windupTime = 0.35,
		activeTime = 0.3,
		recoveryTime = 0.4,
		blockedDamageScale = 0.2,
		effects = { "Slow" },
	},
}

return Attacks
