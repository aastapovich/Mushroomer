class_name BattleOverlay
extends CanvasLayer
## Поверх мира, но под меню: красные края при ранении, зелёные в ядовитом газе, вспышка экрана и счётчик серии ударов.

const SERIES_TIME := 2.5      # серия обрывается, если столько не попадать
const SERIES_FROM := 3        # с какого попадания её показывать
const PAIN := Color(0.75, 0.02, 0.04)
const GAS := Color(0.2, 0.75, 0.1)
const LOW_HEALTH := 0.3       # ниже этой доли здоровья края экрана пульсируют
const PRAISE := {5: "Неплохо!", 10: "Мощно!", 20: "Ярость!", 35: "Гроза скелетов!", 50: "Легенда!"}

var _edges := TextureRect.new()
var _flash := ColorRect.new()
var _box := Control.new()
var _count := WoodLabel.new()
var _word := WoodLabel.new()
var _hurt: float = 0.0
var _series: int = 0
var _series_left: float = 0.0
var _time: float = 0.0
var _tween: Tween
var _flash_tween: Tween

func _ready() -> void:
	layer = 0  # под HUD: цифры читаются и на красном
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.6, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.7)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.15, 0.5)
	texture.width = 256
	texture.height = 256
	_edges.texture = texture
	_edges.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_edges.modulate.a = 0.0
	_flash.color = Color.TRANSPARENT
	for cover: Control in [_edges, _flash]:
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cover)
		cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_box)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_box.position += Vector2(-150.0, 250.0)
	_add_label(_count, 84, Vector2(-130.0, -45.0), Vector2(260.0, 90.0))
	_add_label(_word, 38, Vector2(-130.0, 32.0), Vector2(260.0, 40.0))
	_box.modulate.a = 0.0

func _add_label(label: WoodLabel, font_size: int, at: Vector2, size: Vector2) -> void:
	label.letter_size = font_size
	_box.add_child(label)
	label.position = at
	label.size = size
	label.pivot_offset = size / 2.0

func _process(delta: float) -> void:
	var hero = Signals.player
	visible = not get_tree().paused and is_instance_valid(hero) and hero.is_inside_tree()
	if not visible:
		return
	_time += delta
	_hurt = maxf(_hurt - delta * 1.8, 0.0)
	var health: float = float(hero.health) / hero.max_health
	var pulse := 0.0
	if hero.alive and health < LOW_HEALTH:  # сердце бьётся тем чаще, чем меньше здоровья
		pulse = (0.25 + 0.25 * pow(absf(sin(_time * lerpf(5.0, 2.5, health / LOW_HEALTH))), 3.0))
	var pain := maxf(_hurt, pulse)
	var gas: float = 0.6 * minf(hero.poison_left / 0.5, 1.0)
	_edges.modulate = Color(PAIN if pain >= gas else GAS, maxf(pain, gas) * minf(Juice.strength(), 1.0))
	_series_left -= delta
	if _series > 0 and _series_left <= 0.0:
		break_series()

func hurt(power: float) -> void:
	_hurt = maxf(_hurt, 0.35 + 0.5 * power)

func flash(color: Color, alpha: float) -> void:
	if alpha <= 0.0:
		return
	if _flash_tween:
		_flash_tween.kill()
	_flash.color = Color(color, minf(alpha, 0.6))
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, 0.22)

## Ещё одно попадание. Возвращает, которое оно в серии
func add_hit() -> int:
	_series += 1
	_series_left = SERIES_TIME
	if _series < SERIES_FROM:
		return _series
	var heat := clampf(_series / 30.0, 0.0, 1.0)
	_count.text = "×%d" % _series
	_count.tint = Wood.GOLD.lerp(Color(1.0, 0.35, 0.1), heat)
	if PRAISE.has(_series):
		_word.text = PRAISE[_series]
	elif _series == SERIES_FROM:
		_word.text = ""
	if _tween:
		_tween.kill()
	_box.modulate.a = 1.0
	_count.scale = Vector2.ONE * (1.9 if PRAISE.has(_series) else 1.45)
	_count.rotation = randf_range(-0.12, 0.12)
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_count, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return _series

func break_series() -> void:
	_series = 0
	if _box.modulate.a == 0.0:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_box, "modulate:a", 0.0, 0.3)
