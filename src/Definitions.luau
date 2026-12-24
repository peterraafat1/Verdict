--!strict
-- Checks the data handed to Verdict.new, so a typo fails at startup and not in the middle of a fight.
local Config = require("./Config")
local Types = require("./Types")

type Attack = Types.Attack
type AttackDefinition = Types.AttackDefinition
type EffectDefinition = Types.EffectDefinition
type Options = Types.Options
type Rules = Types.Rules

local ATTACK_FIELDS = {
	damage = "number",
	guardDamage = "number",
	stunTime = "number",
	cooldown = "number",
	windupTime = "number",
	activeTime = "number",
	recoveryTime = "number",
	range = "number",
	hitAngle = "number",
	blockedDamageScale = "number",
	canBeBlocked = "boolean",
	canBeParried = "boolean",
	ignoresWalls = "boolean",
	effects = "table",
}

local EFFECT_FIELDS = {
	duration = "number",
	tickInterval = "number",
	damagePerTick = "number",
	speedScale = "number",
	maxStacks = "number",
}

local Definitions = {}

local function checkFields(label: string, definition: any, allowedFields: { [string]: string })
	if type(definition) ~= "table" then
		error(`{label} must be a table, got {type(definition)}`, 0)
	end

	for field, value in definition do
		local expectedType = allowedFields[field]

		if not expectedType then
			error(`{label} has an unknown field "{field}"`, 0)
		end

		if type(value) ~= expectedType then
			error(`{label}.{field} must be a {expectedType}, got {type(value)}`, 0)
		end

		-- NaN fails every comparison, so "not >=" rejects it together with negatives.
		if expectedType == "number" and not (value >= 0 and value < math.huge) then
			error(`{label}.{field} must be zero or a positive number`, 0)
		end
	end
end

function Definitions.buildEffects(custom: { [string]: EffectDefinition }?): { [string]: EffectDefinition }
	local effects: { [string]: EffectDefinition } = table.clone(Config.effects) :: any

	for name, definition in custom or {} do
		effects[name] = definition
	end

	for name, definition in effects do
		local label = `Effect "{name}"`
		checkFields(label, definition, EFFECT_FIELDS)

		if not definition.duration or definition.duration == 0 then
			error(`{label} needs a duration above zero`, 0)
		end

		if definition.damagePerTick and (definition.tickInterval or 0) == 0 then
			error(`{label} deals damage, so it needs a tickInterval above zero`, 0)
		end

		if definition.maxStacks and definition.maxStacks < 1 then
			error(`{label}.maxStacks must be at least 1`, 0)
		end
	end

	return effects
end

function Definitions.buildAttacks(
	definitions: { [string]: AttackDefinition },
	effects: { [string]: EffectDefinition }
): { [string]: Attack }
	if type(definitions) ~= "table" then
		error("Verdict.new needs a table of attacks", 0)
	end

	local attacks: { [string]: Attack } = {}

	for name, definition in definitions do
		local label = `Attack "{name}"`
		checkFields(label, definition, ATTACK_FIELDS)

		if not definition.damage then
			error(`{label} needs a damage value`, 0)
		end

		for _, effectName in definition.effects or {} do
			if not effects[effectName] then
				error(`{label} uses an unknown effect "{effectName}"`, 0)
			end
		end

		local attack: any = table.clone(Config.attack)
		attack.effects = {}

		for field, value in definition :: any do
			attack[field] = value
		end

		attacks[name] = attack
	end

	return attacks
end

-- Fills one group of settings from the defaults, accepting only numbers that already exist there.
local function buildSettings(label: string, defaults: any, custom: { [string]: number }?): any
	local settings = table.clone(defaults)
	local allowedFields = {}

	for field in settings do
		allowedFields[field] = "number"
	end

	checkFields(label, custom or {}, allowedFields)

	for field, value in custom or {} do
		settings[field] = value
	end

	return settings
end

function Definitions.buildRules(options: Options): Rules
	local rules: Rules = {
		guard = buildSettings("Guard settings", Config.guard, options.guard),
		stun = buildSettings("Stun settings", Config.stun, options.stun),
		dodge = buildSettings("Dodge settings", Config.dodge, options.dodge),
	}

	if rules.guard.maxGuard == 0 then
		error("Guard settings.maxGuard must be above zero", 0)
	end

	if rules.stun.maxChain < 1 then
		error("Stun settings.maxChain must be at least 1", 0)
	end

	return rules
end

return Definitions
