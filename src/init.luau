--!strict
-- Verdict decides what a hit does. Bring your own hitboxes and animations; it handles the rules.
local ActiveEffects = require("@self/ActiveEffects")
local CooldownBook = require("@self/CooldownBook")
local Definitions = require("@self/Definitions")
local Facing = require("@self/Facing")
local Fighter = require("@self/Fighter")
local GameRule = require("@self/GameRule")
local Guard = require("@self/Guard")
local HumanoidBody = require("@self/HumanoidBody")
local LineOfSight = require("@self/LineOfSight")
local Listeners = require("@self/Listeners")
local Types = require("@self/Types")

export type Outcome = Types.Outcome
export type Reason = Types.Reason
export type Attack = Types.Attack
export type AttackDefinition = Types.AttackDefinition
export type EffectDefinition = Types.EffectDefinition
export type Body = Types.Body
export type Verdict = Types.Verdict
export type EffectTick = Types.EffectTick
export type DamageContext = Types.DamageContext
export type Options = Types.Options

type FighterState = Fighter.Fighter

local Combat = {}
Combat.__index = Combat

export type Combat = typeof(setmetatable(
	{} :: {
		attacks: { [string]: Attack },
		effects: { [string]: EffectDefinition },
		rules: Types.Rules,
		canHit: ((attacker: Model, target: Model) -> boolean)?,
		modifyDamage: ((damage: number, context: DamageContext) -> number)?,
		isPathClear: (from: Vector3, to: Vector3, ignored: { Model }) -> boolean,
		getBody: (character: Model) -> Body?,
		getOwner: ((character: Model) -> any)?,
		clock: () -> number,
		fighters: { [Model]: FighterState },
		cooldownBook: CooldownBook.CooldownBook,
		verdictListeners: Listeners.Listeners<Verdict>,
		tickListeners: Listeners.Listeners<EffectTick>,
		lastUpdateAt: number,
		heartbeat: RBXScriptConnection?,
	},
	Combat
))

local function createCombat(options: Options): Combat
	local effects = Definitions.buildEffects(options.effects)
	local clock = options.clock or os.clock

	return setmetatable({
		attacks = Definitions.buildAttacks(options.attacks, effects),
		effects = effects,
		rules = Definitions.buildRules(options),
		canHit = options.canHit,
		modifyDamage = options.modifyDamage,
		isPathClear = options.isPathClear or LineOfSight.isClear,
		getBody = options.getBody or HumanoidBody.new,
		getOwner = options.getOwner,
		clock = clock,
		fighters = {},
		cooldownBook = {},
		verdictListeners = {},
		tickListeners = {},
		lastUpdateAt = clock(),
		heartbeat = nil :: RBXScriptConnection?,
	}, Combat)
end

-- Asks the game's own rule, such as teams. A broken rule refuses the hit.
local function isAllowed(combat: Combat, attacker: Model, target: Model): boolean
	local canHit = combat.canHit

	return not canHit or GameRule.ask("canHit", false, canHit, attacker, target) == true
end

-- Checks where the two characters stand: distance, direction and walls.
local function getPositionProblem(combat: Combat, attacker: FighterState, target: FighterState, attack: Attack): Reason?
	local attackerPosition = attacker.body.getPosition()
	local targetPosition = target.body.getPosition()

	if (attackerPosition - targetPosition).Magnitude > attack.range then
		return "OutOfRange"
	end

	if not Facing.isInFront(attackerPosition, attacker.body.getLookVector(), targetPosition, attack.hitAngle) then
		return "OutsideAngle"
	end

	if attack.ignoresWalls then
		return nil
	end

	local ignored = {}

	for character in combat.fighters do
		table.insert(ignored, character)
	end

	local isClear = GameRule.ask("isPathClear", false, combat.isPathClear, attackerPosition, targetPosition, ignored)

	return if isClear then nil else "BehindWall"
end

-- Checks everything that can throw a hit out before the target gets to defend.
local function findRejection(
	combat: Combat,
	attacker: FighterState?,
	target: FighterState?,
	attackName: string,
	now: number
): Reason?
	local attack = combat.attacks[attackName]

	if not attack then
		return "UnknownAttack"
	end

	if not attacker or not target then
		return "NotAFighter"
	end

	if attacker == target then
		return "SelfHit"
	end

	if not attacker.body.isAlive() or not target.body.isAlive() then
		return "Dead"
	end

	local swingProblem = Fighter.getSwingProblem(attacker, attackName, target.character, now)

	if swingProblem then
		return swingProblem
	end

	local positionProblem = getPositionProblem(combat, attacker, target, attack)

	if positionProblem then
		return positionProblem
	end

	return if isAllowed(combat, attacker.character, target.character) then nil else "NotAllowed"
