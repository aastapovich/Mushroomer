extends Area2D

signal destroyed(house: Node2D)

@export var home_hearth: int         = 1000  # HP дерева
@export var bomb_period: float = 6.0       # Как часто раненый дом бросает бомбы (сек)
@export var bomb_hurry: float = 0.6        # Во сколько раз короче пауза, когда он вот-вот рухнет
@export var bomb_spread: float = 400.0     # Как далеко от героя могут упасть остальные бомбы залпа
@export var skeleton_spawn_interval: float = 20.0
@export var skeleton_spawn_limit: int = 10
@export var regen_per_second: float = 2.5  # Сколько HP дом возвращает в секунду
@export var regen_delay: float = 10.0      # Через сколько секунд без ударов начинает лечиться

@export var dormant: bool = false          # Спит: скрыт и ничего не делает, пока не придёт его день
@export var royal: bool = false            # Логово Короля: больше, бомбы чаще и с паучками
@export var terem: bool = false            # Терем хромого Короля на болоте: свой рисунок, дерево со стороны лавки (terem_look.gd)
@export var royal_bomb_period: float = 4.5 # Как часто логово бросает бомбы (сек)
@export var royal_spiders: int = 5         # Паучков в каждой бомбе логова
@export var spider_fury: int = 1           # Во сколько раз больнее кусают эти паучки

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
const DOOR := Vector2(78.0, 101.0)          # Проём двери: отсюда выходят скелеты
const BOMB_GAP := 0.22                      # Между бомбами одного залпа (сек)
const ROYAL_SIZE := 1.3                     # Во сколько раз логово больше обычного дома
const HOUSE_SCALE := Vector2(0.4, 0.4)      # размер картинки в сцене: она нарисована в 2,5 раза крупнее
const HOUSE_BOTTOM := 143.0                 # От центра дома до земли
const HEART_HIDDEN := 40.0                  # Ширина сердца для удара, пока его не нашли
const HEART_OPEN := 140.0                   # ...и когда нашли: можно бить, стоя рядом с деревом

var current_health: int
var player_in_zone: bool = false
var _half_of_life: int
var _bombs_left: int = 0   # ещё не вылетели из этого залпа
var is_destroyed: bool = false
var reward_pending: bool = false  # дом уже пал, но награда ещё не вылетела: сохранение кладёт её в карман
var _recoil: Tween
# Где что у этого дома, от его середины. У логова и терема Короля — своё
var heart_at := Vector2(-399.0, 80.0)
var _door := DOOR
var _chimney_at := BOMB_START
var _house_scale := HOUSE_SCALE
var _inside := HouseInside.new()  # свет в окне и тень того, кто сейчас выйдет
var heart_found: bool = false:  # герой нашёл, куда бить: теперь можно показывать дорогу (guide.gd)
	set(value):
		heart_found = value
		_fit_heart()
var _tree := HeartTree.new()  # дерево шатается, роняет листья и искрит
var _since_damage: float = 0.0
var _regen_pool: float = 0.0  # накопленные доли HP

func _init() -> void:
	Tuning.apply(self, "house")

func _ready() -> void:
	add_to_group("monster_houses")
	_half_of_life = home_hearth/2
	light.add_to_group("entity_lights")
	skeleton_timer.wait_time = skeleton_spawn_interval
	skeleton_timer.autostart = true
	current_health       = home_hearth
	damage_text.visible  = false
	effects.visible      = false
	_update_zone_visuals()
	if terem:
		TeremLook.dress(self)
	elif royal:
		_dress_as_lair()
	_fit_heart()
	_tree.tree = $Sprite2D
	_tree.heart = $AtackDirection/DamageBox/HurtBox.global_position
	add_child(_tree)
	$AnimatedSprite2D.add_child(_inside)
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

