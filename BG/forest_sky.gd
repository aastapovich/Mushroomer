class_name ForestSky
extends Node
## Небо в игре: ночью луна и голубые лучи, днём неяркое красноватое солнце и жёлтые.
## Рисует поверх сцены bg.tscn, сама она не меняется (в главном меню всегда ночь).
## game.gd сообщает о начале утра и вечера, дальше всё перетекает само.

const SUN_COLOR := Color(0.92, 0.49, 0.33)
const SUN_GLOW := Color(0.95, 0.4, 0.22, 0.42)
# Путь солнца — в координатах экрана, от верхнего края, указан центр диска
const SUN_SIZE := 114.0                             # диаметр
const SUN_EDGE := 500.0                             # высота, на которой восходит справа и садится слева, за краем экрана
const SUN_TOP := 85.0                               # высота центра в полдень: меньше — выше
const SKY_COLORS := [Color(0.20, 0.15, 0.25), Color(0.50, 0.27, 0.28), Color(0.93, 0.62, 0.38)]  # сверху вниз
const SKY_ALPHA := 0.8
const RAY_COLOR := Color(1.0, 0.74, 0.36)
const RAY_ALPHA := {"Layer_4": 0.6, "Layer_7": 0.35}
const TREES := ["Layer_1", "Layer_2", "Layer_3", "Layer_5", "Layer_6"]
const TREES_DAY := Color(1.2, 0.95, 0.82)  # дымка между деревьями теплеет
const LIGHT_NIGHT := Color.WHITE           # этот цвет свет ВЫЧИТАЕТ из картинки
const LIGHT_DAY := Color(0.6, 1.0, 1.3)    # вычли синеву — стало теплее

var daylight: float = 0.0   # 0 — ночь, 1 — день
var _bg: Node
var _light: DirectionalLight2D
var _moon: Sprite2D
var _moon_y: float
var _sun: Sprite2D
var _warm: Sprite2D
var _rays := {}             # лучи -> их яркость днём
var _day_length: float = 180.0
var _day_time: float = 0.0  # секунд с начала утра
var _tween: Tween

static func add(game: Node, bg: Node, light: DirectionalLight2D) -> ForestSky:
	var sky := ForestSky.new()
	sky._bg = bg
	sky._light = light
	game.add_child(sky)
	return sky

func _ready() -> void:
	var back := _bg.get_node("Layer_0")
	_moon = _bg.get_node("MoonLayer/Moon")
	_moon_y = _moon.position.y
	_warm = Sprite2D.new()
	_warm.texture = _gradient(SKY_COLORS, [0.2, 0.55, 1.0], Vector2i(4, 967))
	_warm.centered = false
	_warm.position = back.get_node("Sprite2D").position
	_warm.scale.x = 320.0
	back.add_child(_warm)  # над звёздами, под луной
	_sun = Sprite2D.new()
	_sun.texture = _sun_texture()
	_sun.material = _unlit(CanvasItemMaterial.BLEND_MODE_MIX)
	# Свой слой: не сдвигается с камерой, а повтор (как у луны) уведён далеко за экран
	var sun_layer := Parallax2D.new()
	sun_layer.name = "SunLayer"
	sun_layer.scroll_scale = Vector2.ZERO
	sun_layer.follow_viewport = false
	sun_layer.repeat_size = Vector2(5000, 0)  # иначе возьмёт шаг 1280 у корня BG: два солнца на экране
	sun_layer.z_index = back.z_index
	_bg.add_child(sun_layer)
	_bg.move_child(sun_layer, _moon.get_parent().get_index() + 1)  # над небом, за деревьями
	sun_layer.add_child(_sun)
	for layer in RAY_ALPHA:
		var cold: Sprite2D = _bg.get_node(layer + "/Light_1")
		var rays := Sprite2D.new()
		rays.texture = cold.texture
		rays.centered = false
		rays.position = cold.position
		rays.material = _unlit(CanvasItemMaterial.BLEND_MODE_ADD)  # наложение: свет прибавляется
		cold.get_parent().add_child(rays)
		_rays[rays] = RAY_ALPHA[layer]
	_bg.fit()  # новые солнце и лучи тоже встают по размеру экрана
	_show(0.0)

func _process(delta: float) -> void:
	_day_time += delta
	var path := clampf(_day_time / _day_length, 0.0, 1.0)
	var width := _sun.get_viewport_rect().size.x  # на широком экране путь длиннее
	_sun.position.x = lerpf(width + SUN_SIZE, -SUN_SIZE, path)
	_sun.position.y = SUN_EDGE - sin(path * PI) * (SUN_EDGE - SUN_TOP)

## length — сколько длится одна часть суток: день — это утро, день и вечер
## day — сколько солнце идёт по небу, если не три таких части (для сценок)
func morning(length: float, day: float = -1.0) -> void:
	_day_length = day if day > 0.0 else length * 3.0
	_day_time = 0.0
	_go(1.0, length)

func evening(length: float) -> void:
	_go(0.0, length)

func _go(to: float, length: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_show, daylight, to, length)

# Солнце разгорается ещё у края экрана, небо и лучи теплеют следом, луна уходит вверх
func _show(k: float) -> void:
	daylight = k
	var day := smoothstep(0.25, 0.8, k)
	var night := 1.0 - smoothstep(0.05, 0.4, k)
	_moon.self_modulate.a = night
	_moon.position.y = _moon_y - 150.0 * (1.0 - night)
	_sun.modulate.a = smoothstep(0.05, 0.3, k)
	_warm.modulate.a = day * SKY_ALPHA
	for rays in _rays:
		rays.modulate = Color(RAY_COLOR, day * _rays[rays])
	for layer in TREES:
		_bg.get_node(layer).modulate = Color.WHITE.lerp(TREES_DAY, day)
	_light.color = LIGHT_NIGHT.lerp(LIGHT_DAY, day)

func _unlit(blend: CanvasItemMaterial.BlendMode) -> CanvasItemMaterial:
	var material := CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material.blend_mode = blend
	return material

func _gradient(colors: Array, offsets: Array, size: Vector2i) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.gradient = Gradient.new()
	texture.gradient.colors = PackedColorArray(colors)
	texture.gradient.offsets = PackedFloat32Array(offsets)
	texture.width = size.x
	texture.height = size.y
	texture.fill_to = Vector2(0, 1)
	return texture

# Диск с мягким краем и широким сиянием, как у луны
func _sun_texture() -> GradientTexture2D:
	var clear := Color(SUN_GLOW, 0.0)
	var texture := _gradient([SUN_COLOR.lightened(0.15), SUN_COLOR, SUN_GLOW, Color(SUN_GLOW, 0.17), clear],
		[0.0, 0.15, 0.158, 0.5, 1.0], Vector2i(720, 720))
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture
