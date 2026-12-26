class_name Places
extends RefCounted
## Уровни игры по порядку. «Игра» в меню всегда начинает с первого, на следующий попадают, только пройдя прежний.
## Вернуться на него можно из «Загрузить»: там его утра и «Начало» (saves.gd). Сложность — отдельно, в levels.gd.

const LIST := [
	{"name": "Лавка", "scene": "res://game.tscn", "saves": "", "start": ""},
	{"name": "Болото", "scene": "res://swamp.tscn", "saves": "swamp_", "start": "Начало болота"},
]

static var now: int = -1   # какой уровень идёт. -1 — сцену открыли сами, клавишей F6

## Один урок: потом снова главное меню (Lesson, game.gd)
static func lesson(tree: SceneTree) -> void:
	Global.only_lesson = true
	start(tree, 0)

## Уровень с самого начала. Что Лукьян собрал по дороге к нему — в Global.road_loot
static func start(tree: SceneTree, place: int) -> void:
	now = place
	Global.load_on_start = false
	Global.intro_seen = false
	Tuning.from_day = 0
	tree.change_scene_to_file(LIST[place]["scene"])
