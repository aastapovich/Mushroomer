class_name HouseFall
extends Node
## Гибель дома монстров: сердце лопнуло — дом трясёт, по нему бегут взрывы, из трубы вылетают
## последние бомбы, и он разлетается на куски. Только вид: награды и руины даёт сам дом (monster_hous.gd).

signal burst   # разлетелся: пора ставить руины и сыпать золото

const GREEN := Color(0.4, 1.0, 0.5)
const AGONY := 1.5             # сколько его трясёт
const BLASTS := 7              # взрывов за это время
const LAST_BOMBS := 6          # хлопушек из трубы: красивые, но уже не ранят
const PIECE := 46.0            # размер куска на экране
const BOMB_SCENE := preload("res://Building/monstr_bullet.tscn")

var house: Node2D              # сам дом
var body: Node2D               # его картинка
var tree: Sprite2D             # дерево с сердцем
var heart: Vector2             # где было сердце
var chimney: Vector2

var _shake: float = 0.0
var _body_x: float
var _size: Vector2             # дом на экране

func _ready() -> void:
	_body_x = body.position.x
	var frame: Texture2D = body.sprite_frames.get_frame_texture(body.animation, body.frame)
	_size = frame.get_size() * body.global_scale.abs()
	Juice.ground(GroundFx.BOLT, heart, 12.0, GREEN, 0.5, body.global_position)
	Juice.ground(GroundFx.CRACK, Vector2(house.global_position.x, Gib.GROUND - 3.0), 330.0, GREEN, AGONY + 1.0)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "_shake", 9.0, AGONY)
	for i in BLASTS:
		tween.tween_callback(_small_blast).set_delay(AGONY * (i + 0.6) / BLASTS)
	for i in LAST_BOMBS:
		tween.tween_callback(_fire_cracker.bind(i)).set_delay(AGONY * (i + 1.0) / LAST_BOMBS)
	tween.chain().tween_callback(_burst)

func _process(_delta: float) -> void:
	body.position.x = _body_x + randf_range(-_shake, _shake)
	body.rotation = randf_range(-_shake, _shake) * 0.003

func _small_blast() -> void:
	var at := body.global_position + Vector2(randf_range(-0.4, 0.4), randf_range(-0.35, 0.4)) * _size
	Juice.explosion(at, 0.4, [GREEN, Juice.FIRE].pick_random())
	Juice.spray(at, Spray.WOOD, 9, Vector2.UP)
	Sounds.play("Бомба_взрыв", at, 0.1, 1.25)

# Хлопушка: взрывается ещё в воздухе
func _fire_cracker(number: int) -> void:
	var bomb := BOMB_SCENE.instantiate()
	bomb.harmless = true
	bomb.fuse = randf_range(0.75, 1.25)
	house.get_parent().add_child(bomb)
	bomb.global_position = chimney
	var side := 1.0 if number % 2 == 0 else -1.0
	bomb.velocity = Vector2(side * randf_range(90.0, 420.0), randf_range(-700.0, -480.0))
	Juice.spray(chimney, Spray.EMBERS, 8, Vector2.UP, GREEN)
	Sounds.play("Бомба_выстрел", chimney, 0.1, 1.15)

func _burst() -> void:
	set_process(false)
	var ground := Vector2(house.global_position.x, Gib.GROUND - 3.0)
	_break(body, body.sprite_frames.get_frame_texture(body.animation, body.frame), ground)
	_break(tree, tree.texture, Vector2(tree.global_position.x, Gib.GROUND))
	for part in body.find_children("*", "Sprite2D", true, false):  # корона и черепа логова
		if part.is_visible_in_tree():
			Gib.throw(house.get_parent(), part, Vector2(randf_range(-200.0, 200.0), -700.0), Color.WHITE)
	body.hide()
	tree.hide()
	Juice.slow(0.2, 0.9)
	Juice.explosion(body.global_position, 1.0, Juice.FIRE)
	Juice.explosion(heart, 0.7, GREEN)
	Juice.screen_flash(Color(1.0, 0.95, 0.8), 0.3)
	Juice.ground(GroundFx.WAVE, ground, 620.0, Juice.GOLD, 0.8)
	Juice.ground(GroundFx.WAVE, ground, 400.0, GREEN, 0.5)
	Juice.spray(body.global_position, Spray.WOOD, 55, Vector2.UP)
	Juice.spray(body.global_position, Spray.STONES, 30, Vector2.UP)
	Juice.spray(body.global_position, Spray.SOULS, 40, Vector2.UP, GREEN)
	for i in 7:  # пыль катится в обе стороны
		Juice.spray(ground + Vector2((i - 3) * _size.x * 0.22, 0.0), Spray.DUST, 8, Vector2(signf(i - 3.0), -0.4))
	Sounds.play("Бомба_взрыв", ground, 0.0, 0.55)
	Sounds.play("Дом_рушится", ground, 0.0, 0.8)
	burst.emit()

# Режет картинку на куски и бросает их от середины взрыва
func _break(picture: Node2D, texture: Texture2D, center: Vector2) -> void:
	var sheet := texture
	var area := Rect2(Vector2.ZERO, texture.get_size())
	if texture is AtlasTexture:
		sheet = texture.atlas
		area = texture.region
	var scale_now := picture.global_scale.abs()
	var columns := maxi(roundi(area.size.x * scale_now.x / PIECE), 2)
	var rows := maxi(roundi(area.size.y * scale_now.y / PIECE), 2)
	var step := area.size / Vector2(columns, rows)
	for row in rows:
		for column in columns:
			var piece := Sprite2D.new()
			piece.texture = sheet
			piece.region_enabled = true
			piece.region_rect = Rect2(area.position + step * Vector2(column, row), step)
			piece.position = step * (Vector2(column, row) + Vector2(0.5, 0.5)) - area.size / 2.0
			picture.add_child(piece)
			var away := piece.global_position - center
			Gib.throw(house.get_parent(), piece, Vector2(away.x * randf_range(1.5, 4.0) + randf_range(-60.0, 60.0),
				randf_range(-720.0, -220.0)), Color.WHITE)
			piece.queue_free()
