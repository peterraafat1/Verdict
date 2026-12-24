--!strict
-- The timed effects on one fighter. Effects are plain data, so adding one needs no code here.
local Types = require("./Types")

type EffectDefinition = Types.EffectDefinition

type ActiveEffect = {
	definition: EffectDefinition,
	source: Model,
	stacks: number,
	endsAt: number,
	nextTickAt: number,
}

export type ActiveEffects = { [string]: ActiveEffect }
export type TickHandler = (effectName: string, source: Model, damage: number, stacks: number) -> ()

local ActiveEffects = {}

-- Applying an effect again restarts its duration and adds a stack, up to its limit.
function ActiveEffects.apply(
	effects: ActiveEffects,
	name: string,
	definition: EffectDefinition,
	source: Model,
	now: number
)
	local current = effects[name]

	if current then
		current.stacks = math.min(current.stacks + 1, definition.maxStacks or 1)
		current.source = source
		current.endsAt = now + definition.duration
		return
	end

	effects[name] = {
		definition = definition,
		source = source,
		stacks = 1,
		endsAt = now + definition.duration,
		nextTickAt = now + (definition.tickInterval or math.huge),
	}
end

function ActiveEffects.update(effects: ActiveEffects, now: number, onTick: TickHandler)
	-- A tick can kill the fighter and clear the list, so walk over a copy.
	for name, effect in table.clone(effects) do
		local definition = effect.definition

		-- A slow frame can cover several ticks, and each one still counts.
		while effects[name] == effect and effect.nextTickAt <= math.min(now, effect.endsAt) do
			effect.nextTickAt += definition.tickInterval :: number
			onTick(name, effect.source, (definition.damagePerTick or 0) * effect.stacks, effect.stacks)
		end

		if effects[name] == effect and now >= effect.endsAt then
			effects[name] = nil
		end
	end
end

function ActiveEffects.getSpeedScale(effects: ActiveEffects): number
	local scale = 1

	for _, effect in effects do
		scale *= effect.definition.speedScale or 1
	end

	return scale
end

return ActiveEffects
