extends Area2D

var home_hearth: int = Balance.SHOP_HEALTH    # здоровье лавки в первый день
@export var home_remote: int         = 2      # Количество восстанавливаемого здоровья за один раз
@export var home_remote_timer: float = 0.5    # Время последующего восстановления

@onready var  animation = $AnimationPlayer
@onready var damage_text_health = $Progress/DamageText
@onready var timer = $AddHealth
@onready var ligth = $Light
@onready var visual: Node2D = $Visual

const HIT_COLOR := Color(1.12, 0.82, 0.78)  # чем подкрашивается лавка от удара
const HIT_LIGHT := 0.35                    # сила красного света вокруг
const HIT_FADE := 0.4                      # за сколько секунд проходит
const WALL := 119.0                        # от середины лавки до стены
const PEEK := 48.0                         # на сколько лавка привстаёт ночью

var _hit_light := PointLight2D.new()
var legs := ChickenLegs.new()             # курьи ножки: до финала их почти не видно
var _hit_tween: Tween
var _legs_tween: Tween
var _visual_x: float

var health = home_hearth:
	set(value):
		if is_destroyed:
			return
		health = maxi(value, 1 if Tuning.strong_shop else 0)
		Signals.shop_health_progress.emit(health)
		if health == 0:
			is_destroyed = true
			Signals.shop_destroyed.emit()

var is_destroyed: bool = false


var max_value_health: int

func _ready() -> void:
	Signals.shop = self
	#ligth.add_to_group("entity_lights")
	timer.wait_time = home_remote_timer
	max_value_health = health
	damage_text_health.modulate.a = 255
	_visual_x = visual.position.x
	_hit_light.texture = $Light/PointLight2D.texture
	_hit_light.color = Color(1.0, 0.15, 0.1)
	_hit_light.texture_scale = 1.3
	_hit_light.position = Vector2(0, -60)
	_hit_light.energy = 0.0
	_hit_light.enabled = false
	add_child(_hit_light)
	visual.add_child(legs)
	visual.move_child(legs, 0)  # позади стен

## Лавку ударили: глухой звук, красный отсвет, пыль со стены. from_x — где стоит враг,
## heavy — удар Короля: ниже и с тряской, blade — где меч скелета коснулся стены
func take_hit(amount: int, from_x: float, heavy: bool = false, blade := Vector2.INF) -> void:
	if is_destroyed:
		return
	var side := 1.0 if from_x > global_position.x else -1.0
	var pitch := 0.8 if heavy else 1.0
	Sounds.play("Удар_по_лавке", global_position, 0.04, pitch)
	Sounds.play("Глухой_удар", global_position, 0.07, pitch)
	_show_hit(side, 1.6 if heavy else 1.0, blade)
	if blade != Vector2.INF:
		Juice.spray(blade, Spray.BLADE, 8, Vector2(side, -0.5))
		Juice.glint(blade, 15.0, Color(0.6, 1.0, 0.55))
	animation_text(amount)
	health -= amount  # последним: лавка может рухнуть, и игра встанет на паузу

## Ночью лавка иногда привстаёт на курьи ножки, скребёт землю и садится обратно: намёк на финал
func stretch() -> void:
	if is_destroyed or legs.visible:
		return
	Sounds.play("Лавка_скрип", global_position, 0.05)
	legs.plant()
	var tween := create_tween()
	_legs_tween = tween
	tween.tween_property(legs, "lift", PEEK, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(legs, "wiggle", 1.0, 0.15)
	tween.tween_interval(1.0)
	tween.tween_property(legs, "wiggle", 0.0, 0.15)
	tween.tween_property(legs, "lift", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		Sounds.play("Лавка_шаг", global_position, 0.05, 1.1)
		Juice.spray(global_position + Vector2(0.0, 80.0), Spray.DUST, 10, Vector2.UP))

## Лавка встаёт на курьи ножки: в финале и на свист Бабы-яги — во весь рост, ночью сытая — пониже (hut_kick.gd)
func stand_up(time: float = 1.4, height: float = ChickenLegs.STAND) -> void:
	if _legs_tween:
		_legs_tween.kill()
	legs.wiggle = 0.0
	legs.plant()
	Sounds.play("Лавка_скрип", global_position, 0.0, 0.9)
	var tween := create_tween()
	_legs_tween = tween
	tween.tween_property(legs, "lift", height, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for side in [-1.0, 1.0]:
		Juice.spray(global_position + Vector2(side * WALL, 80.0), Spray.DUST, 14, Vector2(side * 0.3, -1.0))
	await tween.finished

## Нагулялась: садится на землю, ножки прячутся
func sit_down() -> void:
	if _legs_tween:
		_legs_tween.kill()
	_legs_tween = create_tween()
	_legs_tween.tween_property(legs, "lift", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_legs_tween.tween_callback(func():
		Sounds.play("Лавка_шаг", global_position, 0.05, 0.9)
		Juice.spray(global_position + Vector2(0.0, 80.0), Spray.DUST, 16, Vector2.UP))

## Паучок грызёт стену: тихо, без вспышки — их много
func nibble(amount: int, from_x: float) -> void:
	if is_destroyed:
		return
	var side := 1.0 if from_x > global_position.x else -1.0
	Juice.spray(Vector2(from_x - side * 8.0, Gib.GROUND - 14.0), Spray.WOOD, 2, Vector2(side, -0.8), Color(0.45, 0.3, 0.18))
	Sounds.play("Паук_укус", Vector2(from_x, global_position.y), 0.1, 0.8)
	health -= amount

func _show_hit(side: float, power: float, blade: Vector2) -> void:
	var wall := global_position + Vector2(side * WALL, 45.0)
	if blade == Vector2.INF:
		Juice.spray(wall, Spray.DUST, int(7 * power), Vector2(side, -0.6))
	else:
		wall = blade  # без облака пыли: оно прячет остриё
	Juice.spray(wall, Spray.WOOD, int(4 * power), Vector2(side, -0.8), Color(0.45, 0.3, 0.18))
	Juice.shake_at(wall, 0.1 * power)
	if _hit_tween:
		_hit_tween.kill()
	visual.modulate = HIT_COLOR
	visual.position.x = _visual_x - side * 3.0 * power
	_hit_light.enabled = true
	_hit_light.energy = HIT_LIGHT * power
	_hit_tween = create_tween().set_parallel(true)
	_hit_tween.tween_property(visual, "modulate", Color.WHITE, HIT_FADE)
	_hit_tween.tween_property(visual, "position:x", _visual_x, HIT_FADE).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_hit_tween.tween_property(_hit_light, "energy", 0.0, HIT_FADE)
	_hit_tween.chain().tween_callback(_hit_light.set.bind("enabled", false))

# Сердечко с домиком: не больше полного здоровья
func repair(amount: int) -> void:
	health = mini(health + amount, max_value_health)

func animation_text(damge):
	damage_text_health.text = str(damge)
	animation.play("TextVisual")
	
func _on_add_health_timeout() -> void:
	if health  < max_value_health:
		repair(home_remote)
	else:
		health = max_value_health	
		damage_text_health.text = ""
