class_name SkeletonKing
extends CharacterBody2D
## Босс: Король скелетов. Выходит из руин, когда дома монстров разрушены.
## Идёт к лавке и бьёт её, но если герой рядом — переключается на него.
## Кто подобрался со спины, того он накрывает ударом по кругу: топает ногой, и из трещин идёт газ.
## Раз в 10–15 секунд прыгает на обе ноги — вокруг встают скелеты, которые гонятся за героем.
## На половине здоровья впадает в ярость: всё то же, но чаще.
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
@export var summon_min: float = 10.0       ## Пауза между призывами свиты, от (сек)
@export var summon_max: float = 15.0       ## Пауза между призывами свиты, до (сек)
@export var summon_count: int = 5          ## Скелетов в свите (в ярости +2)
@export var stomp_damage: int = 30         ## Урон топота всем вокруг
@export var stomp_radius: float = 150.0    ## Докуда он достаёт в обе стороны
@export var stomp_interval: float = 5.0    ## Как часто может топать (в ярости чаще)
@export var sneeze_min: float = 9.0        ## Пауза между чихами, от (сек)
@export var sneeze_max: float = 15.0       ## Пауза между чихами, до (сек)
@export var spider_count: int = 5          ## Паучков за один чих
@export var gold_reward: int = 60
@export var diamond_reward: int = 10

enum State { WALK, ATTACK, REST, DEATH, SNEEZE, STOMP, LEAP, RISE }

const BODY_SCALE := 2.2                    # во сколько раз крупнее скелета
const FLOOR_Y := 565.0                     # высота центра тела, когда стоит на полу
const FALL_LIMIT_Y := 900.0
const HERO_STOP_DIST := 70.0               # меньше дальности меча героя (~86), чтобы он мог ответить
const SHOP_STOP_DIST := 147.0
const STRIKE_TIME := 0.5                   # момент удара внутри анимации "Atack"
const STRIKE_LENGTH := 0.12
const SNEEZE_TIME := 0.8                   # сколько набирает воздух перед «апчхи»
const SNEEZE_LENGTH := 1.4
const MAX_SPIDERS := 12
const STOMP_TIME := 1.0                    # сколько заносит ногу: время отбежать, закрыться или проскользнуть
const STOMP_LENGTH := 1.55
const EMERGE_TIME := 2.2                     # выбирается из-под земли; пока лезет, никого не бьёт и сам неуязвим
const CROUCH_TIME := 0.5                   # приседает перед прыжком
const LEAP_SPEED := 520.0
const LAND_REST := 0.6                     # приходит в себя после приземления
const LEAP_LIMIT := 3.0                    # не приземлился за столько — что-то не так, прекращаем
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
var _stomp_left: float = 0.0   # меньше нуля — сколько уже готов топнуть
var _pebbles_left: float = 0.0
var _stomped: bool = false
var _landed_at: float = -1.0
var _sneeze_left: float
var _sneezed: bool = false

func _init() -> void:
	Tuning.apply(self, "king")

