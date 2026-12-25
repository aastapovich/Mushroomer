class_name NearTrees
extends Node2D
## Стволы у самой камеры: крупные, размытые, проносятся мимо быстрее леса. Те же, что в сценке возвращения домой.
## Где стоят — near_trees в game.tscn и swamp.tscn: дерево окажется посередине экрана, когда герой дойдёт до этого места.
## Зашёл герой за ствол — ствол становится прозрачным: врагов в бою не прячет.

const ART := "res://Assets/Story/Home/near_%d.png"   # рисует tools/home/home_generator.py
const FAST := 1.35             # во сколько раз быстрее земли
const FOOT := 880.0            # корни под кадром
const TINT := Color(0.5, 0.56, 0.66)
const HIDE_FROM := 150.0       # отсюда до героя ствол начинает таять
const HIDE_TO := 70.0
const SEEN := 0.3              # таким прозрачным остаётся

static func add(game: Node2D, places: Array[float]) -> NearTrees:
	var trees := NearTrees.new()
	trees.z_index = 12          # перед ближней травой
	for i in places.size():
		var tree := Sprite2D.new()
		tree.texture = load(ART % (i * 3 % 4))
		tree.scale = Vector2.ONE * (2.3 + 0.35 * fposmod(i * 0.62, 1.0))   # картинки малы: они всё равно размыты
		tree.flip_h = i % 3 == 1
		tree.offset.y = -tree.texture.get_height() / 2.0
		tree.position = Vector2(places[i] * FAST, FOOT)
		tree.modulate = TINT
		trees.add_child(tree)
	game.add_child(trees)
	return trees

func _ready() -> void:
	RenderingServer.frame_pre_draw.connect(_follow)   # после камеры, иначе дрожат

func _follow() -> void:
	if not is_inside_tree():
		return
	var middle: float = (get_viewport().get_canvas_transform().affine_inverse() * (get_viewport_rect().size / 2.0)).x
	position.x = middle * (1.0 - FAST)
	var hero: Node2D = Signals.player
	if not is_instance_valid(hero):
		return
	for tree: Sprite2D in get_children():
		var gap := absf(tree.global_position.x - hero.global_position.x)
		tree.modulate.a = clampf(remap(gap, HIDE_TO, HIDE_FROM, SEEN, 1.0), SEEN, 1.0)