end

-- Runs the game's own damage rule, and falls back to the plain number if that rule is broken.
local function getDamage(combat: Combat, verdict: Verdict, attack: Attack): number
	local modifyDamage = combat.modifyDamage

	if not modifyDamage then
		return attack.damage
	end

	local damage = GameRule.ask("modifyDamage", attack.damage, modifyDamage, attack.damage, {
		attacker = verdict.attacker,
		target = verdict.target,
		attackName = verdict.attackName,
		attack = attack,
	})

	if type(damage) ~= "number" or damage ~= damage then
		warn(`[Verdict] modifyDamage must return a number for "{verdict.attackName}"`)
		return attack.damage
	end

	return math.max(damage, 0)
end

local function decideOutcome(attacker: FighterState, target: FighterState, attack: Attack, now: number): Outcome
	local guard = target.guard
	local isCovered =
		Guard.covers(guard, target.body.getPosition(), target.body.getLookVector(), attacker.body.getPosition())

	if not isCovered then
		return "Hit"
	end

	if attack.canBeParried and Guard.canParry(guard, now) then
		return "Parried"
	end

	if not attack.canBeBlocked then
		return "Hit"
	end

	return if Guard.absorb(guard, attack.guardDamage, now) then "GuardBroken" else "Blocked"
end

-- Turns the outcome into real damage, stun and effects, and records what happened on the verdict.
local function applyOutcome(
	combat: Combat,
	verdict: Verdict,
	attacker: FighterState,
	target: FighterState,
	attack: Attack,
	now: number
)
	if verdict.outcome == "Parried" then
		verdict.stunTime = combat.rules.guard.parryStunTime
		Fighter.stun(attacker, verdict.stunTime, now)
		return
	end

	local damage = getDamage(combat, verdict, attack)

	if verdict.outcome == "Blocked" then
		verdict.damage = target.body.takeDamage(damage * attack.blockedDamageScale)
		return
	end

	verdict.damage = target.body.takeDamage(damage)

	if not target.body.isAlive() then
		Fighter.reset(target, now)
		return
	end

	for _, effectName in attack.effects do
		ActiveEffects.apply(target.effects, effectName, combat.effects[effectName], attacker.character, now)
		table.insert(verdict.effects, effectName)
	end

	if verdict.outcome == "GuardBroken" then
		-- Stun immunity must not turn a broken guard into a free refill.
		verdict.stunTime = math.max(attack.stunTime, combat.rules.guard.breakStunTime)
		Fighter.stun(target, verdict.stunTime, now)
	else
		verdict.stunTime = Fighter.stunFromHit(target, attack.stunTime, now)
	end

	Fighter.refreshMovement(target, now)
end

-- Registers a character. Returns false when it has no usable body yet.
function Combat.addFighter(self: Combat, character: Model): boolean
	if self.fighters[character] then
		return true
	end

	local body = self.getBody(character)

	if not body then
		return false
	end

	local getOwner = self.getOwner
	local owner = if getOwner then GameRule.ask("getOwner", nil, getOwner, character) else nil
	owner = owner or character

	local cooldowns = CooldownBook.open(self.cooldownBook, owner, self.clock())
	self.fighters[character] = Fighter.new(character, body, self.rules, owner, cooldowns)

	return true
end

function Combat.removeFighter(self: Combat, character: Model)
	local fighter = self.fighters[character]

	if not fighter then
		return
	end

	local now = self.clock()
	self.fighters[character] = nil
	CooldownBook.close(self.cooldownBook, fighter.owner, now)

	if fighter.body.exists() then
		Fighter.reset(fighter, now)
	end
end

-- Opens the window in which this attack may hit. Call it when the server accepts the swing.
function Combat.startAttack(self: Combat, character: Model, attackName: string): (boolean, Reason?)
	local fighter = self.fighters[character]
	local attack = self.attacks[attackName]

	if not fighter then
		return false, "NotAFighter"
	end

	if not attack then
		return false, "UnknownAttack"
	end

	return Fighter.startSwing(fighter, attackName, attack, self.clock())
end

