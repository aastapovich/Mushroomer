# Mushroomer 🍄

> [Русская версия](README.md)

A 2D platformer built with **Godot 4.8** where the player defends an Emporium from waves of enemies.

## Gameplay

- The hero, a bearded mushroom picker in bast shoes, runs across the level, strikes with a stick, hides behind a wicker basket and hurls magic balls out of it
- Enemies — mushrooms and skeletons — march toward the Emporium and attack it
- Monster houses periodically spawn skeletons and launch bombs
- The monster house and the King's lair randomly swap sides in every new game; the layout is kept in the save (`shuffle_houses` on the `Game` node)
- Mycelia: silhouettes of green mushrooms in the forest. They breathe poisonous fog: low and narrow by day, glowing and at full strength at night. Inside it the hero barely walks and attacks slower, sliding still works. The fog swells and ebbs to about half its width, so timing helps. One on the left and two on the right from day 2, one more on each side from day 4 (`MYCELIA` in `game.gd`, `Building/mycelium.gd`)
- Magic ball (`Q`) — flung out of the basket like water from a bucket, costs 1 diamond. A bigger basket from the Emporium adds balls in a fan (up to six) and range; the first ball deals 60, the others 20
- Magic laser (`E`) — a gift of the Moon Orb, unlocked when the first monster house falls. A ball grows on the tip of the stick, the hero slams it into the ground and a beam shoots both ways. One charge per night; a shot costs 10 ⭐ and burns every skeleton near the Emporium
- Three difficulty levels, chosen before a new game; the numbers are the `DIFFICULTY` table in `Globals/balance.gd`
- Slide (`S` while moving) takes half of a skeleton's health while the hero slips past; can be upgraded at the Emporium
- Combat feedback (the `Juice/` folder): hit-stop and camera shake, sparks, damage numbers, skeletons bursting into bones, a hit streak counter. Shake and flash strength is in Settings → Combat, 0 turns it off
- Three-hit combo: mash attack and every strike still lands
- Trading at the Emporium (`F`): three tabs — Skills, Weapons, Emporium (switch with `A` and `D`). Stick, basket, magnet and blue diamonds for gold; health, slide, long throw, walls and repairs for bones; a spare laser charge, a life and top upgrade levels for red diamonds (earned by repelling sieges and destroying monster houses). Once the King's army is beaten, the Emporium tab adds an exchange of bones for gold and red diamonds at a poor rate. All prices, upgrade steps and income live in one table: `Globals/balance.gd`
- The Emporium looks better with every rebuild: from a ramshackle thatched hut to a carved tower house with a golden rooster, six looks in all (`tools/shop/shop_levels.py`)
- Two languages, English and Russian: Settings → Язык · Language (`Globals/lang.gd`, `Globals/english.gd`)
- Any screen from 4:3 to 32:9
- Defeat if the Emporium is destroyed
- Night siege: every night a wave of skeletons marches on the Emporium from both edges of the map, growing each night. The night lasts 90 seconds and the wave comes in two parts with a breather; skeletons set out in the evening and reach the Emporium as the night begins
- Upgrade levels in the Emporium unlock for repelled sieges: level 2 after two, 3 after four, 4 after six, 5 after eight
- After day 6 enemies grow stronger and more numerous at half the pace (`Globals/balance.gd`)
- Autosave: every morning (the last three are kept), right before the Skeleton King fight and right after his death, before the fight with his army. All are separate from the manual save. Any of them can be loaded from the main menu, the pause menu or the defeat screen (`Globals/saves.gd`)
- Guidance: current goal and time until night in the top left, arrows at the screen edges to the Emporium and the King. A monster house is marked only after the hero finds its weak spot
- First-day tutorial; controls are listed in the main menu and the pause menu
- All menus and messages are carved on wooden boards (`UI/Wood`; the art is drawn by `tools/menu/wood_generator.py`). Fonts: Ruslan Display and Kurale, OFL license
- Collect gold and diamonds
- Rare hearts dropped by enemies: red gives the hero a life, gold with a house repairs the Emporium
- Magnet 🧲 — a rare drop: for 20 seconds coins and diamonds fly to the hero. The Emporium extends it up to 30 seconds
- Hero health and lives system. Health recovers fastest at the Emporium; away from it at half speed, plus 5% every night
- Day/night cycle: moon and blue rays at night, a reddish sun and yellow rays by day
- Story cutscenes played live on the game engine, with black bars and captions (`UI/Story/cutscene.gd`; Space — next, Esc — skip). Before day one, an intro: Lukyan sits at home and decides to go mushroom picking (`izba.gd`), then wanders into the mushroom fog at dusk, skeletons tag along, and he reaches the Emporium (`intro_scene.gd`). After the King's army is beaten the player can see the Emporium off: it stands up on chicken legs and walks into the forest, dropping coins (`farewell_scene.gd`), or stay and keep playing
- The Emporium's chicken legs (`Building/chicken_legs.gd`, art drawn by `tools/shop/chicken_legs.py`): at night, when the hero is near, the Emporium sometimes rises on them and creaks, a hint at the ending

## Enemies

| Enemy | Behavior |
|-------|----------|
| Mushroom | Patrols, chases and attacks the hero. Bumping into him costs 20% of health, sliding passes right through. From day 3 blinks behind his back, from day 6 does it more often and also releases slowing green gas (once he starts swelling, hits no longer stop it) |
| Skeleton | Walks to the Emporium, attacks, retreats, repeats |
| Monster House | Launches bombs and spawns skeleton guards. A stick cannot harm its walls: search carefully, its life is hidden somewhere near. Left alone, a wounded house slowly heals. The closer it is to falling, the thicker the volleys: one, two and finally three bombs. A circle on the ground marks each blast; damage fades towards its edge |
| Skeleton King | Boss. Arrives once both houses are destroyed. Attacks the Emporium and the hero, enrages at half health. Punishes backstabbing with a stomp: a circular blow plus green gas that slows the hero for 2–3 seconds (block, slide or run out of the green circle). Every 10–15 seconds he leaps and lands on both feet, raising skeletons that hunt the hero |
| The King's horde | The last stand. 40 skeletons and 30 spiders. The first 16 burst out of the fallen King along with the gold and diamonds, the rest walk in from both edges of the screen. No more than 24 are alive at once: one falls, the next one comes. Spiders gnaw at the walls. Victory comes only when the horde is beaten and the Emporium still stands, so it is wiser to finish the King close to it |

## Sound and Music

The files live in `Assets/Sound` and have Russian names: to replace a sound, drop in your own file with the same name. Per-sound volume is set in `Globals/sounds.gd`, overall volume in Settings → Sound (main menu and pause menu).

All sounds and music come from OpenGameArt.org and Freesound.org under CC0. Authors: artisticdude, rubberduck, Colodical, AntumDeluge, syncopika, cynicmusic, Emma_MA, Juhani Junkala (SubspaceAudio), PagDev, qubodup, TinyWorlds, Kinoton.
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
Building/     — Emporium and its chicken legs, monster house, projectile
Collect/      — gold, diamond
UI/           — HUD, main menu, pause menu, story and cutscenes
Globals/      — global signals, global variables
Juice/        — combat feedback: shake, hit-stop, sparks, debris, damage numbers
BG/           — parallax background
```

## How to Run

1. Download [Godot 4.8](https://godotengine.org/)
2. Open the project folder via `Import`
3. Run the `game.tscn` scene
