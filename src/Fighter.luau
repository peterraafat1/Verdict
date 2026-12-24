--!strict
-- Everything the engine remembers about one character.
local ActiveEffects = require("./ActiveEffects")
local CooldownBook = require("./CooldownBook")
local Guard = require("./Guard")
local Types = require("./Types")

type Attack = Types.Attack
type Body = Types.Body
type Reason = Types.Reason
type Rules = Types.Rules

type Swing = {
	attackName: string,
	startsAt: number,
	endsAt: number,
	recoversAt: number,
	hitTargets: { [Model]: boolean },
}

export type Fighter = {
	character: Model,
	body: Body,
	rules: Rules,
	guard: Guard.Guard,
	effects: ActiveEffects.ActiveEffects,
	swing: Swing?,
	owner: any,
	cooldowns: CooldownBook.Cooldowns,
	wantsBlock: boolean,
	invincibleUntil: number,
	stunnedUntil: number,
	stunCount: number,
	stunImmuneUntil: number,
	stunPosition: Vector3?,
	speedScale: number,
}

local Fighter = {}

function Fighter.new(character: Model, body: Body, rules: Rules, owner: any, cooldowns: CooldownBook.Cooldowns): Fighter
	return {
		character = character,
		body = body,
		rules = rules,
		guard = Guard.new(rules.guard),
		effects = {},
		swing = nil,
		owner = owner,
		cooldowns = cooldowns,
		wantsBlock = false,
		invincibleUntil = 0,
		stunnedUntil = 0,
		stunCount = 0,
		stunImmuneUntil = 0,
		stunPosition = nil,
		speedScale = 1,
	}
end

function Fighter.isStunned(fighter: Fighter, now: number): boolean
	return now < fighter.stunnedUntil
end

function Fighter.isInvincible(fighter: Fighter, now: number): boolean
	return now < fighter.invincibleUntil
end

-- Says what keeps a fighter from starting something new, or nil when they are free.
local function getBusyReason(fighter: Fighter, now: number): Reason?
	if not fighter.body.isAlive() then
		return "Dead"
	end

	if Fighter.isStunned(fighter, now) then
		return "Stunned"
	end

	local swing = fighter.swing

	if not swing or now >= swing.recoversAt then
		return nil
	end

	return if now < swing.endsAt then "AlreadyAttacking" else "Recovering"
end

-- Says why this attack cannot hit the target at this moment, or nil when it can.
function Fighter.getSwingProblem(fighter: Fighter, attackName: string, target: Model, now: number): Reason?
	local swing = fighter.swing

	if not swing or swing.attackName ~= attackName or now >= swing.endsAt then
		return "NoActiveAttack"
	end

	if now < swing.startsAt then
		return "WindingUp"
	end

	return if swing.hitTargets[target] then "AlreadyHit" else nil
end

function Fighter.markHit(fighter: Fighter, target: Model)
	if fighter.swing then
		fighter.swing.hitTargets[target] = true
	end
end

function Fighter.startSwing(fighter: Fighter, attackName: string, attack: Attack, now: number): (boolean, Reason?)
	local busyReason = getBusyReason(fighter, now)

	if busyReason then
		return false, busyReason
	end

	if fighter.guard.isRaised then
		return false, "Blocking"
	end

	if now < (fighter.cooldowns.attackReadyAt[attackName] or 0) then
		return false, "OnCooldown"
	end

	local startsAt = now + attack.windupTime
	local endsAt = startsAt + attack.activeTime

	fighter.swing = {
		attackName = attackName,
		startsAt = startsAt,
		endsAt = endsAt,
		recoversAt = endsAt + attack.recoveryTime,
		hitTargets = {},
	}
	fighter.cooldowns.attackReadyAt[attackName] = now + attack.cooldown

	return true, nil
end

