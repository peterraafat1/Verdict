# Verdict

Verdict decides what a hit does in a Roblox combat game.

Your hitbox says "this player touched that player with HeavySlash". Verdict checks whether the hit is allowed, whether it was blocked, parried or dodged, applies the damage, stun and effects, and tells you exactly what happened.

It works next to the hitboxes and animations you already have.

## What you get

- Blocking with a guard meter, guard breaks and a protected angle
- Parries with a timing window, and a cooldown that stops block tapping
- Stuns that cancel attacks, with a break after several in a row
- Dodges with i-frames and a cooldown
- Windup, active and recovery time for every attack
- Bleed, Burn and Slow, plus your own effects written as plain data
- A clear reason for every hit that did not land
- Server-side checks for range, direction, walls, cooldowns, timing and repeated hits

## Install

Copy the `src` folder into `ReplicatedStorage` as a ModuleScript named `Verdict`, or add this repo to your Rojo project.

## Quick start

Run this on the server.

```lua
local Verdict = require(ReplicatedStorage.Verdict)

local combat = Verdict.new({
	attacks = {
		LightSlash = { damage = 8, effects = { "Bleed" } },
		HeavySlash = { damage = 25, guardDamage = 60, stunTime = 0.8, cooldown = 2 },
	},
})

combat:start()
combat:addFighter(character) -- For every character that can fight, after it has loaded

-- The player pressed attack
if combat:startAttack(character, "HeavySlash") then
	playAnimationAndHitbox()
end

-- Your hitbox touched someone
local verdict = combat:resolveHit(character, target, "HeavySlash")

if verdict.outcome == "Parried" then
	playParrySound()
end
```

You can call `resolveHit` on every frame of a hitbox. One swing hits each target only once.

## Outcomes

| Outcome | Meaning |
| --- | --- |
| `Hit` | Full damage, stun and effects |
| `Blocked` | The guard took it. Damage is scaled by `blockedDamageScale` |
| `GuardBroken` | The guard ran out, so the hit lands with a long stun |
| `Parried` | No damage, and the attacker is stunned |
| `Ignored` | Nothing happened. `verdict.reason` says why |

Reasons from `resolveHit`: `UnknownAttack`, `NotAFighter`, `SelfHit`, `Dead`, `NoActiveAttack`, `WindingUp`, `AlreadyHit`, `OutOfRange`, `OutsideAngle`, `BehindWall`, `NotAllowed`, `Invincible`.

Reasons from `startAttack`, `startDodge` and `setBlocking`: `NotAFighter`, `UnknownAttack`, `Dead`, `Stunned`, `Blocking`, `AlreadyAttacking`, `Recovering`, `OnCooldown`.

## Try the demo

```
rokit install
rojo build demo.project.json --output demo.rbxl
```

Open `demo.rbxl` and press Play. Five dummies stand still, block, parry, dodge and hide behind a wall.

The arena is a normal model you can edit in Studio. To add a dummy, copy one inside `Workspace.Arena.Dummies` and set its `Behavior` attribute to `Idle`, `Block`, `Parry` or `Dodge`.

Click for a light attack, `R` for a heavy one, hold `F` to block, `Q` to dodge.

## Learn more

- [API](docs/API.md): every method and option
- [Customizing](docs/Customizing.md): attacks, effects, teams, armor and custom rigs

## Good to know

- Verdict does not include hitboxes, animations, combos or lag compensation.
- A stun stops walking and jumping. A stunned character who still moves more than 12 studs is put back. If your knockback is longer, raise `stun.maxDrift`.
- Hits that arrive during `windupTime` are ignored, so start your hitbox after it.
- Effects keep ticking through i-frames.
- Verdict is not a full anti-cheat. Speed hacks and teleports outside a stun need their own checks.

## Tests

```
lune run tests/run
```

The rules run outside Studio against fake characters and a hand-moved clock.

## License

[MIT](LICENSE)
