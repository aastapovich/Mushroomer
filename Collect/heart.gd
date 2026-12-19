class_name Heart
extends CharacterBody2D
## Редкое сердечко из убитых врагов.
## HERO (красное) — жизнь герою, SHOP (золотое с домиком) — ремонт лавки.

enum Kind { HERO, SHOP }

const SIZE := 48.0  # ширина картинки на экране вместе с сиянием, пикс
const ART := {
	Kind.HERO: preload("res://Assets/World/CollectNew/heart_hero.png"),
	Kind.SHOP: preload("res://Assets/World/CollectNew/heart_shop.png"),
}

@export var lifetime: float = 20.0      ## Секунд до исчезновения
@export var shop_repair: int = 150      ## Сколько здоровья возвращает лавке

var kind: Kind = Kind.HERO
var _taken: bool = false

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	sprite.texture = ART[kind]
	sprite.scale = Vector2.ONE * SIZE / sprite.texture.get_width()
	$LifeTimer.start(lifetime)
	# Пульсация, чтобы сердечко было заметно среди монет
	var tween := create_tween().set_loops()
	tween.tween_property(sprite, "scale", sprite.scale * 1.2, 0.4).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "scale", sprite.scale, 0.4).set_trans(Tween.TRANS_SINE)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.x = move_toward(velocity.x, 0.0, 200.0 * delta)  # торможение
	move_and_slide()

func _on_life_timer_timeout() -> void:
	_vanish()

func _on_picup_area_body_entered(body: Node2D) -> void:
	if _taken or body != Signals.player:
		return
	if kind == Kind.HERO:
		body.add_life()
	else:
		Signals.shop.repair(shop_repair)
		body.hud.hint("Лавка отремонтирована: +%d 🏠" % shop_repair)
	_vanish()

func _vanish() -> void:
	_taken = true
	set_physics_process(false)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "position", position - Vector2(0, 150), 0.5)
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.chain().tween_callback(queue_free)

## Бросает кубик: с вероятностью chance роняет сердечко.
## Ненужное не выпадает: у целой лавки — только для героя, и наоборот.
static func try_drop(parent: Node, pos: Vector2, chance: float) -> void:
	if randf() >= chance:
		return
	var kinds: Array[Kind] = []
	if Signals.player.needs_life():
		kinds.append(Kind.HERO)
	if Signals.shop.health < Signals.shop.max_value_health:
		kinds.append(Kind.SHOP)
	if not kinds.is_empty():
		spawn(parent, pos, kinds.pick_random())

static func spawn(parent: Node, pos: Vector2, heart_kind: Kind) -> void:
	var heart: Heart = load("res://Collect/heart.tscn").instantiate()
	heart.kind = heart_kind
	parent.add_child(heart)
	heart.global_position = pos
	heart.velocity = Vector2(randf_range(-60.0, 60.0), -320.0)