-- Judges one hit reported by a hitbox. Safe to call every frame: a swing hits each target once.
function Combat.resolveHit(self: Combat, attackerCharacter: Model, targetCharacter: Model, attackName: string): Verdict
	local now = self.clock()
	local attacker = self.fighters[attackerCharacter]
	local target = self.fighters[targetCharacter]

	local verdict: Verdict = {
		outcome = "Ignored",
		reason = findRejection(self, attacker, target, attackName, now),
		attacker = attackerCharacter,
		target = targetCharacter,
		attackName = attackName,
		damage = 0,
		stunTime = 0,
		effects = {},
	}

	if verdict.reason then
		return verdict
	end

	local attack = self.attacks[attackName]
	Fighter.markHit(attacker, targetCharacter)

	-- A dodge uses up the swing too, or a lingering hitbox would land as soon as it ends.
	if Fighter.isInvincible(target, now) then
		verdict.reason = "Invincible"
	else
		verdict.outcome = decideOutcome(attacker, target, attack, now)
		applyOutcome(self, verdict, attacker, target, attack, now)
	end

	Listeners.notify(self.verdictListeners, verdict)

	return verdict
end

-- Follows the block button. If the fighter is busy, a held block comes up as soon as they are free.
function Combat.setBlocking(self: Combat, character: Model, isBlocking: boolean): (boolean, Reason?)
	local fighter = self.fighters[character]

	if not fighter then
		return false, "NotAFighter"
	end

	return Fighter.setBlocking(fighter, isBlocking, self.clock())
end

-- Starts a dodge if the fighter is free to. Moving the character is up to the game.
function Combat.startDodge(self: Combat, character: Model): (boolean, Reason?)
	local fighter = self.fighters[character]

	if not fighter then
		return false, "NotAFighter"
	end

	return Fighter.startDodge(fighter, self.clock())
end

-- Gives i-frames with no questions asked, for spawn protection and cutscenes. Players dodge with startDodge.
function Combat.grantInvincibility(self: Combat, character: Model, duration: number): (boolean, Reason?)
	local fighter = self.fighters[character]

	if not fighter then
		return false, "NotAFighter"
	end

	fighter.invincibleUntil = math.max(fighter.invincibleUntil, self.clock() + duration)

	return true, nil
end

-- Returns the attack with every default filled in, so animations can follow its timing.
function Combat.getAttack(self: Combat, attackName: string): Attack?
	return self.attacks[attackName]
end

function Combat.isStunned(self: Combat, character: Model): boolean
	local fighter = self.fighters[character]

	return fighter ~= nil and Fighter.isStunned(fighter, self.clock())
end

-- Returns the current guard and its maximum, ready for a UI bar.
function Combat.getGuard(self: Combat, character: Model): (number, number)
	local fighter = self.fighters[character]

	return if fighter then fighter.guard.amount else 0, self.rules.guard.maxGuard
end

-- Runs for every judged hit. Returns a function that stops listening.
function Combat.onVerdict(self: Combat, callback: (Verdict) -> ()): () -> ()
	return Listeners.add(self.verdictListeners, callback)
end

-- Runs whenever an effect such as Bleed deals damage. Returns a function that stops listening.
function Combat.onEffectTick(self: Combat, callback: (EffectTick) -> ()): () -> ()
	return Listeners.add(self.tickListeners, callback)
end

-- Moves timers forward. start() calls this for you every frame.
function Combat.update(self: Combat)
	local now = self.clock()
	local deltaTime = now - self.lastUpdateAt
	self.lastUpdateAt = now

	-- Listeners may add or remove fighters, so walk over a copy.
	for character, fighter in table.clone(self.fighters) do
		if not fighter.body.exists() then
			self:removeFighter(character)
			continue
		end

		if not fighter.body.isAlive() then
			Fighter.reset(fighter, now)
			continue
		end

		ActiveEffects.update(fighter.effects, now, function(effectName, source, damage, stacks)
			local damageDealt = fighter.body.takeDamage(damage)

			if not fighter.body.isAlive() then
				Fighter.reset(fighter, now)
			end

			Listeners.notify(self.tickListeners, {
				effectName = effectName,
				source = source,
				target = character,
				damage = damageDealt,
				stacks = stacks,
			})
		end)

		-- The tick may have been deadly.
		if not fighter.body.isAlive() then
			continue
		end

		Guard.regenerate(fighter.guard, now, deltaTime)
		Fighter.resumeBlock(fighter, now)
		Fighter.holdStunPosition(fighter, now)
		Fighter.refreshMovement(fighter, now)
	end
end

function Combat.start(self: Combat)
	if self.heartbeat then
		return
	end

	self.lastUpdateAt = self.clock()
	self.heartbeat = game:GetService("RunService").Heartbeat:Connect(function()
		self:update()
	end)
end

function Combat.destroy(self: Combat)
	if self.heartbeat then
		self.heartbeat:Disconnect()
		self.heartbeat = nil
	end

	for character in table.clone(self.fighters) do
		self:removeFighter(character)
	end

	table.clear(self.cooldownBook)
	table.clear(self.verdictListeners)
	table.clear(self.tickListeners)
end

return { new = createCombat }