function Fighter.startDodge(fighter: Fighter, now: number): (boolean, Reason?)
	local busyReason = getBusyReason(fighter, now)

	if busyReason then
		return false, busyReason
	end

	if now < fighter.cooldowns.dodgeReadyAt then
		return false, "OnCooldown"
	end

	local dodge = fighter.rules.dodge
	fighter.cooldowns.dodgeReadyAt = now + dodge.cooldown
	fighter.invincibleUntil = math.max(fighter.invincibleUntil, now + dodge.invincibleTime)

	return true, nil
end

-- Remembers the held button, so the guard can come up later if the fighter is busy right now.
function Fighter.setBlocking(fighter: Fighter, isBlocking: boolean, now: number): (boolean, Reason?)
	fighter.wantsBlock = isBlocking

	if not isBlocking then
		Guard.lower(fighter.guard)
		return true, nil
	end

	local busyReason = getBusyReason(fighter, now)

	if busyReason then
		return false, busyReason
	end

	Guard.raise(fighter.guard, now, true)

	return true, nil
end

-- A held block returns by itself, but without a parry. That has to be timed by hand.
function Fighter.resumeBlock(fighter: Fighter, now: number)
	if fighter.wantsBlock and not getBusyReason(fighter, now) then
		Guard.raise(fighter.guard, now, false)
	end
end

-- Cancels whatever the fighter was doing. A shorter stun never cuts a longer one.
function Fighter.stun(fighter: Fighter, duration: number, now: number)
	if duration <= 0 then
		return
	end

	fighter.stunnedUntil = math.max(fighter.stunnedUntil, now + duration)
	fighter.stunPosition = fighter.body.getPosition()
	fighter.swing = nil
	Guard.lower(fighter.guard)
	Fighter.refreshMovement(fighter, now)
end

-- Stuns from a hit, unless too many came in a row. Returns the stun that was really applied.
function Fighter.stunFromHit(fighter: Fighter, duration: number, now: number): number
	if duration <= 0 or now < fighter.stunImmuneUntil then
		return 0
	end

	local rules = fighter.rules.stun

	if now > fighter.stunnedUntil + rules.chainResetTime then
		fighter.stunCount = 0
	end

	Fighter.stun(fighter, duration, now)
	fighter.stunCount += 1

	if fighter.stunCount >= rules.maxChain then
		fighter.stunCount = 0
		fighter.stunImmuneUntil = fighter.stunnedUntil + rules.immunityTime
	end

	return duration
end

function Fighter.refreshMovement(fighter: Fighter, now: number)
	local isStunned = Fighter.isStunned(fighter, now)
	local scale = if isStunned then 0 else ActiveEffects.getSpeedScale(fighter.effects)

	fighter.body.setCanJump(not isStunned)

	-- While slowed or stunned, keep writing it, so a sprint script cannot undo the effect.
	if scale == 1 and fighter.speedScale == 1 then
		return
	end

	fighter.speedScale = scale
	fighter.body.setSpeedScale(scale)
end

-- Clients control their own movement, so a stunned fighter who gets too far is put back.
-- Falling is fine: only sideways and upward movement counts.
function Fighter.holdStunPosition(fighter: Fighter, now: number)
	local stunPosition = fighter.stunPosition

	if not stunPosition then
		return
	end

	if not Fighter.isStunned(fighter, now) then
		fighter.stunPosition = nil
		return
	end

	local position = fighter.body.getPosition()
	local offsetX, offsetZ = position.X - stunPosition.X, position.Z - stunPosition.Z
	local rise = math.max(position.Y - stunPosition.Y, 0)

	if math.sqrt(offsetX ^ 2 + offsetZ ^ 2 + rise ^ 2) > fighter.rules.stun.maxDrift then
		fighter.body.moveTo(stunPosition)
	end
end

-- Drops every timer and gives the character its normal movement back.
function Fighter.reset(fighter: Fighter, now: number)
	table.clear(fighter.effects)
	Guard.lower(fighter.guard)
	fighter.swing = nil
	fighter.wantsBlock = false
	fighter.invincibleUntil = 0
	fighter.stunnedUntil = 0
	fighter.stunCount = 0
	fighter.stunImmuneUntil = 0
	fighter.stunPosition = nil
	Fighter.refreshMovement(fighter, now)
end

return Fighter
