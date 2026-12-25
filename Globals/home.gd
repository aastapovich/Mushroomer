class_name Home
extends RefCounted
## Дом Лукьяна. Прошёл уровень — дом стал лучше: какой он, зависит только от уровня, золото не считаем (решил автор).
## Дом для красоты, в бою не помогает. Сценка — UI/Story/home_scene.gd, комната — UI/Story/izba.gd.

const SCENE := "res://UI/Story/home.tscn"
const LAST := 2                # самый лучший дом, который уже нарисован: 0 — лачуга, 1 — крепкая изба, 2 — изба с крыльцом

static var passed: int = 0     # сколько уровней пройдено. На ходиках — час следующего. 0 — сцену открыли клавишей F6

## Лукьян идёт домой
static func go(tree: SceneTree, levels: int) -> void:
	passed = levels
	tree.paused = false
	tree.change_scene_to_file(SCENE)

## Какой дом у него теперь
static func house() -> int:
	return clampi(passed, 0, LAST)

## И какой был до этого похода. Такой же — значит, следующий ещё не нарисован и превращения нет
static func old_house() -> int:
	return clampi(passed - 1, 0, LAST)
