class_name Climb
extends Node
## Враг не возникает вдруг, а вылезает из земли: что ниже земли — не видно, вокруг летят комья.
## Позвать: await Climb.out(кукла, ноги, рост, секунды).done — ноги и рост в мерках куклы.

signal done

const SOIL := Color(0.36, 0.27, 0.18)
const CLODS := 0.22           # как часто летят комья (сек)
const RISING := "rising"      # метка на кукле: ещё в земле
const CUT := "shader_type canvas_item;%s
uniform float ground;
varying vec2 place;
void vertex() { place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() { if (place.y > ground + sin(place.x * 0.35) * 1.6 + sin(place.x * 0.9) * 0.8) discard; }"

static var _shaders := {}

var _rig: Node2D
var _feet: float
var _height: float
var _time: float
var _small: float             # с какого размера растёт: у гриба меньше единицы
var _age: float = 0.0
var _back: bool = false       # наоборот: уходит в землю
var _clods: float = 0.0
var _parts := []              # [часть куклы, её собственный материал]
var _cuts: Array[ShaderMaterial] = []

static func out(rig: Node2D, feet: float, height: float, time: float, small: float = 1.0) -> Climb:
	stop(rig)
	var climb := Climb.new()
	climb._rig = rig
	climb._feet = feet
	climb._height = height
	climb._time = time
	climb._small = small
	climb.process_mode = Node.PROCESS_MODE_PAUSABLE   # не зависит от куклы: робот их отключает, а вылезти надо и у него
	climb.process_priority = 100   # после самой куклы: она каждый кадр ставит себя на землю
	rig.set_meta(RISING, climb)
	climb._cut_parts()
	rig.add_child(climb)
	climb._pose()
	return climb

## Уйти в землю. Когда закончит, кукла снова стоит как стояла: спрятать её должен хозяин
static func into(rig: Node2D, feet: float, height: float, time: float, small: float = 1.0) -> Climb:
	var climb := out(rig, feet, height, time, small)
	climb._back = true
	climb._pose()
	return climb

## Убит на полпути или уже вылез
static func stop(rig: Node2D) -> void:
	if rig.has_meta(RISING):
		(rig.get_meta(RISING) as Climb)._finish()

func _cut_parts() -> void:
	for glowing in [false, true]:
		var cut := ShaderMaterial.new()
		if not _shaders.has(glowing):
			_shaders[glowing] = Shader.new()
			_shaders[glowing].code = CUT % ("\nrender_mode unshaded;" if glowing else "")
		cut.shader = _shaders[glowing]
		_cuts.append(cut)
	for part: Sprite2D in _rig.find_children("*", "Sprite2D", true, false):
		_parts.append([part, part.material])
		var own := part.material as CanvasItemMaterial
		part.material = _cuts[1 if own and own.light_mode == CanvasItemMaterial.LIGHT_MODE_UNSHADED else 0]

func _process(delta: float) -> void:
	_age += delta
	if _age >= _time:
		_finish()
		return
	_pose()
	_clods -= delta
	if _clods <= 0.0:
		_clods = CLODS
		var ground := Vector2(_rig.global_position.x, _ground() - 2.0)
		Juice.spray(ground, Spray.STONES, 4, Vector2.UP, SOIL)
		Juice.spray(ground, Spray.DUST, 3, Vector2.UP)

func _ground() -> float:
	return (_rig.get_parent() as Node2D).to_global(Vector2(0.0, _feet)).y

func _pose() -> void:
	var k := clampf(_age / _time, 0.0, 1.0)
	if _back:
		k = 1.0 - k
	var up := k * k * (3.0 - 2.0 * k)
	if _small < 1.0:
		_rig.squash = Vector2.ONE * lerpf(_small, 1.0, up) + Vector2(-0.12, 0.12) * sin(k * PI)
	_rig.rotation = sin(k * PI * 5.0) * 0.05 * (1.0 - k)   # раскачивается, пока выбирается
	_rig.position.y = _feet * (1.0 - _rig.squash.y) + _height * _rig.squash.y * (1.0 - up)
	for cut in _cuts:
		cut.set_shader_parameter("ground", _ground())

func _finish() -> void:
	if not _rig.has_meta(RISING):
		return
	_rig.remove_meta(RISING)
	for entry in _parts:
		if is_instance_valid(entry[0]):
			entry[0].material = entry[1]
	_rig.rotation = 0.0
	_rig.squash = Vector2.ONE
	_rig.position.y = 0.0
	done.emit()
	queue_free()