func _ready() -> void:
	var newborn := health <= 0
	if newborn:
		health = king_health  # при загрузке сохранения здоровье задано заранее
	_summon_left = randf_range(summon_min, summon_max)
	_sneeze_left = randf_range(sneeze_min, sneeze_max)
	add_to_group("bosses")
	lights.add_to_group("entity_lights")
	animation_player.play("RESET")
	_build_body()
	StepSounds.add(self, rig, func(): return "Шаг_Король")
	Sounds.ui("Король_рёв")  # слышно, где бы ни был герой
	_flip(-1 if position.x > 0 else 1)
	_check_rage()
	_enter(State.RISE if newborn else State.WALK)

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
		State.STOMP:  _stomp(delta)
		State.LEAP:   _leap()
	if alive and state != State.RISE:
		_summon_left -= delta
		_stomp_left -= delta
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
	rig.near_lift = 0.0
	rig.far_lift = 0.0
	rig.sword_up = 0.0
	# Огни глаз не умеют следовать за чихающей головой — на это время прячем
	for eye_light in [$Light/PointLight2D2, $Light/PointLight2D3]:
		eye_light.visible = state != State.SNEEZE
	match state:
		State.SNEEZE:
			_sneezed = false
			animation_player.play("Idle")
		State.STOMP:
			_stomped = false
			animation_player.play("Idle")
			Sounds.play("Король_удар", global_position, 0.04, 0.75)
			Juice.ground(GroundFx.WARNING, _ground(), stomp_radius, Juice.POISON, STOMP_TIME)
		State.LEAP:
			_landed_at = -1.0
			animation_player.play("Idle")
			Juice.ground(GroundFx.RUNES, _ground(), 230.0, Juice.GRAVE, CROUCH_TIME + 2.0)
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
		State.RISE:
			_climb_out()

# Земля трескается, и он тяжело поднимается из неё
func _climb_out() -> void:
	animation_player.play("Idle")
	hurt_shape.set_deferred("disabled", true)
	lights.visible = false
	create_tween().tween_callback(lights.show).set_delay(EMERGE_TIME * 0.5)
	Juice.ground(GroundFx.CRACK, _ground(), 260.0, Juice.GRAVE, EMERGE_TIME + 0.8)
	Juice.shake_at(_ground(), 0.6)
	await Climb.out(rig, SkeletonRig.GROUND, 80.0, EMERGE_TIME).done
	Juice.shake_at(_ground(), 0.5)
	hurt_shape.set_deferred("disabled", false)
	if alive:
		_enter(State.WALK)

# Герой рядом — бьём его, иначе идём к лавке
func _pick_target_x() -> float:
	var hero = Signals.player
	_target_is_hero = is_instance_valid(hero) and hero.alive \
		and abs(hero.global_position.x - global_position.x) <= chase_range
	if _target_is_hero:
		return hero.global_position.x
	return Signals.shop.global_position.x if Signals.shop else 0.0

# Особые приёмы важнее обычного удара. true — начал
func _special_move() -> bool:
	if _summon_left <= 0.0:
		_summon_left = randf_range(summon_min, summon_max)
		_enter(State.LEAP)
		return true
	var hero = Signals.player
	if _stomp_left > 0.0 or not is_instance_valid(hero) or not hero.alive:
		return false
	var dx: float = hero.global_position.x - global_position.x
	var behind := dx * direction < 0.0
	# За спиной — сразу, а того, кто дерётся лицом к лицу, топчет вдвое реже
	if absf(dx) < stomp_radius * 0.8 and (behind or _stomp_left <= -stomp_interval):
		_stomp_left = stomp_interval * (0.7 if raging else 1.0)
		_enter(State.STOMP)
		return true
	return false

func _walk() -> void:
	if _special_move():  # раньше, чем повернётся к герою
		return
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
		_slam()
		if not _target_is_hero and Signals.shop:
			Signals.shop.take_hit(shop_hit, global_position.x, true)
	elif _state_time >= STRIKE_TIME + STRIKE_LENGTH and not hit_shape.disabled:
		hit_shape.set_deferred("disabled", true)
	if _state_time >= animation_player.get_animation("Atack").length:
		_enter(State.REST)

# Меч Короля бьёт так, что вздрагивает земля
func _slam() -> void:
	var ground := Vector2(global_position.x + direction * 85.0, Gib.GROUND - 4.0)
	Juice.shake_at(ground, 0.5)
	Juice.spray(ground, Spray.DUST, 16, Vector2.UP)
	Juice.spray(ground, Spray.SPARKS, 12, Vector2.UP)

func _rest() -> void:
	if _special_move():
		return
	if _state_time >= (rest_time * 0.6 if raging else rest_time):
		_enter(State.WALK)

