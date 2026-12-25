extends Node2D
## Вид лавки. Чем больше раз её перестроили (улучшение «walls» в trade_screen.gd), тем она наряднее:
## от развалюхи до терема. Мерцают фонари, седой лавочник моргает и поворачивается к герою.
## Картинки и все числа ниже — из tools/shop/shop_levels.py

const SIZE := 0.78                            # во сколько раз мельче нарисованного: под рост героя
const ART := "res://Assets/World/Shop/shop%d_%s.png"
const LAYERS := ["back", "inside", "front", "light"]
const ORIGIN := Vector2(300, 530) * 2.0       # середина лавки на земле внутри картинки (она вдвое крупнее)
const KEEPER_AT := Vector2(0, -101)           # лицо лавочника
const FACE := 0.215                          # как в shop.tscn
const FACE_NEAR := 0.25                      # ближе к нам, когда на прилавке поднос
const LEAN_UP := 25.0
const SMOKE := [Vector2(115, -332), Vector2(115, -352), Vector2(133, -384), Vector2(133, -404), Vector2(133, -424), Vector2(133, -458)]
const LAMPS := [Vector2(176, -108), Vector2(180, -110), Vector2(182, -112), Vector2(184, -116), Vector2(188, -120), Vector2(190, -122)]
const WIDE := 190.0 * SIZE                       # полширины: откуда летит пыль при перестройке

@onready var keeper: Node2D = $Keeper
@onready var shut: Sprite2D = $Keeper/Shut
@onready var light: Sprite2D = $Light

var level: int = -1
var leaning: float = 0.0       # лавочник привстал за подносом: 0..1 (morning_tray.gd)
var _time: float = 0.0

func _ready() -> void:
	scale = Vector2.ONE * SIZE
	for layer in [$Back, $Inside, $Front, $Light]:
		layer.offset = -ORIGIN
	set_level(0)

## Показать лавку такого уровня: 0 — развалюха, 5 — терем
func set_level(value: int) -> void:
	value = clampi(value, 0, SMOKE.size() - 1)
	if value == level:
		return
	level = value
	for i in LAYERS.size():
		var path := ART % [level, LAYERS[i]]
		var translated := path.replace(".png", "_%s.png" % Lang.now)  # вывеска на другом языке: SIGN в tools/shop/shop_levels.py
		[$Back, $Inside, $Front, $Light][i].texture = load(translated if ResourceLoader.exists(translated) else path)
	$Smoke.position = SMOKE[level]
	var lamps: Node2D = $"../Light"
	lamps.get_node("PointLight2D").position = position + LAMPS[level] * Vector2(-SIZE, SIZE)
	lamps.get_node("PointLight2D2").position = position + LAMPS[level] * SIZE
	lamps.get_node("PointLight2D2").visible = level > 0  # у развалюхи один фонарь

# Сменили язык — сменилась и вывеска
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and level >= 0:
		var now := level
		level = -1
		set_level(now)

## Только что перестроили: лавка вырастает в облаке пыли и щепок. Начнётся, когда закроют окно торговли
func celebrate() -> void:
	var tween := create_tween()
	tween.tween_interval(0.15)
	tween.tween_callback(_puff)
	tween.tween_property(self, "scale", Vector2.ONE * SIZE, 0.7).from(Vector2(1.06, 0.86) * SIZE).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _puff() -> void:
	for i in 7:
		var at := global_position + Vector2(lerpf(-WIDE, WIDE, i / 6.0), -10.0 - 45.0 * (i % 3))
		Juice.spray(at, Spray.DUST, 9, Vector2.UP)
		Juice.spray(at, Spray.WOOD, 5, Vector2.UP)
	Juice.ground(GroundFx.WAVE, global_position, WIDE + 60.0, Juice.GOLD, 0.5)
	Juice.shake(0.3)
	Sounds.play("Глухой_удар", global_position, 0.0, 0.9)

func _process(delta: float) -> void:
	_time += delta
	keeper.position = KEEPER_AT + Vector2(0, sin(_time * 1.8) * 1.5 - LEAN_UP * leaning)
	for face in keeper.get_children():
		face.scale = Vector2.ONE * lerpf(FACE, FACE_NEAR, leaning)
	if is_instance_valid(Signals.player):
		var side: float = -1.0 if Signals.player.global_position.x < global_position.x - 20.0 else 1.0
		keeper.scale.x = move_toward(keeper.scale.x, side, delta * 8.0)
	shut.visible = fmod(_time, 4.3) < 0.13
	# Две несовпадающие волны дают неровное, «живое» пламя
	light.modulate.a = 0.88 + sin(_time * 7.0) * 0.06 + sin(_time * 11.3) * 0.06
