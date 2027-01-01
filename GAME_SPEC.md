# Mine Meteors for Aliens

Theme: **Mine Meteors for Aliens**. Players train mining power, crack meteors in a shared crater, and roll captured aliens that sit in containment pods and generate StarDust.

## Core loop (Milestone 1)

1. **Train** — Stand on your plot's neon pad (`STAND TO TRAIN POWER`) to raise `MiningPower`.
2. **Mine** — Use the graybox LaserPickaxe on crater meteors. Power must meet the meteor's `MinPower`. Damage equals current `MiningPower`.
3. **3-Layer Alien Jackpot Roll** — When a meteor hits 0 HP, the server rolls **Tier + Mutation + Size**.
4. **Containment Pod Display** — The alien is added to inventory and auto-equipped into the first open pod (`Pod_1`..`Pod_4`) with a floating placeholder and billboard rate.
5. **Online / Offline StarDust** — Equipped aliens pay StarDust every second while you are in the server. If you leave and rejoin the **same server process**, elapsed time (capped) is paid at your last equipped rate.

Leaderstats: `StarDust` (starts at 0) and `MiningPower` (starts at 1). A starter pickaxe can mine **Pebble Meteor**.

## Rojo layout

| Filesystem | Roblox |
| --- | --- |
| `src/shared/` | `ReplicatedStorage.Shared` |
| `src/server/` | `ServerScriptService` |
| `src/client/` | `StarterPlayer.StarterPlayerScripts` |

`src/shared/Config/AlienConfig.luau` maps to `ReplicatedStorage.Shared.Config.AlienConfig`.

## Catalog (Milestone 1)

**Tiers:** Common Space Blob, Rare Three-Eyed Scout, Epic UFO Pilot, Mythic Void Xenomorph, Celestial Galaxy Overlord, Singularity Cosmic Devourer. Each has Weight, Color, BaseCashPerSec, Scale.

**Mutations:** Normal 1x, Radioactive 2.5x, Cyborg 5x, Void 12x, Cosmic 25x.

**Sizes:** Tiny 0.7x scale / 0.8x value, Normal 1x, Huge 2x scale / 3x value, Colossal 3.5x scale / 6x value.

**Payout:** `BaseCashPerSec * MutationMultiplier * SizeValueMultiplier`.

**Meteors:** Pebble Meteor, Iron Meteor, Plasma Meteor, Singularity Meteor. Each has MaxHP, MinPower, Color, Size, LuckBonus. LuckBonus biases the jackpot roll toward rarer layers.

A **Colossal Void Xenomorph** is tuned to about `$150/s`.

## World

If the map is missing, the server builds a dark circular **Crater** and **8 BasePlots**. Each plot has a spawn, a training pad, and four containment pods.

## RNG Juice / Sky Beams (Milestone 2)

Server-authoritative remotes in `ReplicatedStorage.Remotes` (`MeteorHit`, `AlienRolled`, `PowerTrained`) drive client-side feedback scaled by tier, mutation, and size via `src/shared/Config/RngJuiceConfig.luau`:

- **Sky Beams** — Rare+ (and Void/Cosmic/Colossal-boosted) cracks launch a dual-layer neon sky pillar with upward cosmic motes, expanding ground shockwave rings, and climbing halo rings on Mythic+ jackpots.
- **3-Layer Reveal & Pod Comet** — Cracked meteors burst into shatter shards and pop a glowing alien orb that arcs across the crater with a neon trail into its equipped Containment Pod (Epic+ and mutated pod aliens keep a subtle glow/aura).
- **Audio & Camera Impulse** — Local built-in `rbxasset://sounds/` cues scale from crisp chimes to reverbed multi-note arpeggios; subtle decaying camera shake, FOV punch, and bloom flash scale by rank (nearby crater players feel attenuated rumble on Mythic+ jackpots).
- **Compact HUD** — Single auto-fading top-center roll toast pill (local pulls + Mythic+ server broadcasts) and a tiny bottom-center status pill for training ticks and insufficient power.

## Future milestones

- Pickaxe / Luck Shop & Rebirths
- Cosmic Weather Events
- DataStore persistence (cross-server offline StarDust, inventory, and plots)