# Пока сердце не найдено, попасть по нему можно только вплотную к стволу
# (deferred: удар приходит посреди расчёта физики)
func _fit_heart() -> void:
	if is_inside_tree():
		var shape: RectangleShape2D = $AtackDirection/DamageBox/HurtBox/CollisionHurtBox.shape
		shape.set_deferred("size", Vector2(HEART_OPEN if heart_found else HEART_HIDDEN, shape.size.y))

func _dress_as_lair() -> void:
	var house := $AnimatedSprite2D
	_house_scale *= ROYAL_SIZE
	_door.x *= ROYAL_SIZE
	_chimney_at += Vector2(BOMB_START.x, BOMB_START.y - HOUSE_BOTTOM) * (ROYAL_SIZE - 1.0)
	house.scale = _house_scale
	house.position.y -= HOUSE_BOTTOM * (ROYAL_SIZE - 1.0)
	house.add_child(LairDecor.new())

## В админской панели поменяли здоровье дома: раненый остаётся раненым на ту же долю
func resize(full: int) -> void:
	if is_destroyed or full == home_hearth:
		return
	current_health = maxi(roundi(float(current_health) * full / home_hearth), 1)
	home_hearth = full
	_half_of_life = full / 2
	damage_text.text = str(current_health)

# Герой перестал бить дерево — дом медленно лечится
func _process(delta: float) -> void:
	_tree.heart = $AtackDirection/DamageBox/HurtBox.global_position
	_tree.live(delta, heart_found and not is_destroyed, 1.0 - float(current_health) / home_hearth)
	if is_destroyed or current_health >= home_hearth:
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
	heart_found = true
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
	var heart: Vector2 = $AtackDirection/DamageBox/HurtBox.global_position
	Juice.number(heart + Vector2(0, -50), amount)
	Juice.spray(heart, Spray.WOOD, 10, Vector2(-Juice.away_from_hero(heart), -0.7))
	_tree.hit(1.0 - clampf(float(current_health) / home_hearth, 0.0, 1.0))

	if current_health <= 0:
		Sounds.play("Дом_рушится", global_position, 0.0)
		Juice.slow(0.3, 0.5)
		Juice.explosion(heart, 1.0, Color(0.4, 1.0, 0.5))
		Juice.spray(heart, Spray.WOOD, 60, Vector2.UP)
		_on_destroyed()
	else:
		Sounds.play("Дом_ранен", Signals.player.global_position)  # бьют дерево, а не дом

# Чем ближе дом к гибели, тем чаще и гуще он плюётся: залп из одной, двух, а под конец трёх бомб
func _volley_size() -> int:
	var left := float(current_health) / home_hearth
	return 3 if left < 0.3 else (2 if left < 0.65 else 1)

func _bomb_pause() -> float:
	var left := clampf(float(current_health) / home_hearth, 0.0, 1.0)
	return (royal_bomb_period if royal else bomb_period) * lerpf(bomb_hurry, 1.0, left) * randf_range(0.85, 1.15)

func _launch_volley() -> void:
	_bombs_left = _volley_size()
	_launch_bomb(true)
	while _bombs_left > 0:
		await get_tree().create_timer(BOMB_GAP, false).timeout
		if not is_inside_tree() or is_destroyed or not player_in_zone:
			_bombs_left = 0
			return
		_launch_bomb(false)

func _chimney() -> Vector2:
	return global_position + _chimney_at

# Первая бомба залпа летит к герою, остальные — вразброс вокруг него
func _launch_bomb(aimed: bool) -> void:
	_bombs_left -= 1
	var bomb = preload("res://Building/monstr_bullet.tscn").instantiate()
	get_parent().add_child(bomb)
	var from := _chimney()
	bomb.global_position = from
	if royal:
		bomb.spiders = royal_spiders
		bomb.spider_fury = spider_fury
	var x: float = Signals.player.global_position.x
	x += randf_range(-70.0, 70.0) if aimed else randf_range(0.45, 1.0) * bomb_spread * [-1.0, 1.0].pick_random()
	bomb.spawn(current_health < _half_of_life, x)
	Sounds.play("Бомба_выстрел", from)
	_puff(from)

