class_name SkeletonKing
extends CharacterBody2D
## Босс: Король скелетов. Выходит из руин, когда дома монстров разрушены.
## Идёт к лавке и бьёт её, но если герой рядом — переключается на него.
## Призывает свиту, а на половине здоровья впадает в ярость.
## Иногда чихает — и из-под него разбегаются паучки.

signal died
signal summon_requested(count: int, from: Vector2)

# Имена не должны совпадать с полями skeleton.gd: сцена унаследована от скелета,
# и Godot при смене скрипта переносит значения одноимённых полей (было бы 30 HP)
@export var king_health: int = 2000
@export var walk_speed: float = 70.0
@export var damage: int = 35               ## Урон герою
@export var shop_hit: int = 40          ## Урон лавке
@export var chase_range: float = 500.0     ## С какого расстояния замечает героя
@export var rest_time: float = 1.0         ## Пауза между ударами
@export var summon_interval: float = 15.0  ## Как часто призывает свиту
@export var summon_count: int = 2          ## Скелетов в свите (в ярости +1)
@export var sneeze_min: float = 9.0        ## Пауза между чихами, от (сек)
@export var sneeze_max: float = 15.0       ## Пауза между чихами, до (сек)
@export var spider_count: int = 5          ## Паучков за один чих
@export var gold_reward: int = 60
@export var diamond_reward: int = 10

enum State { WALK, ATTACK, REST, DEATH, SNEEZE }

const BODY_SCALE := 2.2                    # во сколько раз крупнее скелета
const FLOOR_Y := 565.0                     # высота центра тела, когда стоит на полу
const FALL_LIMIT_Y := 900.0
const HERO_STOP_DIST := 70.0               # меньше дальности меча героя (~86), чтобы он мог ответить
const SHOP_STOP_DIST := 150.0
const STRIKE_TIME := 0.5                   # момент удара внутри анимации "Atack"
const STRIKE_LENGTH := 0.12
const SNEEZE_TIME := 0.8                   # сколько набирает воздух перед «апчхи»
const SNEEZE_LENGTH := 1.4
const MAX_SPIDERS := 12
const COLOR_NORMAL := Color(1.3, 1.1, 0.6)
const COLOR_RAGE := Color(1.7, 0.6, 0.45)

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var lights: Node2D = $Light
@onready var rig: SkeletonRig = $AnimatedSprite2D/Rig
@onready var hit_shape: CollisionShape2D = $AtackDirection/DamageBox/HitBox/CollisionHitBox
@onready var hurt_shape: CollisionShape2D = $AtackDirection/DamageBox/HurtBox/CollisionHurtBox

var health: int
var alive: bool = true
var raging: bool = false
var direction: int = 1
var state: State = State.WALK
var _state_time: float = 0.0
var _struck: bool = false
var _target_is_hero: bool = false
var _summon_left: float
var _sneeze_left: float
var _sneezed: bool = false

func _ready() -> void:
	if health <= 0:
		health = king_health  # при загрузке сохранения здоровье задано заранее
	_summon_left = summon_interval * 0.5
	_sneeze_left = randf_range(sneeze_min, sneeze_max)
	add_to_group("bosses")
	lights.add_to_group("entity_lights")
	animation_player.play("RESET")
	_build_body()
	StepSounds.add(self, rig, func(): return "Шаг_Король")
	Sounds.ui("Король_рёв")  # слышно, где бы ни был герой
	_flip(-1 if position.x > 0 else 1)
	_check_rage()
	_enter(State.WALK)

# Сцена унаследована от обычного скелета — здесь он вырастает до босса
func _build_body() -> void:
	sprite.scale *= BODY_SCALE
	sprite.self_modulate = COLOR_NORMAL
	$SmokeSprite.scale *= BODY_SCALE
	$SmokeSprite.position *= BODY_SCALE
	var body := CapsuleShape2D.new()
	body.radius = 26.0
	body.height = 176.0
	$CollisionShape2D.shape = body
	var hurt := CapsuleShape2D.new()
	hurt.radius = 32.0
	hurt.height = 170.0
	hurt_shape.shape = hurt
	var hit := CircleShape2D.new()
	hit.radius = 45.0
	hit_shape.shape = hit
	hit_shape.disabled = true
	rig.dress_as_king()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if position.y > FALL_LIMIT_Y:
		position.y = FLOOR_Y
		velocity.y = 0.0
	_state_time += delta
	match state:
		State.WALK:   _walk()
		State.ATTACK: _attack()
		State.REST:   _rest()
		State.SNEEZE: _sneeze()
	if alive:
		_update_summon(delta)
		_sneeze_left -= delta
	move_and_slide()

func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	velocity.x = 0.0
	hit_shape.set_deferred("disabled", true)
	rig.head_offset = Vector2.ZERO
	rig.head_tilt = 0.0
	rig.set_crown_hop(0.0)
	# Огни глаз не умеют следовать за чихающей головой — на это время прячем
	for eye_light in [$Light/PointLight2D2, $Light/PointLight2D3]:
		eye_light.visible = state != State.SNEEZE
	match state:
		State.SNEEZE:
			_sneezed = false
			animation_player.play("Idle")
		State.WALK:
			animation_player.play("Walk")
		State.ATTACK:
			_struck = false
			Sounds.play("Король_удар", global_position)
			animation_player.play("Atack")
		State.REST:
			animation_player.play("Idle")
		State.DEATH:
			animation_player.play("Death")

