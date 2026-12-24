--!strict
export type Outcome = "Hit" | "Blocked" | "GuardBroken" | "Parried" | "Ignored"

export type Reason =
	"UnknownAttack"
	| "NotAFighter"
	| "Dead"
	| "Stunned"
	| "Blocking"
	| "OnCooldown"
	| "AlreadyAttacking"
	| "Recovering"
	| "NoActiveAttack"
	| "WindingUp"
	| "AlreadyHit"
	| "SelfHit"
	| "OutOfRange"
	| "OutsideAngle"
	| "BehindWall"
	| "NotAllowed"
	| "Invincible"

-- What game code writes. Everything except damage falls back to Config.attack.
export type AttackDefinition = {
	damage: number,
	guardDamage: number?,
	stunTime: number?,
	cooldown: number?,
	windupTime: number?,
	activeTime: number?,
	recoveryTime: number?,
	range: number?,
	hitAngle: number?,
	blockedDamageScale: number?,
	canBeBlocked: boolean?,
	canBeParried: boolean?,
	ignoresWalls: boolean?,
	effects: { string }?,
}

-- The same attack once every default has been filled in.
export type Attack = {
	damage: number,
	guardDamage: number,
	stunTime: number,
	cooldown: number,
	windupTime: number,
	activeTime: number,
	recoveryTime: number,
	range: number,
	hitAngle: number,
	blockedDamageScale: number,
	canBeBlocked: boolean,
	canBeParried: boolean,
	ignoresWalls: boolean,
	effects: { string },
}

export type EffectDefinition = {
	duration: number,
	tickInterval: number?,
	damagePerTick: number?,
	speedScale: number?,
	maxStacks: number?,
}

-- The only view the engine has of a character, so any rig can take part in combat.
export type Body = {
	exists: () -> boolean,
	isAlive: () -> boolean,
	getPosition: () -> Vector3,
	getLookVector: () -> Vector3,
	-- Returns the health that was really lost.
	takeDamage: (amount: number) -> number,
	setSpeedScale: (scale: number) -> (),
	setCanJump: (canJump: boolean) -> (),
	moveTo: (position: Vector3) -> (),
}

export type Verdict = {
	outcome: Outcome,
	reason: Reason?,
	attacker: Model,
	target: Model,
	attackName: string,
	damage: number,
	stunTime: number,
	effects: { string },
}

export type EffectTick = {
	effectName: string,
	source: Model,
	target: Model,
	damage: number,
	stacks: number,
}

export type DamageContext = {
	attacker: Model,
	target: Model,
	attackName: string,
	attack: Attack,
}

export type GuardSettings = {
	maxGuard: number,
	regenPerSecond: number,
	regenDelay: number,
	blockingRegenScale: number,
	blockAngle: number,
	breakStunTime: number,
	parryWindow: number,
	parryCooldown: number,
	parryStunTime: number,
}

export type StunSettings = {
	maxChain: number,
	chainResetTime: number,
	immunityTime: number,
	maxDrift: number,
}

export type DodgeSettings = {
	invincibleTime: number,
	cooldown: number,
}

export type Rules = {
	guard: GuardSettings,
	stun: StunSettings,
	dodge: DodgeSettings,
}

export type Options = {
	attacks: { [string]: AttackDefinition },
	effects: { [string]: EffectDefinition }?,
	guard: { [string]: number }?,
	stun: { [string]: number }?,
	dodge: { [string]: number }?,
	canHit: ((attacker: Model, target: Model) -> boolean)?,
	modifyDamage: ((damage: number, context: DamageContext) -> number)?,
	isPathClear: ((from: Vector3, to: Vector3, ignored: { Model }) -> boolean)?,
	getBody: ((character: Model) -> Body?)?,
	getOwner: ((character: Model) -> any)?,
	clock: (() -> number)?,
}

return nil
