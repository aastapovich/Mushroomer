class_name BoneWhistle
extends Node2D
## Костяной свисток, который выпал из хромого Короля. Лежит, пока его не подберут, и светится, чтобы не потерялся.
## Рисунок — tools/whistle/whistle_design.py. Что будет, если в него свистнуть, решает swamp.gd.

signal taken

const ART := preload("res://Assets/World/Collect/whistle.png")
const MIDDLE := Vector2(175, 74)   # середина свистка на картинке
const SIZE := 0.17
const REST := 14.0                 # так высоко над землёй лежит
const REACH := 46.0
const GLOW := Color(0.6, 0.95, 0.5)

var speed := Vector2.ZERO
var _sprite := Sprite2D.new()
var _glow := Sprite2D.new()
var _light := PointLight2D.new()
var _time: float = 0.0
var _lies: bool = false
var _gone: bool = false

static func drop(parent: Node, at: Vector2) -> BoneWhistle:
	var whistle := BoneWhistle.new()
	whistle.position = at
	whistle.speed = Vector2(randf_range(-60.0, 60.0), -420.0)
	parent.add_child(whistle)
	return whistle

func _ready() -> void:
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_glow.texture = GasCloud.soft_circle()
	_glow.modulate = Color(GLOW, 0.35)
	_glow.scale = Vector2.ONE * 130.0 / _glow.texture.get_width()
	var bright := CanvasItemMaterial.new()
	bright.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glow.material = bright
	add_child(_glow)
	_sprite.texture = ART
	_sprite.centered = false
	_sprite.offset = -MIDDLE
	_sprite.scale = Vector2.ONE * SIZE
	add_child(_sprite)
	_light.texture = GasCloud.soft_circle()
	_light.color = GLOW
	_light.energy = 0.7
	_light.texture_scale = 2.0
	add_child(_light)

func _process(delta: float) -> void:
	_time += delta
	_glow.modulate.a = 0.3 + 0.12 * sin(_time * 3.0)
	if _gone:
		return
	if not _lies:
		speed.y += 980.0 * delta
		position += speed * delta
		_sprite.rotation += 7.0 * delta
		if position.y >= Gib.GROUND - REST and speed.y > 0.0:
			_lies = true
			position.y = Gib.GROUND - REST
			_sprite.rotation = -0.14
			Juice.spray(global_position, Spray.DUST, 6, Vector2.UP)
			Sounds.play("Часы_тик", global_position, 0.0, 0.8)   # косточка стукнула о землю
		return
	var hero = Signals.player
	if is_instance_valid(hero) and hero.alive and absf(hero.global_position.x - global_position.x) < REACH:
		_take()

func _take() -> void:
	_gone = true
	Sounds.play("Алмаз" if Sounds.has("Алмаз") else "Монета", global_position, 0.0, 0.8)
	taken.emit()
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", position.y - 110.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "modulate:a", 0.0, 0.3).set_delay(0.4)
	tween.chain().tween_callback(queue_free)
