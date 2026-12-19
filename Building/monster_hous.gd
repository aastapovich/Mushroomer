extends Area2D

signal destroyed(house: Node2D)

@export var home_hearth: int         = 1000  # HP дерева
@export var bomb_damage_min: int     = 50    # Мин. урон супер-бомбы
@export var bomb_damage_max: int     = 80    # Макс. урон супер-бомбы
@export var bomb_period_min: float   = 5.0   # Мин. период вылета (сек)
@export var bomb_period_max: float   = 10.0  # Макс. период вылета (сек)
@export var skeleton_spawn_interval: float = 20.0
@export var skeleton_spawn_limit: int = 10
@export var regen_per_second: float = 2.5  # Сколько HP дом возвращает в секунду
@export var regen_delay: float = 10.0      # Через сколько секунд без ударов начинает лечиться

@export var dormant: bool = false          # Спит: скрыт и ничего не делает, пока не придёт его день
@export var royal: bool = false            # Логово Короля: больше, бомбы чаще и с паучками
@export var royal_bomb_period: float = 5.0 # Как часто логово бросает бомбы (сек)
@export var royal_spiders: int = 3         # Паучков в каждой бомбе логова

@onready var light: Node2D = $Light
@onready var skeleton_scene: PackedScene = preload("res://Mobs/skeleton.tscn")
@onready var skeleton_timer: Timer = $SkeletonTimer
@onready var timer_bomb: Timer = $TimerBomb
@onready var animation_player: AnimationPlayer   = $AnimationPlayer
@onready var damage_text: Label                  = $DamageText
@onready var effects: Node2D                     = $Effects
@onready var damage_particles: CPUParticles2D    = $Effects/Damage
const HOME_CRASH_SCENE := preload("res://Building/home_crash.tscn")
# Позиции бомбы в локальных координатах MonsterHouse
const BOMB_START := Vector2(55.0, -90.0)    # Труба дома
const ROYAL_SIZE := 1.3                     # Во сколько раз логово больше обычного дома
const HOUSE_BOTTOM := 143.0                 # От центра дома до земли

var diamond_coin_count: int =5
var gold_coin_count: int = 30 
var current_health: int
var player_in_zone: bool = false
var _half_of_life: int
var _halt: bool = false
var is_destroyed: bool = false
var _since_damage: float = 0.0
var _regen_pool: float = 0.0  # накопленные доли HP

func _ready() -> void:
	add_to_group("monster_houses")
	_half_of_life = home_hearth/2
	light.add_to_group("entity_lights")
	timer_bomb.wait_time = bomb_period_max
	skeleton_timer.wait_time = skeleton_spawn_interval
	skeleton_timer.autostart = true
	current_health       = home_hearth
	damage_text.visible  = false
	effects.visible      = false
	_update_zone_visuals()
	if royal:
		_dress_as_lair()
	if dormant:
		_set_awake(false)
		return
	# спавнит первого скелета не дожидаясь таймера
	# (deferred: пока выполняется _ready, родитель ещё не принимает новых детей)
	spawn.call_deferred()

# Настал день этого дома: он появляется в лесу и начинает работать
func awaken() -> void:
	if not dormant or is_destroyed:
		return
	dormant = false
	_set_awake(true)
	skeleton_timer.start()
	spawn()

func _set_awake(awake: bool) -> void:
	visible = awake
	set_process(awake)
	set_deferred("monitoring", awake)
	$AtackDirection/DamageBox/HurtBox.set_deferred("monitorable", awake)
	if not awake:
		skeleton_timer.autostart = false
		skeleton_timer.stop()

func _dress_as_lair() -> void:
	var house := $AnimatedSprite2D
	house.scale *= ROYAL_SIZE
	house.position.y -= HOUSE_BOTTOM * (ROYAL_SIZE - 1.0)
	house.add_child(LairDecor.new())
	timer_bomb.wait_time = royal_bomb_period

# Герой перестал бить дерево — дом медленно лечится
func _process(delta: float) -> void:
	if current_health >= home_hearth:
		return
	_since_damage += delta
	if _since_damage < regen_delay:
		return
	_regen_pool += regen_per_second * delta
	var whole := int(_regen_pool)
	if whole == 0:
		return
	_regen_pool -= whole
	current_health = mini(current_health + whole, home_hearth)
	damage_text.text = str(current_health)
	if current_health == home_hearth:
		_update_zone_visuals()  # полностью здоров — сердце снова прячется

