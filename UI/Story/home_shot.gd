class_name HomeShot
extends WowShot
## Крупный план во дворе: Лукьян оглядывает новый дом от крыльца до конька — и видно, как он не верит глазам, ахает и расплывается в улыбке.
## В зрачках отражается этот самый дом. Лицо и свет — от wow_shot.gd, лес за спиной рисует tools/home/home_close.py.

const YARD := 0.5              # во сколько раз мельче двор в отражении
const HOUSE_AT := Vector2(160, 252)    # где в отражении земля под домом
const LOW := Vector2(2.0, 2.5)         # взгляд: на крыльцо, на конёк, на весь дом
const HIGH := Vector2(2.0, -5.0)
const WHOLE := Vector2(1.5, -2.0)

var _stars := HomeDust.new()
var _star_in: float = 0.0

func _ready() -> void:
	super._ready()
	_back.texture = load("res://Assets/Story/Home/back_close.png")
	_back.self_modulate = Color(1.25, 1.25, 1.2)
	_look = LOW
	_face.take("oops", 0.01)
	_process(0.0)

func play(scene: Cutscene) -> void:
	scene.clear_caption()
	create_tween().tween_property(self, "_zoom", ZOOM.y, 4.2)
	# 1. Глядит снизу вверх, рот понемногу открывается
	if not await _wait(scene, 0.25):
		return
	_face.take("amazed", 0.8)
	create_tween().tween_property(self, "_look", HIGH, 0.9).set_trans(Tween.TRANS_SINE)
	if not await _wait(scene, 1.05):
		return
	# 2. Не верит глазам: проморгался
	var blinks := create_tween()
	for i in 2:
		blinks.tween_property(_face, "blink", 1.0, 0.07)
		blinks.tween_property(_face, "blink", 0.0, 0.11)
	if not await _wait(scene, 0.42):
		return
	# 3. Ого!
	_face.take("wow", 0.2)
	create_tween().tween_property(self, "_look", WHOLE, 0.25)
	var hop := create_tween()
	hop.tween_property(_hat, "position:y", -13.0, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(_hat, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	scene.say(Story.WOW)
	Sounds.ui("Герой_ого")
	if not await _wait(scene, 1.15):
		return
	# 4. Дошло: это же его дом
	_face.take("happy", 0.45)
	var warm := create_tween()   # от радости бровями вверх-вниз
	warm.tween_interval(0.5)
	warm.tween_property(_face, "lift", 5.0, 0.16)
	warm.tween_property(_face, "lift", 0.0, 0.25)
	await _wait(scene, 1.5)

func _glow() -> float:
	return 1.0

func _process(delta: float) -> void:
	super._process(delta)
	_star_in -= delta
	if _star_in <= 0.0 and _stars.is_inside_tree():   # с крыши ещё сыплются звёздочки
		_star_in = 0.12
		var angle := randf_range(-2.8, -0.35)
		_stars.bit("star", Vector2(HomeScene.HOUSE, HomeScene.GROUND - 270.0), Vector2(cos(angle), sin(angle)) * randf_range(180.0, 380.0), randf_range(0.7, 1.1))

# Двор тот же, что в сценке: небо, холмы, поляна и дом
func _fill_mirror(world: SubViewport) -> void:
	var yard := Node2D.new()
	yard.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	yard.scale = Vector2.ONE * YARD
	yard.position = HOUSE_AT - Vector2(HomeScene.HOUSE, HomeScene.GROUND) * YARD
	world.add_child(yard)
	for name in ["sky", "sun", "hill_1", "hill_2", "meadow_1", "house_%d" % level]:
		var spot: Array = HomeScene.SPOTS[name]
		var part := Sprite2D.new()
		part.texture = load(HomeScene.ART % name)
		part.centered = false
		part.scale = Vector2.ONE / spot[2]
		part.position = Vector2(spot[0], spot[1])
		if name == "sky":
			part.scale.x = 400.0
		elif name.begins_with("house"):
			part.position += Vector2(HomeScene.HOUSE, HomeScene.GROUND)
		yard.add_child(part)
	yard.add_child(_stars)
