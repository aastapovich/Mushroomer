extends Parallax2D
## Подгоняет лес под размер экрана. Деревья и земля всегда у нижнего края, ветки, луна и солнце —
## у верхнего, лучи тянутся между ними. По ширине луна всегда посередине.
## Кадр 1280×720 нарисован точно, всё остальное — запас: рисунки выше кадра на 247 точек.

const SKY := ["MoonLayer", "SunLayer"]   # SunLayer добавляет forest_sky.gd
const RAYS := ["Layer_4", "Layer_7"]
const BOTTOM := 720.0                    # низ рисунков
const ART_HEIGHT := 967.0
const RAYS_HEIGHT := 772.0               # от верхнего среза лучей до низа рисунка

@onready var _branches: Sprite2D = $Layer_11/Branches
@onready var _branches_y: float = _branches.position.y

func _ready() -> void:
	get_viewport().size_changed.connect(fit)
	fit()

func fit() -> void:
	var extra := Global.extra_view()
	for layer in get_children():
		if layer is Parallax2D:
			# Камера на высоком экране стоит выше на extra.y, но слой повторяет за ней лишь долю
			layer.scroll_offset.y = extra.y * (1.0 - layer.scroll_scale.y)
			if layer.name in SKY:
				layer.scroll_offset.y -= extra.y
	$MoonLayer.scroll_offset.x = extra.x / 2.0
	_branches.position.y = _branches_y - extra.y
	var stretch := (RAYS_HEIGHT + extra.y) / RAYS_HEIGHT
	for layer in RAYS:
		for rays: Sprite2D in get_node(layer).get_children():
			rays.scale.y = stretch
			rays.position.y = BOTTOM - ART_HEIGHT * stretch