func _on_body_entered(body: Node2D) -> void:
	if body == Signals.player and not is_destroyed:
		player_in_zone = true
		_update_zone_visuals()


func _on_body_exited(body: Node2D) -> void:
	if body == Signals.player:
		player_in_zone = false
		_update_zone_visuals()


# Игрок ударил дерево
func _on_hurt_box_area_entered(area: Area2D) -> void:
	if area.owner != Signals.player:
		return
	if Signals.player:
		take_damage(Signals.player.damage_current + Signals.player.sword_bonus)

func take_damage(amount: int) -> void:
	if is_destroyed or dormant:
		return
	_since_damage = 0.0
	_regen_pool = 0.0
	current_health -=  amount
	if player_in_zone:
		animation_player.play("damage")
		animation_player.queue("default")
		animation_player.play("Plazma")
	damage_particles.restart()

	_update_zone_visuals()
	damage_text.text = str(current_health)

	if current_health <= 0:
		Sounds.play("Дом_рушится", global_position, 0.0)
		_on_destroyed()
	else:
		Sounds.play("Дом_ранен", Signals.player.global_position)  # бьют дерево, а не дом

func _launch_bomb() -> void:
	var bomb = preload("res://Building/monstr_bullet.tscn").instantiate()
	get_parent().add_child(bomb)
	# старт (труба)
	bomb.global_position = global_position + BOMB_START
	if royal:
		bomb.global_position += Vector2(BOMB_START.x, BOMB_START.y - HOUSE_BOTTOM) * (ROYAL_SIZE - 1.0)
		bomb.spiders = royal_spiders
	Sounds.play("Бомба_выстрел", bomb.global_position)
	_halt = current_health < _half_of_life
	bomb.spawn(_halt)

func _update_zone_visuals() -> void:
	var show_runtime_vfx := player_in_zone and current_health < home_hearth

	if player_in_zone:
		animation_player.play("default")
	else:
		animation_player.stop()

	effects.visible = show_runtime_vfx
	damage_text.visible = show_runtime_vfx
	if show_runtime_vfx:
		animation_player.play("default")
		if timer_bomb.is_stopped():  # <- добавить эту проверку
			timer_bomb.start()
	else:
		timer_bomb.stop()
		animation_player.stop()
		damage_particles.emitting = false

func _on_destroyed() -> void:
	# deferred: удар приходит посреди расчёта физики, новые тела в этот момент добавлять нельзя
	Gold.spawn.call_deferred(get_parent(), global_position, gold_coin_count, 250.0, 600.0)
	Diamond.spawn.call_deferred(get_parent(), global_position, diamond_coin_count, 200.0, 600.0)
	collapse()
	destroyed.emit(self)

# Превращает дом в руины. Отдельно от _on_destroyed: при загрузке — без наград и босса
func collapse() -> void:
	is_destroyed = true
	set_process(false)
	skeleton_timer.stop()
	player_in_zone = false
	_update_zone_visuals()
	var crash = HOME_CRASH_SCENE.instantiate()
	crash.add_to_group("house_ruins")
	crash.position = position  # точное совпадение позиции
	get_parent().add_child.call_deferred(crash)
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 1.5)
	tween.chain().tween_callback(queue_free)

func _on_timer_bomb_timeout() -> void:
	if player_in_zone:
		_launch_bomb()

func _on_skeleton_timer_timeout() -> void:
	if Global.sceleton_count > skeleton_spawn_limit:
		return
	else :
		spawn()

func spawn() -> void:
	if is_destroyed or dormant:
		return
	var sk = skeleton_scene.instantiate()
	# Позиция — до add_child: в _ready скелет выбирает по ней направление
	sk.position = position + Vector2(100, 100)
	get_parent().add_child(sk)

	if sk.has_node("Light"):
		var game_root = get_tree().get_root().get_node("Game")
		if game_root:
			sk.get_node("Light").modulate.a = game_root._lights_alpha

	Global.sceleton_count += 1
