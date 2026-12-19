# Mushroomer 🍄

> [Русская версия](README.md)

A 2D platformer built with **Godot 4.8** where the player defends a shop from waves of enemies.

## Gameplay

- The hero runs across the level, attacks with a sword and shoots a bow
- Enemies — mushrooms and skeletons — march toward the shop and attack it
- Monster houses periodically spawn skeletons and launch bombs
- Magic ball (`Q`) — costs 1 diamond
- Magic laser (`E`) — a gift of the Moon Orb, unlocked when the first monster house falls. One charge per night; a shot costs 10 ⭐ and burns every skeleton near the shop
- Trading at the shop (`F`): sword and repairs for gold, health and walls for bones, diamonds; tickets 🎫 (earned by repelling a siege) buy a spare laser charge or a life
- Defeat if the shop is destroyed
- Night siege: every night a wave of skeletons marches on the shop from both edges of the map, growing each night
- Guidance: current goal and time until night in the top left, arrows at the screen edges to the shop, monster houses and the King
- First-day tutorial; controls are listed in the main menu and the pause menu
- Collect gold and diamonds
- Rare hearts dropped by enemies: red gives the hero a life, gold with a house repairs the shop
- Magnet 🧲 — a rare drop: for 20 seconds coins and diamonds fly to the hero. The shop extends it up to 30 seconds
- Hero health and lives system
- Day/night cycle: moon and blue rays at night, a reddish sun and yellow rays by day

## Enemies

| Enemy | Behavior |
|-------|----------|
| Mushroom | Patrols, chases and attacks the hero |
| Skeleton | Walks to the shop, attacks, retreats, repeats |
| Monster House | Launches bombs and spawns skeleton guards. Its life is a green heart hidden in the nearby tree; left alone, the house slowly heals |
| Skeleton King | Boss. Arrives once both houses are destroyed. Attacks the shop and the hero, summons guards, enrages at half health |

## Sound and Music

The files live in `Assets/Sound` and have Russian names: to replace a sound, drop in your own file with the same name. Per-sound volume is set in `Globals/sounds.gd`, overall volume in Settings → Sound (main menu and pause menu).

All sounds and music come from OpenGameArt.org under CC0. Authors: artisticdude, rubberduck, Colodical, AntumDeluge, syncopika, cynicmusic, Emma_MA, Juhani Junkala (SubspaceAudio).
## Tech Stack

- **Godot 4.8** (Mobile)
- GDScript
- State machine AI for mobs
- Signal architecture (Autoload `Signals`)
- AnimationPlayer + AnimatedSprite2D
- CPUParticles2D, PointLight2D

## Project Structure

```
Player/       — hero, bullet
Mobs/         — mushroom, skeleton, HP bar
Building/     — shop, monster house, projectile
Collect/      — gold, diamond
UI/           — HUD, main menu, pause menu
Globals/      — global signals, global variables
BG/           — parallax background
```

## How to Run

1. Download [Godot 4.8](https://godotengine.org/)
2. Open the project folder via `Import`
3. Run the `game.tscn` scene
