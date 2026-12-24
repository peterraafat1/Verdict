# API

## `Verdict.new(options)`

Creates a combat instance. Mistakes in the data, such as a misspelled field, raise an error right away.

| Option | Type | Purpose |
| --- | --- | --- |
| `attacks` | `{ [string]: AttackDefinition }` | Required. Your attacks by name |
| `effects` | `{ [string]: EffectDefinition }` | Adds effects, or replaces a built-in one |
| `guard` | table | Overrides guard and parry numbers |
| `stun` | table | Overrides stun numbers |
| `dodge` | table | Overrides dodge numbers |
| `canHit` | `(attacker, target) -> boolean` | Return `false` for teammates or safe zones |
| `modifyDamage` | `(damage, context) -> number` | Crits, armor and buffs |
| `isPathClear` | `(from, to, ignored) -> boolean` | Replaces the wall check |
| `getBody` | `(character) -> Body?` | Supports rigs without a Humanoid |
| `getOwner` | `(character) -> any` | Who the cooldowns belong to. The character by default |
| `clock` | `() -> number` | Replaces `os.clock`, mostly for tests |

`canHit`, `modifyDamage`, `isPathClear` and `getOwner` must answer right away. If one waits, Verdict logs a warning and treats it as broken.

## Fighters

| Method | Returns |
| --- | --- |
| `combat:addFighter(character)` | `false` when the Humanoid or HumanoidRootPart is missing |
| `combat:removeFighter(character)` | Nothing. Restores the character's speed |

Characters removed from the game are cleaned up for you. Add the new character after each respawn. Removing and adding the same character keeps its cooldowns.

## Fighting

| Method | Returns |
| --- | --- |
| `combat:startAttack(character, attackName)` | `boolean, reason?` |
| `combat:resolveHit(attacker, target, attackName)` | A verdict |
| `combat:setBlocking(character, isBlocking)` | `boolean, reason?` |
| `combat:startDodge(character)` | `boolean, reason?` |
| `combat:grantInvincibility(character, seconds)` | `boolean, reason?` |

Send the block button to `setBlocking` both when it goes down and when it comes up. If the fighter is busy, it returns `false`, and a held block comes up as soon as they are free. That late block cannot parry.

`startDodge` checks stuns, attacks and its cooldown. `grantInvincibility` checks nothing, so keep it for spawn protection.

## Reading state

| Method | Returns |
| --- | --- |
| `combat:isStunned(character)` | `boolean` |
| `combat:getAttack(attackName)` | The attack with its defaults filled in |
| `combat:getGuard(character)` | `current, maximum` |

## Events

Both return a function that stops listening.

| Method | Runs when |
| --- | --- |
| `combat:onVerdict(callback)` | A hit was judged, including dodged ones. Other ignored hits stay silent |
| `combat:onEffectTick(callback)` | An effect ticked |

## Running

| Method | Purpose |
| --- | --- |
| `combat:start()` | Updates timers on every Heartbeat |
| `combat:update()` | Updates once, if you run your own loop |
| `combat:destroy()` | Stops everything and releases every fighter |

## The verdict

```lua
{
	outcome = "Hit",
	reason = nil,
	attacker = Model,
	target = Model,
	attackName = "HeavySlash",
	damage = 25, -- Health really lost, after ForceFields and overkill
	stunTime = 0.8, -- Zero during stun immunity. For a parry, this is the attacker's stun
	effects = { "Slow" },
}
```