# Герой рядом — бьём его, иначе идём к лавке
func _pick_target_x() -> float:
	var hero = Signals.player
	_target_is_hero = is_instance_valid(hero) and hero.alive \
		and abs(hero.global_position.x - global_position.x) <= chase_range
	if _target_is_hero:
		return hero.global_position.x
	return Signals.shop.global_position.x if Signals.shop else 0.0

func _walk() -> void:
	if _sneeze_left <= 0.0:
		_sneeze_left = randf_range(sneeze_min, sneeze_max)
		_enter(State.SNEEZE)
		return
	var dx := _pick_target_x() - global_position.x
	if dx != 0.0:
		_flip(1 if dx > 0.0 else -1)
	if abs(dx) <= (HERO_STOP_DIST if _target_is_hero else SHOP_STOP_DIST):
		_enter(State.ATTACK)
		return
	velocity.x = direction * walk_speed * (1.5 if raging else 1.0)

func _attack() -> void:
	if not _struck and _state_time >= STRIKE_TIME:
		_struck = true
		hit_shape.set_deferred("disabled", false)  # дальше — _on_hit_box_area_entered
		if not _target_is_hero and Signals.shop:
			Sounds.play("Удар_по_лавке", Signals.shop.global_position, 0.04, 0.8)
			Signals.shop.health -= shop_hit
			Signals.shop.animation_text(shop_hit)
	elif _state_time >= STRIKE_TIME + STRIKE_LENGTH and not hit_shape.disabled:
		hit_shape.set_deferred("disabled", true)
	if _state_time >= animation_player.get_animation("Atack").length:
		_enter(State.REST)

func _rest() -> void:
	if _state_time >= (rest_time * 0.6 if raging else rest_time):
		_enter(State.WALK)

# А-а-а... — голова назад, ЧХИ! — рывок вперёд, корона подлетает, бегут паучки
func _sneeze() -> void:
	if _state_time < SNEEZE_TIME:
		var k := smoothstep(0.0, SNEEZE_TIME, _state_time)
		rig.head_offset = Vector2(-4.0, -2.5) * k + Vector2(sin(_state_time * 45.0) * 0.4 * k, 0.0)
		rig.head_tilt = -0.45 * k
		return
	if not _sneezed:
		_sneezed = true
		Sounds.play("Король_чих", global_position)
		_release_spiders()
		_show_sneeze_text()
	var after := _state_time - SNEEZE_TIME
	var back := 1.0 - smoothstep(0.12, SNEEZE_LENGTH - SNEEZE_TIME, after)
	rig.head_offset = Vector2(6.0, 4.0) * back
	rig.head_tilt = 0.5 * back
	rig.set_crown_hop(maxf(0.0, sin(minf(after / 0.45, 1.0) * PI)) * 7.0)
	if _state_time >= SNEEZE_LENGTH:
		_enter(State.WALK)

func _release_spiders() -> void:
	for i in spider_count:
		if get_tree().get_nodes_in_group("spiders").size() >= MAX_SPIDERS:
			return
		var spider := Spider.new()
		spider.position = position + Vector2(randf_range(-30.0, 30.0), 70.0)
		spider.velocity = Vector2(randf_range(-160.0, 160.0), randf_range(-220.0, -110.0))
		get_parent().add_child(spider)

func _show_sneeze_text() -> void:
	var label := Label.new()
	label.text = "АПЧХИ!"
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Color(0.75, 1.0, 0.6))
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.05))
	label.add_theme_constant_override("outline_size", 8)
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED  # видно и ночью
	label.material = glow
	label.position = Vector2(direction * 60.0 - 70.0, -150.0)
	add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 50.0, 1.0)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.5)
	tween.tween_callback(label.queue_free)

func _update_summon(delta: float) -> void:
	_summon_left -= delta
	if _summon_left <= 0.0:
		_summon_left = summon_interval
		summon_requested.emit(summon_count + (1 if raging else 0), global_position)

func _flip(d: int) -> void:
	direction = d
	sprite.flip_h = d < 0
	lights.scale = Vector2(d * BODY_SCALE, BODY_SCALE)
	hit_shape.position = Vector2(d * 65.0, 50.0)

func take_damage(amount: int) -> void:
	if not alive:
		return
	health = maxi(health - amount, 0)
	Signals.boss_health_changed.emit(health, king_health)
	if health == 0:
		_die()
		return
	var was_raging := raging
	_check_rage()
	if raging and not was_raging:
		Sounds.ui("Король_рёв")
	sprite.self_modulate = Color(3, 3, 3)
	create_tween().tween_property(sprite, "self_modulate", COLOR_RAGE if raging else COLOR_NORMAL, 0.15)

func _check_rage() -> void:
	if not raging and health <= king_health / 2.0:
		raging = true
		sprite.self_modulate = COLOR_RAGE

func _die() -> void:
	alive = false
	Sounds.play("Король_гибель", global_position, 0.0)
	hurt_shape.set_deferred("disabled", true)
	_enter(State.DEATH)
	await animation_player.animation_finished
	animation_player.play("smoke")
	await animation_player.animation_finished
	Gold.spawn(get_parent(), global_position, gold_reward, 250.0, 600.0)
	Diamond.spawn(get_parent(), global_position, diamond_reward, 200.0, 600.0)
	died.emit()
	queue_free()

func _on_hit_box_area_entered(_area: Area2D) -> void:
	if alive and Signals.player:
		Signals.player.take_damage(damage, global_position.x)
