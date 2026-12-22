extends Node2D
## Передний план: кусты, валуны и пни перед героем, за ближней травой (у неё z_index 10).
## Расставлены руками в BG/decor.tscn: двигать, копировать и удалять можно прямо в редакторе.
## Точка предмета — земля под его серединой. Картинки рисует tools/forest/foreground_generator.py.
## Куст (картинка «куст_…») качается, когда сквозь него проходит герой.

const PUSH := 1.6      # толчок, когда герой входит в куст или выходит из него
const STIFF := 70.0    # чем больше, тем быстрее куст выпрямляется и чаще качается
const DAMP := 5.0      # чем больше, тем скорее затихает
const NEAR := 400.0    # дальше от героя кусты не считаем

var _bushes: Array[Dictionary] = []
var _hero_x: float = 0.0

func _ready() -> void:
	for child in get_children():
		var sprite := child as Sprite2D
		if sprite and sprite.texture and sprite.texture.resource_path.get_file().begins_with("куст"):
			_bushes.append({"sprite": sprite, "half": sprite.texture.get_width() * absf(sprite.scale.x) * 0.4,
				"inside": false, "speed": 0.0})

func _process(delta: float) -> void:
	var hero: Node2D = Signals.player
	if hero == null or not is_instance_valid(hero):
		return
	var x := hero.global_position.x
	var step := x - _hero_x
	_hero_x = x
	for bush in _bushes:
		var sprite: Sprite2D = bush.sprite
		var gap := absf(x - sprite.global_position.x)
		if gap > NEAR and sprite.skew == 0.0:
			continue
		var inside: bool = gap < bush.half
		if inside != bush.inside and absf(step) > 0.5:
			bush.speed += signf(step) * PUSH  # клонится туда, куда идёт герой
		bush.inside = inside
		bush.speed += (-sprite.skew * STIFF - bush.speed * DAMP) * delta
		sprite.skew += bush.speed * delta
		if absf(sprite.skew) < 0.001 and absf(bush.speed) < 0.01:
			sprite.skew = 0.0
			bush.speed = 0.0