func _ground() -> Vector2:
	return Vector2(global_position.x, Gib.GROUND - 3.0)

# Заносит ногу, земля дрожит — БУМ! Бьёт всех вокруг, из трещин валит газ
func _stomp(delta: float) -> void:
	if _state_time < STOMP_TIME:
		var k := smoothstep(0.0, STOMP_TIME * 0.7, _state_time)
		rig.near_lift = 15.0 * k
		rig.head_tilt = -0.25 * k
		rig.head_offset = Vector2(sin(_state_time * 55.0) * 0.5 * k, 0.0)
		_pebbles_left -= delta
		if _pebbles_left <= 0.0:
			_pebbles_left = 0.07
			var at := _ground() + Vector2(randf_range(-stomp_radius, stomp_radius), 0.0)
			Juice.spray(at, Spray.STONES, 1, Vector2.UP)
			Juice.spray(at, Spray.GOO, 1, Vector2.UP)
			Juice.shake_at(at, 0.05)
		return
	if not _stomped:
		_stomped = true
		rig.near_lift = 0.0
		_stomp_hit()
	var back := 1.0 - smoothstep(0.1, STOMP_LENGTH - STOMP_TIME, _state_time - STOMP_TIME)
	rig.head_tilt = 0.3 * back
	rig.head_offset = Vector2(2.0, 4.0) * back
	rig.set_crown_hop(maxf(0.0, sin(minf((_state_time - STOMP_TIME) / 0.4, 1.0) * PI)) * 5.0)
	if _state_time >= STOMP_LENGTH:
		_enter(State.WALK)

func _stomp_hit() -> void:
	var ground := _ground()
	Juice.squash(rig, 0.0, 0.14)
	Juice.ground(GroundFx.CRACK, ground, stomp_radius, Juice.POISON, 1.6)
	Juice.ground(GroundFx.WAVE, ground, stomp_radius * 1.15, Juice.POISON, 0.45)
	Juice.spray(ground, Spray.STONES, 26, Vector2.UP)
	Juice.spray(ground, Spray.DUST, 22, Vector2.UP)
	Juice.shake_at(ground, 0.9)
	Juice.screen_flash(Juice.POISON, 0.14)
	if Juice.near(ground):
		Juice.stop(0.08)
	Sounds.play("Гул_удара", ground, 0.03, 0.55)
	Sounds.play("Бомба_взрыв", ground, 0.05, 0.8)
	GasCloud.release(get_parent(), ground, stomp_radius * 1.15)
	var hero = Signals.player
	if is_instance_valid(hero) and absf(hero.global_position.x - global_position.x) <= stomp_radius:
		hero.take_damage(stomp_damage, global_position.x)

# Приседает, взлетает и приземляется на обе ноги: мёртвые встают
func _leap() -> void:
	if _landed_at < 0.0 and _state_time < CROUCH_TIME:
		var k := smoothstep(0.0, CROUCH_TIME, _state_time)
		rig.squash = Vector2(1.0 + 0.22 * k, 1.0 - 0.22 * k)
		rig.sword_up = k
		return
	if velocity.y == 0.0 and _landed_at < 0.0 and rig.far_lift == 0.0:  # толчок
		velocity.y = -LEAP_SPEED
		rig.squash = Vector2(0.86, 1.16)
		rig.near_lift = 8.0
		rig.far_lift = 8.0
		Juice.spray(_ground(), Spray.DUST, 14, Vector2.UP)
		return
	if _landed_at < 0.0:
		rig.set_crown_hop(clampf(velocity.y * 0.015, 0.0, 6.0))  # корона отстаёт при падении
		if (is_on_floor() and velocity.y >= 0.0 and _state_time > CROUCH_TIME + 0.2) or _state_time > LEAP_LIMIT:
			_landed_at = _state_time
			_land()
		return
	rig.sword_up = 1.0 - smoothstep(0.1, LAND_REST, _state_time - _landed_at)
	if _state_time >= _landed_at + LAND_REST:
		_enter(State.WALK)

