--!strict
-- One fighter's guard: raising it, losing it, and getting it back over time.
local Facing = require("./Facing")
local Types = require("./Types")

type GuardSettings = Types.GuardSettings

export type Guard = {
	settings: GuardSettings,
	amount: number,
	isRaised: boolean,
	parryUntil: number,
	nextParryAt: number,
	regenAt: number,
}

local Guard = {}

function Guard.new(settings: GuardSettings): Guard
	return {
		settings = settings,
		amount = settings.maxGuard,
		isRaised = false,
		parryUntil = 0,
		nextParryAt = 0,
		regenAt = 0,
	}
end

function Guard.raise(guard: Guard, now: number, opensParry: boolean)
	if guard.isRaised then
		return
	end

	guard.isRaised = true

	if opensParry and now >= guard.nextParryAt then
		guard.parryUntil = now + guard.settings.parryWindow
		guard.nextParryAt = now + guard.settings.parryCooldown
	end
end

function Guard.lower(guard: Guard)
	guard.isRaised = false
	guard.parryUntil = 0
end

function Guard.canParry(guard: Guard, now: number): boolean
	return guard.isRaised and now < guard.parryUntil
end

function Guard.covers(guard: Guard, position: Vector3, lookVector: Vector3, threat: Vector3): boolean
	return guard.isRaised and Facing.isInFront(position, lookVector, threat, guard.settings.blockAngle)
end

-- Takes guard away and returns true when the guard breaks.
function Guard.absorb(guard: Guard, guardDamage: number, now: number): boolean
	guard.amount -= guardDamage
	guard.regenAt = now + guard.settings.regenDelay

	if guard.amount > 0 then
		return false
	end

	Guard.lower(guard)
	guard.amount = guard.settings.maxGuard

	return true
end

function Guard.regenerate(guard: Guard, now: number, deltaTime: number)
	if now < guard.regenAt then
		return
	end

	-- Only the time after the delay counts, even when one long frame covers both.
	local regenTime = math.min(deltaTime, now - guard.regenAt)
	local scale = if guard.isRaised then guard.settings.blockingRegenScale else 1
	local regained = guard.settings.regenPerSecond * scale * regenTime

	guard.amount = math.min(guard.amount + regained, guard.settings.maxGuard)
end

return Guard