# Дом отдаёт назад, из трубы летят искры и дым
func _puff(from: Vector2) -> void:
	Juice.spray(from, Spray.EMBERS, 10, Vector2.UP, Color(0.4, 1.0, 0.5))
	Juice.spray(from, Spray.DUST, 8, Vector2.UP)
	Juice.shake_at(from, 0.18)
	var house := $AnimatedSprite2D
	if _recoil:
		_recoil.kill()
	_recoil = create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_recoil.tween_property(house, "scale", _house_scale, 0.6).from(_house_scale * Vector2(1.05, 0.94))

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
			timer_bomb.start(_bomb_pause())
	else:
		timer_bomb.stop()
		animation_player.stop()
		damage_particles.emitting = false

# Дом уже побеждён (так и запишется в сохранение), но падает красиво: награда вылетает с последним взрывом
func _on_destroyed() -> void:
	_stop_working()
	var fall := HouseFall.new()
	fall.house = self
	fall.body = $AnimatedSprite2D
	fall.tree = $Sprite2D
	fall.heart = $AtackDirection/DamageBox/HurtBox.global_position
	fall.chimney = _chimney()
	fall.piece = 72.0 if terem else 46.0  # терем большой: режем крупнее, чтобы не тормозило
	reward_pending = true
	fall.burst.connect(func():
		var loot := reward()
		Gold.spawn(get_parent(), global_position, loot.gold * Gold.plenty, 250.0, 600.0)
		Diamond.spawn(get_parent(), global_position, loot.diamond, 200.0, 600.0)
		Diamond.spawn(get_parent(), global_position, loot.red, 200.0, 600.0, true)
		reward_pending = false  # теперь награда лежит на земле, сохранение посчитает её там
		_leave_ruins())
	_tree.die()
	add_child.call_deferred(fall)  # удар приходит посреди расчёта физики, новые тела в этот момент добавлять нельзя
	destroyed.emit(self)

## Что вылетит из дома, когда он рухнет
func reward() -> Dictionary:
	return {"gold": Balance.HOUSE_GOLD, "diamond": Balance.HOUSE_DIAMONDS, "red": Balance.LAIR_RED if royal else Balance.HOUSE_RED}

## Сразу превращает дом в руины: при загрузке сохранения, без наград, взрывов и босса
func collapse() -> void:
	_stop_working()
	_leave_ruins()

func _stop_working() -> void:
	is_destroyed = true  # _process ещё нужен дереву: листва долетает, пока дом рушится
	skeleton_timer.stop()
	player_in_zone = false
	if _recoil:
		_recoil.kill()
	_update_zone_visuals()

func _leave_ruins() -> void:
	var crash = HOME_CRASH_SCENE.instantiate()
	crash.add_to_group("house_ruins")
	crash.position = position  # точное совпадение позиции
	if terem:
		TeremLook.dress_ruins(crash)
	get_parent().add_child.call_deferred(crash)
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 1.5)
	tween.chain().tween_callback(queue_free)

func _on_timer_bomb_timeout() -> void:
	if player_in_zone:
		_launch_volley()
		timer_bomb.start(_bomb_pause())

func _on_skeleton_timer_timeout() -> void:
	if Global.sceleton_count > skeleton_spawn_limit:
		return
	else :
		spawn()

# Сначала в окне проходит тень, потом из двери выходит сам скелет
func spawn() -> void:
	if not is_destroyed and not dormant and not _inside.busy:
		_inside.stroll(_let_out)

func _let_out() -> void:
	if is_destroyed or dormant:
		return
	var sk = skeleton_scene.instantiate()
	# Позиция — до add_child: в _ready скелет выбирает по ней направление
	sk.position = position + _door
	sk.from_door = true
	get_parent().add_child(sk)

	if sk.has_node("Light"):
		var game_root = get_tree().current_scene  # лес или болото
		if game_root and "_lights_alpha" in game_root:
			sk.get_node("Light").modulate.a = game_root._lights_alpha

	Global.sceleton_count += 1