func _land() -> void:
	var ground := _ground()
	rig.near_lift = 0.0
	rig.far_lift = 0.0
	rig.set_crown_hop(0.0)
	Juice.squash(rig, 0.0, 0.25)
	Juice.ground(GroundFx.WAVE, ground, 320.0, Juice.GRAVE, 0.6)
	Juice.ground(GroundFx.CRACK, ground, 260.0, Juice.GRAVE, 1.3)
	Juice.spray(ground, Spray.STONES, 34, Vector2.UP)
	Juice.spray(ground, Spray.SOULS, 40, Vector2.UP)
	Juice.shake_at(ground, 1.0)
	Juice.screen_flash(Juice.GRAVE, 0.2)
	if Juice.near(ground):
		Juice.slow(0.35, 0.3)
	Sounds.play("Гул_удара", ground, 0.03, 0.45)
	Sounds.play("Из_могилы", ground)
	summon_requested.emit(summon_count + (2 if raging else 0), global_position)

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

func _flip(d: int) -> void:
	direction = d
	sprite.flip_h = d < 0
	lights.scale = Vector2(d * BODY_SCALE, BODY_SCALE)
	hit_shape.position = Vector2(d * 65.0, 50.0)

func take_damage(amount: int) -> void:
	if not alive:
		return
	health = maxi(health - amount, 0)
	var dir := Juice.away_from_hero(global_position)
	Juice.number(global_position + Vector2(0, -110), amount)
	Juice.spray(global_position, Spray.BONES, 8, Vector2(dir, -0.8))
	Signals.boss_health_changed.emit(health, king_health)
	if health == 0:
		_die()
		return
	var was_raging := raging
	_check_rage()
	if raging and not was_raging:
		Sounds.ui("Король_рёв")
		Juice.slow(0.25, 0.5)
		Juice.explosion(global_position, 0.9, Color(1.0, 0.3, 0.15))
	Juice.flash(rig)
	Juice.squash(rig, dir, 0.08)
	sprite.self_modulate = Color(3, 3, 3)
	create_tween().tween_property(sprite, "self_modulate", COLOR_RAGE if raging else COLOR_NORMAL, 0.15)

## Лазер и молния: хромой Король от них не закрывается (limping_king.gd)
func take_magic(amount: int) -> void:
	take_damage(amount)

func _check_rage() -> void:
	if not raging and health <= king_health / 2.0:
		raging = true
		sprite.self_modulate = COLOR_RAGE

func _die() -> void:
	alive = false
	Sounds.play("Король_гибель", global_position, 0.0)
	hurt_shape.set_deferred("disabled", true)
	_enter(State.DEATH)
	_fall_apart()
	await animation_player.animation_finished
	animation_player.play("smoke")
	await animation_player.animation_finished
	Gold.spawn(get_parent(), global_position, gold_reward, 250.0, 600.0)
	Diamond.spawn(get_parent(), global_position, diamond_reward, 200.0, 600.0)
	died.emit()
	queue_free()

# Гибель Короля — главное событие игры: время замирает, корона улетает первой
func _fall_apart() -> void:
	for eye_light in [$Light/PointLight2D2, $Light/PointLight2D3]:
		eye_light.visible = false
	get_tree().call_group("hunters", "crumble")  # свита держалась на его колдовстве
	rig.shatter(Juice.away_from_hero(global_position), 1.5)
	Juice.slow(0.15, 1.2)
	Juice.explosion(global_position, 1.0, Color(1.0, 0.8, 0.35))
	Juice.spray(global_position, Spray.BONES, 50, Vector2.UP)
	Juice.kill(global_position, 3.0)

func _on_hit_box_area_entered(_area: Area2D) -> void:
	if alive and Signals.player:
		Signals.player.take_damage(damage, global_position.x)
