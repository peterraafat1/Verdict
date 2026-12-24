# Customizing

## Attacks

Only `damage` is required. The rest falls back to `src/Config.luau`.

| Field | Default | Purpose |
| --- | --- | --- |
| `damage` | | Health taken by a clean hit |
| `guardDamage` | 20 | Guard taken by a blocked hit |
| `stunTime` | 0.3 | Stun on a clean hit, in seconds |
| `cooldown` | 0.5 | Time before the same attack can start again |
| `windupTime` | 0.1 | Delay before the attack can hit |
| `activeTime` | 0.3 | How long it can hit after the windup |
| `recoveryTime` | 0.1 | Time after that before the attacker can do anything else |
| `range` | 10 | Longest distance between the two characters, in studs |
| `hitAngle` | 180 | Width of the arc in front of the attacker. 360 hits all around |
| `blockedDamageScale` | 0 | Share of the damage that goes through a block |
| `canBeBlocked` | true | `false` makes a guard useless against it |
| `canBeParried` | true | `false` makes it safe from parries |
| `ignoresWalls` | false | `true` lets it hit through walls |
| `effects` | none | Effect names to apply |

An attack runs windup, then active, then recovery. `cooldown` counts from the start of the windup.

An attack with `canBeBlocked = false` can still be parried. Turn off both for a grab.

## Effects

An effect is data. No extra code is needed.

```lua
effects = {
	Poison = { duration = 6, tickInterval = 1, damagePerTick = 3, maxStacks = 2 },
	Chill = { duration = 2, speedScale = 0.5 },
}
```

Applying an effect again restarts its duration and adds a stack, up to `maxStacks`. Stacks multiply damage, not speed.

## Teams

```lua
canHit = function(attacker, target)
	local attackingPlayer = Players:GetPlayerFromCharacter(attacker)
	local targetPlayer = Players:GetPlayerFromCharacter(target)

	return not attackingPlayer or not targetPlayer or attackingPlayer.Team ~= targetPlayer.Team
end
```

If this function fails, Verdict logs a warning and refuses the hit.

## Armor and crits

```lua
modifyDamage = function(damage, context)
	local armor = context.target:GetAttribute("Armor") or 0

	return damage * (1 - armor)
end
```

If this function fails, Verdict logs a warning and uses the plain damage.

## Guard and parry

```lua
guard = { maxGuard = 150, parryWindow = 0.15, blockAngle = 180 }
```

| Field | Default |
| --- | --- |
| `maxGuard` | 100 |
| `regenPerSecond` | 20 |
| `regenDelay` | 2 |
| `blockingRegenScale` | 0 |
| `blockAngle` | 140 |
| `breakStunTime` | 1.5 |
| `parryWindow` | 0.2 |
| `parryCooldown` | 1 |
| `parryStunTime` | 1 |

The guard refills only while it is down. Set `blockingRegenScale` to `0.5` to refill at half speed while blocking.

## Stuns

```lua
stun = { maxChain = 3, immunityTime = 2, maxDrift = 30 }
```

| Field | Default | Purpose |
| --- | --- | --- |
| `maxChain` | 5 | Stuns in a row before the target becomes immune |
| `chainResetTime` | 1 | Time without a stun that starts the count again |
| `immunityTime` | 1.5 | How long the immunity lasts after the last stun |
| `maxDrift` | 12 | Studs a stunned character may move before being put back |

An immune target still takes damage and effects. A parry and a guard break always stun. Set `maxChain` to at least the length of your longest combo.

## Dodges

```lua
dodge = { invincibleTime = 0.35, cooldown = 1.5 }
```

## Cooldowns after a respawn

A new character starts with fresh cooldowns. To carry them over, tie them to the player.

```lua
getOwner = function(character)
	return Players:GetPlayerFromCharacter(character)
end
```

## Walls

A hit needs a clear line between the two characters. Parts with `CanCollide` off do not count, and neither do other fighters. Use `isPathClear` for your own rule.

## Custom rigs

Return your own body from `getBody` to use characters without a Humanoid. It needs eight functions: `exists`, `isAlive`, `getPosition`, `getLookVector`, `takeDamage`, `setSpeedScale`, `setCanJump` and `moveTo`. [HumanoidBody](../src/HumanoidBody.luau) is a complete example.
