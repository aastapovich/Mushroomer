# Mushroomer 🍄

> [Русская версия](README.md)

A 2D platformer built with **Godot 4.7** where the player defends a shop from waves of enemies.

## Gameplay

- The hero runs across the level, attacks with a sword and shoots a bow
- Enemies — mushrooms and skeletons — march toward the shop and attack it
- Monster houses periodically spawn skeletons and launch bombs
- Collect gold and diamonds
- Hero health and lives system
- Day/night cycle

## Enemies

| Enemy | Behavior |
|-------|----------|
| Mushroom | Patrols, chases and attacks the hero |
| Skeleton | Walks to the shop, attacks, retreats, repeats |
| Monster House | Launches bombs and spawns skeleton guards |

## Tech Stack

- **Godot 4.7** (Mobile)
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

1. Download [Godot 4.7](https://godotengine.org/)
2. Open the project folder via `Import`
3. Run the `game.tscn` scene
