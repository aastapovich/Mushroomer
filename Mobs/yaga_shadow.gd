class_name YagaShadow
extends Sprite2D
## Тень в ступе проносится по луне: Баба-яга присматривается к Лукьяну. Выпускает swamp.gd

const MOON := Vector2(900, 375)    # середина луны на картинке moon.png
const WAY := 330.0
const TIME := 6.0

var _age: float = 0.0

static func cross(moon: Sprite2D) -> YagaShadow:
	var shadow := YagaShadow.new()
	moon.add_child(shadow)
	return shadow

func _ready() -> void:
	texture = load(YagaRig.ART % "shadow")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	scale = Vector2.ONE * 0.32
	modulate = Color(0.05, 0.08, 0.12, 0.0)
	Sounds.ui("Яга_смех")

func _process(delta: float) -> void:
	_age += delta
	var k := _age / TIME
	if k >= 1.0:
		queue_free()
		return
	position = MOON + Vector2(lerpf(WAY, -WAY, k), 22.0 + sin(k * PI * 2.0) * 9.0)
	rotation = sin(k * PI * 3.0) * 0.07
	modulate.a = 0.95 * smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.88, 1.0, k))
