extends CharacterBody2D

signal pressed                                      # нажали удар
signal touched(strike: int)                         # палка дошла до врага (или до пустого места): удар серии 1, 2 или 3
signal judged(strike: int, gap: float, verdict: int)   # нажали ради удара 2 или 3 через столько секунд: -1 рано, 0 в такт, 1 поздно
signal forgot(strike: int)                          # так и не нажали
signal struck(from_x: float)                        # ранят: откуда пришёл удар (NAN — укус). Для дневника


enum {
	MOVE,
	ATTACK,
	ATTACK1,
	ATTACK2,
	ATTACK3,
	BLOCK,
	SLIDE,
	DAMAGE,
	DEATH,
	LASER,
	LIGHTNING,
	ROUND
}
const JUMP_VELOCITY: float = -400.0
# С какой секунды удар можно сменить следующим: меч уже прошёл сквозь врага
const COMBO_FROM := {"Atack": 0.4, "Atack1": 0.21}
# Секунда анимации, когда палка достаёт, и который это удар серии
const TOUCH := {"Atack": 0.3, "Atack1": 0.104, "Atack2": 0.204}
const STRIKE := {"Atack": 1, "Atack1": 2, "Atack2": 3}
const FORGET: float = 0.5             # опоздал больше чем на столько — это уже новый удар, а не продолжение
const ANY_PAUSE := Vector2(0.0, 1.0)  # на уроке годится любая пауза
# Какая анимация завершает какое действие
const ACTION_ANIMATION := {
	ATTACK: "Atack", ATTACK1: "Atack1", ATTACK2: "Atack2",
	ATTACK3: "Atack3", LASER: "Atack3", LIGHTNING: "Atack3", SLIDE: "Slide",
	ROUND: "Round",
}
const POISON_SPEED: float = 0.4       # какая доля скорости остаётся у отравленного газом
const POISON_ATTACK: float = 0.6      # и какая доля быстроты ударов, бросков и лазера
const GROAN_MIN: float = 3.5          # как часто герой охает, пока он в дыму (сек), от и до
const GROAN_MAX: float = 5.5
const GROANS: int = 6                 # сколько разных вздохов: Герой_вздох_1…6
const STRIKE_SPEED: float = 1.3       # во сколько раз удары палкой быстрее, чем нарисованы
const SWING_SPEED: float = 2.0        # а замах первого удара ещё быстрее: 0.15 с, герой почти не останавливается
const SWING_END: float = 0.27         # здесь замах кончается, палка пошла вниз
# С какой секунды можно бежать дальше: палка уже прошла сквозь врага и больше не бьёт
const LEAVE_FROM := {"Atack": 0.41, "Atack1": 0.21, "Atack2": 0.33, "Round": 0.22}
# Круговой удар: третье нажатие серии не отпустили
const ROUND_HOLD: float = 0.2         # столько его надо держать
const ROUND_WAIT: float = 0.12        # здесь замах третьего удара ждёт, отпустят или нет
const ROUND_TIME: float = 0.34        # длина анимации
const ROUND_REACH := Vector2(135.0, 36.0)   # кого достаёт: вбок и вверх-вниз
const ROUND_PUSH := Vector2(260.0, -170.0)  # как отшвыривает скелетов
const SERIES_HOLDS: float = 0.35      # столько после нажатия серия ещё не сбивается ударом в спину
const PRESS_MEMORY: float = 0.2        # столько помнится нажатие, сделанное чуть раньше времени
const BALL_GAP: float = 0.045          # через сколько секунд из корзины вылетает следующий шар веера
const SLIDE_BLAST: float = 0.5         # какую долю урона бомбы получает в подкате
const SLIDE_DUST: float = 0.05         # как часто из-под подката летит пыль
const AIR_DRAG: float = 120.0          # как быстро гаснет полёт после взрыва бомбы (пикс/с за секунду)
const SKID_STOP: float = 0.55          # приземлившись, едет по траве и останавливается за столько секунд
const SKID_TIME: float = 0.8           # и встаёт, когда кончится анимация подката
const LIGHTNING_RAISE: float = 0.58    # молния: в этот миг «Atack3» палка поднята (поза «Laser» в hero_rig.gd)
const LIGHTNING_GAP: float = 0.2       # между молниями серии
const LIGHTNING_HOLD: float = 0.85     # столько держит палку от первой молнии: серия и остывание
const LIGHTNING_DOWN: float = 1.15     # отсюда «Atack3» доигрывается: палка возвращается в руку
const LIGHTNING_PITCH := [0.97, 0.99, 1.01, 1.03]  # один звук, у каждой молнии чуть свой тон

@export var speed: float = 100.0             ## Скорость шага, бегом вдвое быстрее
@export var max_health: int  = 100           ## Здоровье
@export var stick_damage: int = 5            ## Урон первого удара палкой, второй вдвое сильнее, третий втрое
@export var round_damage: int = 20           ## Урон кругового удара: третье нажатие серии держат
@export var max_lives: int = 5               ## Максимальное количество жизней
@export var recovery_health: float = 0.2     ## Скорость восстановления здоровья 0.0 - 1.0
@export var rebound: int = 200               ## Скорость отскока при получении урона
@export var shop_recovery: float = 3.0       ## Во сколько раз быстрее лечится герой возле лавки
@export var away_recovery: float = 0.5       ## Лечение вдали от лавки в первый день: доля от лечения возле неё
@export var away_recovery_night: float = 0.05 ## Сколько к этой доле прибавляет каждая ночь (до 1.0)
@export var hit_stun: float = 0.2            ## Сколько секунд герой не управляется после удара
@export var laser_cost: int = 10             ## Цена магического лазера (звёзды ⭐)
@export var laser_boss_damage: int = 250     ## Урон лазера боссу (скелеты гибнут сразу)
@export var laser_radius: float = 600.0      ## Радиус действия лазера вокруг лавки
@export var slide_power: float = 0.3         ## Какую долю здоровья скелета отнимает подкат (1.0 — всё)
@export var magnet_time: float = 20.0        ## Сколько секунд работает магнит (автосбор монет)
@export var lightning_cooldown: float = 10.0 ## Молния (W): через сколько секунд снова готова
@export var lightning_damage: float = 0.22   ## Какую долю полного здоровья молния отнимает у скелета и гриба
@export var lightning_boss_damage: int = 150 ## Урон молнии Королю
@export var lightning_reach: float = 300.0   ## Куда бьёт дальняя молния; ближняя — вдвое ближе
@export var lightning_knock: float = 600.0   ## Как далеко молния отшвыривает скелетов


@onready var anim = $AnimatedSprite2D
@onready var animation = $AnimationPlayer
@onready var flip_atack_collision = $AtackDirection
@onready var disable_hit_box = $AtackDirection/DamageBox/HitBox/CollisionHitBox
@onready var light: Node2D = $Light
@onready var hud: GameHUD = $"../../UI/HUD"
@onready var rig: HeroRig = $AnimatedSprite2D/Rig

var health: int		# Здоровье Героя
var alive: bool = true	# Жизнь врага
var lives: int = 3	# Количество жизней
var gold: int = 0	# Количество золота
var state: int = MOVE	# Машина состояний - движения и действия Героя
var run_speed: int = 1	# Увеличение скорости при беге Героя
var combo: bool = false	# Серия ударов при атаке
var atack_cooldown: bool = true
var freeze_atack: float = 0.15
var damage_current: int = 0
var add_health: float = 0.1
var dir
var lightning_gift: bool = false   # молния своя, без Лунного Шара: с ней он приходит на второй уровень
var laser_unlocked: bool = false   # дар Лунного Шара получен (пал первый дом)
var laser_charged: bool = false    # один заряд, восстанавливается с наступлением ночи
var _laser: MagicLaser            # лазер, который герой сейчас выпускает
var laser_spare: int = 0           # запасные заряды, покупаются за красные алмазы
var lightning_left: float = 0.0    # молния: столько секунд ещё заряжается. Открывается вместе с лазером
var _storm: float = -1.0           # сколько идёт серия молний; -1 — палка ещё поднимается
var _bolts: Array = []             # молнии серии, которые ещё не ударили: [когда, куда, толщина, тон]
var _struck: Array = []            # кого эта серия уже ранила: каждого один раз
var _tip: Vector2                  # конец поднятой палки: отсюда бьют молнии
var stick_power: float = 1.0       # утренние грибы (Building/morning_treat.gd): сила палки,
var lightning_rest: float = 1.0    # отдых между молниями
var pace: float = 1.0              # и ноги
var hat: bool = true               # ворона может унести: put_hat()
var sword_bonus: int = 0           # прибавка к урону меча, покупается в лавке
var extra_balls: int = 0           # шаров в броске сверх первого: большая корзина из лавки
var ball_reach: float = 1.0        # во сколько раз дальше они летят
var life_fill: float = 0.0         # насколько наполнено сердечко новой жизни, 0..1
var magnet_left: float = 0.0       # сколько секунд ещё работает магнит
var near_shop: bool = false        # герой в зоне лавки (сообщает game.gd)
var slide_number: int = 0          # который по счёту подкат: один подкат бьёт скелета один раз
var _stun_left: float = 0.0        # остаток оглушения после удара
var _knock: float = 0.0            # с какой скоростью отбросил последний удар
var _flying: bool = false          # подброшен взрывом: не управляется, пока не приземлится
var _skid_left: float = 0.0        # приземлился и скользит по траве: столько ещё до того, как встанет
var _skid_drag: float = 0.0        # как быстро гаснет скольжение
var _atack_buffered: bool = false  # атаку нажали во время оглушения
var _press_left: float = 0.0       # сколько ещё помнить нажатую атаку
var waits: int = 0                 # какой удар серии ждём: 2, 3; 0 — серии нет
var combo_free: bool = false       # урок: паузы не проверяем, а запоминаем
var clock := func() -> float: return Time.get_ticks_usec() / 1e6   # настоящие часы: стоп-кадр паузу не растягивает. У бота свои
var _combo_from: float = 0.0       # когда было прошлое нажатие этой серии
var _last_press: float = -1.0      # и самое последнее вообще
var _presses: Array[float] = []
var _strikes: Array[int] = []      # засчитанные удары ждут, пока палка закончит прошлый
var _was: int = MOVE
var _held_third: bool = false       # третье нажатие ещё не отпустили
var _round_from: float = 0.0       # круговой: сколько круга палка уже прошла
var _round_struck: Array = []
var _said: String = ""             # про какую анимацию уже сообщили, что палка достала
var _dust_left: float = 0.0
var poison_left: float = 0.0       # сколько секунд ещё действует ядовитый газ
var held_left: float = 0.0         # столько ещё держит за ноги кикимора: идти нельзя, бить и скользить можно
var dazed_left: float = 0.0        # столько ещё стоит в ступоре: кикимора таскает монеты из кармана
var puppet: bool = false           # сюжетная сценка: герой идёт сам, клавиши не слушает
var puppet_walk: float = 0.0       # куда идёт в сценке: -1 влево, 1 вправо, 0 стоит
var _bubble_left: float = 0.0
var _groan_left: float = 0.0      # сколько до следующего вздоха в дыму
var _groan_last: int = 0          # каким был прошлый: два раза подряд один не звучит

func _init() -> void:
	Tuning.apply(self, "hero")

func _ready() -> void:
	_setup_laser_key()
	Global.ensure_key("lightning", KEY_W)
	Signals.player = self
	self.add_to_group("player")
	light.add_to_group("entity_lights")
	health = max_health
	disable_hit_box.disabled = true
	animation.animation_finished.connect(_on_animation_finished)
	var sword_sounds := SwordSounds.new()
	sword_sounds.animation = animation
	add_child(sword_sounds)
	StepSounds.add(self, $AnimatedSprite2D/Rig, _step_sound)

# У лавки вытоптано, дальше трава. Нет одного файла — звучит другой
func _step_sound() -> String:
	var ground := "Шаг_земля" if near_shop else "Шаг_трава"
	if Sounds.has(ground):
		return ground
	return "Шаг_трава" if near_shop else "Шаг_земля"

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	_judge_presses()
	magnet_left = maxf(magnet_left - delta, 0.0)
	lightning_left = maxf(lightning_left - delta, 0.0)
	_update_poison(delta)
	if alive:
		add_health += recovery_health/10 * shop_recovery * (1.0 if near_shop else _away_share()) # /10 для уменьшения скорости восстановления 
		if add_health >= 5:
			add_lives_health() # перерасчитываем жизни

	match state:
		MOVE:
			move_state(delta)
		ATTACK:
			atack_state()
		ATTACK1:
			atack_1_state()
		ATTACK2:
			atack_2_state()
		ATTACK3:
			atack_3_state()
		BLOCK:
			block_state()
		SLIDE:
			slide_state(delta)
		DAMAGE:
			damage_state(delta)
		DEATH:
			death_state()
		LASER:
			laser_state()
		LIGHTNING:
			lightning_state(delta)
		ROUND:
			round_state()
	
	var slow := poison_left > 0.0 and state in [ATTACK, ATTACK1, ATTACK2, ATTACK3, LASER, LIGHTNING, ROUND]
	animation.speed_scale = (POISON_ATTACK if slow else 1.0) * (_strike_speed() if state in [ATTACK, ATTACK1, ATTACK2] else 1.0)
	if state == LIGHTNING and _storm >= 0.0 and _storm < LIGHTNING_HOLD:
		animation.speed_scale = 0.0  # палка поднята, пока бьют молнии
	if state == ATTACK2 and _held_third and animation.current_animation == "Atack2" and animation.current_animation_position >= ROUND_WAIT:
		animation.speed_scale = 0.0  # вот-вот станет ясно, круговой это или обычный
	if velocity.y > 0 and state != DEATH:   # погибший в воздухе падает замертво, а не «летит»
		animation.play("Fall")
		
	move_and_slide()
	_follow_series()

func _strike_speed() -> float:
	return SWING_SPEED if state == ATTACK and animation.current_animation_position < SWING_END else STRIKE_SPEED

# Чем дольше герой живёт в лесу, тем лучше лечится сам: через десять ночей — как возле лавки
func _away_share() -> float:
	return minf(away_recovery + away_recovery_night * (Global.day - 1), 1.0)

# Порция лечения. Пока герой ранен, она идёт в здоровье, а при 100% — наполняет
# сердечко в HUD, как стакан. Полное сердечко = +1 жизнь, здоровье не тратится
func add_lives_health():
	add_health = 0.0
	if health != max_health:
		health = mini(health + 5, max_health)
		Signals.player_health_changed.emit(health)
	elif lives < max_lives:
		life_fill += 5.0 / max_health
		if life_fill >= 0.999:
			life_fill = 0.0
			lives += 1
			Signals.player_died.emit(lives)  # обновляет счётчик и сердечко в HUD
			Sounds.ui("Новая_жизнь")
			hud.hint("+1 жизнь ❤")
		else:
			Signals.life_fill_changed.emit(life_fill)

func needs_life() -> bool:
	return lives < max_lives or health < max_health

# Красное сердечко: +1 жизнь, а если жизней максимум — полное здоровье
func add_life() -> void:
	if not alive:
		return
	rig.face.cheer()
	if lives < max_lives:
		lives += 1
		Signals.player_died.emit(lives)  # обновляет счётчик жизней в HUD
		hud.hint("+1 жизнь ❤")
	else:
		health = maxi(health, max_health)
		hud.hint("Здоровье восстановлено ❤")
	Signals.player_health_changed.emit(health)

# Магнит: монетки сами летят к герою. Второй магнит заводит время заново
func take_magnet() -> void:
	magnet_left = magnet_time
	hud.hint(Lang.t("Магнит: монетки летят к тебе %d сек 🧲") % roundi(magnet_time))

## Газ Короля или гриба: герой еле идёт и бьёт медленнее. Подкат и корзина — как обычно
func poison(time: float) -> void:
	if not alive:
		return
	poison_left = maxf(poison_left, time)
	hud.hint("Ядовитый газ! Руки и ноги не слушаются ☠")
	Juice.screen_flash(Juice.POISON, 0.15)

# Надышался дымом: то «уфф», то «оох» (голос автора игры), и изо рта идёт зелёный пар
func _groan() -> void:
	_groan_left = randf_range(GROAN_MIN, GROAN_MAX)
	_groan_last = wrapi(_groan_last + randi_range(1, GROANS - 1), 0, GROANS)
	Sounds.play("Герой_вздох_%d" % (_groan_last + 1), global_position, 0.03)
	var side := -1.0 if anim.flip_h else 1.0
	Juice.spray(global_position + Vector2(side * 16.0, -48.0), Spray.DUST, 5, Vector2(side, -0.4), Juice.POISON)

func _update_poison(delta: float) -> void:
	_groan_left = maxf(_groan_left - delta, 0.0)
	if poison_left <= 0.0:
		return
	poison_left = maxf(poison_left - delta, 0.0)
	rig.modulate = Color(0.55, 1.0, 0.45) if poison_left > 0.0 else Color.WHITE
	if alive and _groan_left <= 0.0:
		_groan()
	_bubble_left -= delta
	if _bubble_left <= 0.0:
		_bubble_left = 0.12
		Juice.spray(global_position + Vector2(randf_range(-12.0, 12.0), 15.0), Spray.GOO, 1, Vector2.UP)

func move_state(delta: float):
	var direction := puppet_walk if puppet else Input.get_axis("left", "right")
	if direction:
		dir = direction
		velocity.x = direction * speed * pace * run_speed * (POISON_SPEED if poison_left > 0.0 else 1.0)
		if velocity.y == 0:
			if run_speed == 2:
				animation.play("Run")
			else:
				animation.play("Walk")	

		anim.flip_h = direction < 0
		flip_atack_collision.rotation_degrees = 0 if direction > 0 else 180	
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		if velocity.y == 0:
			animation.play("Idle")
	if puppet:
		run_speed = 1
		return
	if dazed_left > 0.0:
		dazed_left -= delta
		velocity.x = 0.0
		animation.play("Idle")
		return
	if held_left > 0.0:
		held_left -= delta
		velocity.x = 0.0
		if Input.is_action_just_pressed("block") and direction:  # вырвался подкатом
			held_left = 0.0
			velocity.x = direction * speed * run_speed
	if Input.is_action_pressed("run"):
		run_speed = 2
	else:
		run_speed = 1
	if Input.is_action_just_pressed("block"):
		if velocity.x == 0:
			state = BLOCK
		else:
			state = SLIDE
			slide_number += 1
	_press_left -= delta
	if Input.is_action_just_pressed("atack") or _atack_buffered:
		_press_left = PRESS_MEMORY
	if _press_left > 0.0 and atack_cooldown:
		_press_left = 0.0
		state = ATTACK
	_atack_buffered = false
	if Input.is_action_just_pressed("super_atack") and atack_cooldown:
		if balls_to_throw() > 0:
			state = ATTACK3
		else:
			hud.hint(Lang.t("Для шара нужен алмаз: %d 💎") % Balance.THROW_DIAMONDS)
	if Input.is_action_just_pressed("laser") and atack_cooldown and _can_cast_laser():
		state = LASER
		_laser = MagicLaser.charge(self, func(): return state == LASER)
		Sounds.play("Лазер_заряд", global_position, 0.0)
	if Input.is_action_just_pressed("lightning") and atack_cooldown and _can_cast_lightning():
		state = LIGHTNING
		lightning_left = lightning_cooldown * lightning_rest
		_storm = -1.0

func block_state():
	velocity.x = 0
	animation.play("Block")
	# Не just_released: кнопку могли отпустить во время паузы, и защита залипала
	if not Input.is_action_pressed("block"):
		state = MOVE

func slide_state(delta: float):
	_dust_left -= delta
	if _dust_left <= 0.0:
		_dust_left = SLIDE_DUST
		Juice.spray(global_position + Vector2(0, 26), Spray.DUST, 2, Vector2(-signf(velocity.x), -0.5))
	animation.play("Slide")

# Действие закончилось вместе со своей анимацией — возврат в MOVE.
# Если его прервали (например, ударом врага), состояние уже другое и не меняется
func _on_animation_finished(finished: StringName) -> void:
	if ACTION_ANIMATION.get(state, "") != String(finished):
		return
	var sword := state in [ATTACK, ATTACK1, ATTACK2, ROUND]
	state = MOVE
	if sword:
		atack_freeze()

# ─── Серия ударов ────────────────────────────────────────────────────────────

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("atack") and not puppet:
		note_press()

## Удар нажат: время берём сразу, а не в начале следующего кадра
func note_press() -> void:
	_last_press = clock.call()
	_presses.append(_last_press)
	pressed.emit()

## Сколько прошло от прошлого нажатия серии
func since_press() -> float:
	return clock.call() - _combo_from

func _window(strike: int) -> Vector2:
	return ANY_PAUSE if combo_free else Hand.window(strike)

# Второй и третий удар выходят, только если нажать вовремя (Player/hand.gd): рано или поздно — серия сорвалась
func _judge_presses() -> void:
	for at in _presses:
		if waits:
			_judge(at)
	_presses.clear()
	if waits and since_press() > _window(waits).y + FORGET:
		var strike := waits
		waits = 0
		forgot.emit(strike)
	if state == DEATH:      # удар наготове не отменяет гибель
		_strikes.clear()
	if _strikes.is_empty():
		return
	# Нажал быстрее, чем летит палка, — удар не пропадает, а выходит сразу следом
	var now: String = animation.current_animation
	if state == MOVE or (COMBO_FROM.has(now) and animation.current_animation_position >= COMBO_FROM[now]):
		state = _strikes.pop_front()
		_press_left = 0.0

func _judge(at: float) -> void:
	var strike := waits
	var gap := at - _combo_from
	var window := _window(strike)
	var verdict := -1 if gap < window.x else (0 if gap <= window.y else 1)
	waits = 0
	if verdict == 0:
		_strikes.append(ATTACK1 if strike == 2 else ATTACK2)
		waits = 3 if strike == 2 else 0
		_combo_from = at
		if not combo_free:
			Hand.caught(strike, gap)
	judged.emit(strike, gap, verdict)

func _follow_series() -> void:
	if state == ATTACK and _was != ATTACK:
		waits = 2
		_combo_from = _last_press if clock.call() - _last_press < PRESS_MEMORY else clock.call()
		_strikes.clear()
	elif state not in [ATTACK, ATTACK1, ATTACK2, ROUND, MOVE]:   # ранили, подкат, шар
		waits = 0
		_strikes.clear()
	_was = state
	var now: String = animation.current_animation
	if not TOUCH.has(now) or animation.current_animation_position < TOUCH[now]:
		_said = ""
	elif _said != now:
		_said = now
		touched.emit(STRIKE[now])

# Удар прошёл, а игрок держит шаг — не стоим, пока палка вернётся в руку. Серия от этого не рвётся
func _leave_strike() -> void:
	velocity.x = 0
	var now: String = animation.current_animation
	if ACTION_ANIMATION[state] == now and animation.current_animation_position >= LEAVE_FROM[now] \
			and _strikes.is_empty() and Input.get_axis("left", "right"):
		state = MOVE
		atack_freeze()

func atack_state():
	damage_current = stick_damage
	animation.play("Atack")
	_leave_strike()

func atack_1_state():
	damage_current = stick_damage * 2
	animation.play("Atack1")
	_leave_strike()

func atack_2_state():
	damage_current = stick_damage * 3
	animation.play("Atack2")
	_leave_strike()
	if _was != ATTACK2:
		_held_third = not combo_free   # на уроке о круговом молчим
	# палка уже достала (кадр задержался) — это обычный третий, двух ударов сразу не бывает
	_held_third = _held_third and Input.is_action_pressed("atack") and animation.current_animation_position < TOUCH["Atack2"]
	if _held_third and since_press() >= ROUND_HOLD and animation.current_animation_position >= 0.1:
		_start_round()

# ─── Круговой удар ───────────────────────────────────────────────────────────

func _start_round() -> void:
	_held_third = false
	state = ROUND
	disable_hit_box.set_deferred("disabled", true)
	if not animation.has_animation("Round"):   # кадров у неё нет: позу ставит hero_rig.gd
		var pause := Animation.new()
		pause.length = ROUND_TIME
		animation.get_animation_library("").add_animation("Round", pause)
	animation.play("Round")
	_round_from = 0.0
	_round_struck.clear()
	RoundStrike.add(self, -1.0 if anim.flip_h else 1.0)
	Juice.shake(0.3)
	for way in [-1.0, 1.0]:
		Juice.spray(Vector2(global_position.x + way * 90.0, Gib.GROUND - 4.0), Spray.DUST, 8, Vector2(way, -0.5))

# Палка летит от лица за спину: сначала достаётся тем, кто спереди, потом — кто сзади
func round_state() -> void:
	velocity.x = 0
	var share: float = animation.current_animation_position / RoundStrike.TIME
	if _round_from < 0.1 and share >= 0.1:
		_round_hit(-1.0 if anim.flip_h else 1.0)
	if _round_from < 0.5 and share >= 0.5:
		_round_hit(1.0 if anim.flip_h else -1.0)
	_round_from = share
	_leave_strike()

func _round_hit(side: float) -> void:
	var zone := PhysicsShapeQueryParameters2D.new()
	zone.shape = RectangleShape2D.new()
	zone.shape.size = Vector2(ROUND_REACH.x, ROUND_REACH.y * 2.0)
	zone.transform = Transform2D(0.0, global_position + Vector2(side * ROUND_REACH.x / 2.0, -10.0))
	zone.collision_mask = $AtackDirection/DamageBox/HitBox.collision_mask
	zone.collide_with_areas = true
	zone.collide_with_bodies = false
	for found in get_world_2d().direct_space_state.intersect_shape(zone, 48):
		# area = Enemy HurtBox -> DamageBox -> AtackDirection -> враг, как у обычного удара
		var enemy: Node = found["collider"].get_parent().get_parent().get_parent()
		if enemy == self or enemy in _round_struck or not enemy.has_method("take_damage"):
			continue
		_round_struck.append(enemy)
		Juice.sword_hit(Vector2(found["collider"].global_position.x - side * 14.0, global_position.y - 10.0), side, 1)
		enemy.take_damage(roundi((round_damage + sword_bonus) * stick_power))
		if enemy.is_in_group("skeletons") and enemy.alive:
			enemy.knock(Vector2(side * ROUND_PUSH.x, ROUND_PUSH.y))

func atack_3_state():
	velocity.x = 0
	damage_current = stick_damage * 3
	rig.throwing = true
	animation.play("Atack3")  # выстрел — в bullet_damage(), его вызывает анимация

# ─── Магический лазер ────────────────────────────────────────────────────────

# Клавиша по умолчанию — E. Если действие "laser" есть в Input Map, берётся оно.
func _setup_laser_key() -> void:
	Global.ensure_key("laser", KEY_E)

# Первый разрушенный дом пробуждает дар — сразу с зарядом
func unlock_laser() -> void:
	laser_unlocked = true
	laser_charged = true

func recharge_laser() -> void:
	if laser_unlocked and not laser_charged:
		laser_charged = true
		notify_laser()
		hud.hint("Лунный Шар зарядил лазер ⚡")

func notify_laser() -> void:
	Signals.laser_changed.emit(laser_unlocked, laser_charged, laser_spare)

func _has_laser_charge() -> bool:
	return laser_charged or laser_spare > 0

func _can_cast_laser() -> bool:
	if not laser_unlocked:
		hud.hint("Дар Лунного Шара ещё спит... Разрушь дом монстров")
	elif not _has_laser_charge():
		hud.hint("Лазер зарядится с наступлением ночи")
	elif hud.skill_count < laser_cost:
		hud.hint(Lang.t("Для лазера нужно %d ⭐") % laser_cost)
	elif abs(global_position.x - Signals.shop.global_position.x) > laser_radius:
		hud.hint("Лазер работает только у лавки")
	elif _laser_targets().is_empty():
		hud.hint("У лавки нет врагов")
	else:
		return true
	return false

func _laser_targets() -> Array:
	var shop_x: float = Signals.shop.global_position.x
	var enemies := get_tree().get_nodes_in_group("skeletons") + get_tree().get_nodes_in_group("bosses")
	return enemies.filter(func(sk):
		return sk.alive and abs(sk.global_position.x - shop_x) <= laser_radius)

func laser_state():
	velocity.x = 0
	rig.throwing = false  # лазер зовут палкой, поднятой к луне
	animation.play("Atack3")  # лазер — в bullet_damage(), его вызывает анимация

func _fire_laser() -> void:
	var targets := _laser_targets()
	if not is_instance_valid(_laser):
		return
	if not _has_laser_charge() or targets.is_empty() or not hud.try_spend_skill(laser_cost):
		_laser.fizzle()
		return
	# Сначала ночной заряд: он восстановится сам, запасной — нет
	if laser_charged:
		laser_charged = false
	else:
		laser_spare -= 1
	notify_laser()
	var shop_x: float = Signals.shop.global_position.x
	_laser.release(-1.0 if anim.flip_h else 1.0, shop_x - laser_radius, shop_x + laser_radius, targets, _laser_strike)

# Луч долетел до врага
func _laser_strike(enemy: Node2D) -> void:
	Juice.spray(enemy.global_position + Vector2(0, -30), Spray.SOULS, 14, Vector2.UP, Juice.MOON)
	Juice.ground(GroundFx.PILLAR, Vector2(enemy.global_position.x, Gib.GROUND - 3.0), 95.0, Juice.MOON, 0.5)
	if enemy.is_in_group("bosses"):
		enemy.take_magic(laser_boss_damage)
	else:
		enemy.death()

# ─── Молния ──────────────────────────────────────────────────────────────────
# W — палка вверх, и из её конца одна за другой бьют четыре молнии: по две в каждую сторону,
# сначала ближе, потом дальше, стороны вразброс. Ранят и отшвыривают врагов. Можно бить где угодно

## Насколько молния зарядилась: 0..1; -1 — ещё не открыта
func lightning_charge() -> float:
	if not has_lightning():
		return -1.0
	return 1.0 - lightning_left / maxf(lightning_cooldown * lightning_rest, 0.01)

func has_lightning() -> bool:
	return laser_unlocked or lightning_gift

func _can_cast_lightning() -> bool:
	if not has_lightning():
		hud.hint("Дар Лунного Шара ещё спит... Разрушь дом монстров")
		return false
	return lightning_left <= 0.0  # заряжается — видно по полоске

func lightning_state(delta: float) -> void:
	velocity.x = 0
	rig.throwing = false  # палка поднята, как для лазера
	animation.play("Atack3")  # бросать шар не будет: bullet_damage() молнию пропускает
	if _storm < 0.0:
		if animation.current_animation_position >= LIGHTNING_RAISE:
			_storm = 0.0
			_plan_storm()
		return
	_storm += delta
	while not _bolts.is_empty() and _bolts[0][0] <= _storm:
		_bolt(_bolts.pop_front())
	if _storm >= LIGHTNING_HOLD and _storm - delta < LIGHTNING_HOLD:
		animation.seek(LIGHTNING_DOWN, true)  # молнии отгремели — палка опускается, удара в землю, как у лазера, нет

func _plan_storm() -> void:
	_tip = stick_tip()
	_struck.clear()
	_bolts.clear()
	var sides := [-1.0, -1.0, 1.0, 1.0]
	sides.shuffle()
	var pitches := LIGHTNING_PITCH.duplicate()
	pitches.shuffle()
	var first := {}
	for i in sides.size():
		var far: bool = first.has(sides[i])
		first[sides[i]] = true
		var reach := lightning_reach * (randf_range(0.93, 1.0) if far else randf_range(0.4, 0.48))
		_bolts.append([i * LIGHTNING_GAP, Vector2(global_position.x + sides[i] * reach, Gib.GROUND - 3.0), 0.8 if far else 1.0, pitches[i]])
	Flare.add(get_parent(), _tip, Flare.STAR, 50.0, Juice.MOON)

# Молния ударила в землю: ранит и отшвыривает врагов со своей стороны
func _bolt(bolt: Array) -> void:
	var at: Vector2 = bolt[1]
	HeroLightning.strike(get_parent(), _tip, at, bolt[2], bolt[3])
	Juice.shake(0.2)
	Juice.spray(at + Vector2(0, -10), Spray.SPARKS, 8, Vector2.UP, Juice.MOON)
	var side := signf(at.x - global_position.x)
	var near := absf(at.x - global_position.x) + lightning_reach * 0.45  # от героя до чуть дальше места удара
	var tree := get_tree()
	for enemy in tree.get_nodes_in_group("skeletons") + tree.get_nodes_in_group("mushrooms") \
			+ tree.get_nodes_in_group("bosses") + tree.get_nodes_in_group("spiders") + tree.get_nodes_in_group("kikimoras") + tree.get_nodes_in_group("crows"):
		var d: float = enemy.global_position.x - global_position.x
		if enemy in _struck or signf(d) != side or absf(d) > near or not enemy.visible:
			continue
		if "alive" in enemy and not enemy.alive:
			continue
		_struck.append(enemy)
		_zap(enemy, d)

func _zap(enemy: Node2D, d: float) -> void:
	enemy.modulate = Color(0.8, 1.5, 1.8)  # подсвечен молнией
	enemy.create_tween().tween_property(enemy, "modulate", Color.WHITE, 0.5)
	if enemy.is_in_group("bosses"):
		enemy.take_magic(lightning_boss_damage)
	elif enemy.is_in_group("skeletons"):
		enemy.take_damage(maxi(roundi(enemy._full_health * lightning_damage), 1))
		var power := 1.0 - minf(absf(d) / (lightning_reach * 1.5), 1.0) * 0.5  # ближних дальше
		enemy.knock(Vector2(signf(d) * lightning_knock * power, -lightning_knock * 0.7 * power))
	elif enemy.is_in_group("mushrooms"):  # отскакивает сам, как от палки
		var life: Node = enemy.get_node("Mob_health")
		if life.health > 0:  # уже павший гриб второй раз не умирает
			enemy.take_damage(maxi(roundi(life.health_bar.max_value * lightning_damage), 1))
	elif enemy.is_in_group("kikimoras"):
		enemy.take_damage(1)  # убить нельзя, монеты сыплются
	else:
		enemy.take_damage(1)  # паучок или ворона

## Конец палки: здесь растёт шар лазера
func stick_tip() -> Vector2:
	return rig.stick_tip()

func combo_1():
	combo = true
	await animation.animation_finished
	combo = false

func atack_freeze():
	atack_cooldown = false
	await get_tree().create_timer(freeze_atack).timeout
	atack_cooldown = true

func damage_state(delta: float) -> void:
	if not alive: return
	if Input.is_action_just_pressed("atack"):
		_atack_buffered = true  # ударит сразу, как только придёт в себя
	_stun_left -= delta
	if _skid_left > 0.0:
		_skid(delta)
		return
	animation.play("Damage")
	if _flying:
		velocity.x = move_toward(velocity.x, 0.0, AIR_DRAG * delta)
		if _stun_left <= 0.0 and is_on_floor():  # оглушение уже прошло — значит, успел оторваться от земли
			_land()
		return
	velocity.x = move_toward(velocity.x, 0.0, _knock / hit_stun * delta)
	if _stun_left <= 0.0:
		state = MOVE

# Упал после взрыва — едет по траве ногами вперёд, как в подкате, но врагов не ранит: он всё ещё оглушён
func _land() -> void:
	_flying = false
	Juice.spray(global_position + Vector2(0, 26), Spray.DUST, 10, Vector2.UP)
	if absf(velocity.x) < 30.0:
		state = MOVE
		return
	_skid_left = SKID_TIME
	_skid_drag = absf(velocity.x) / SKID_STOP
	anim.flip_h = velocity.x < 0.0
	flip_atack_collision.rotation_degrees = 0 if velocity.x > 0.0 else 180
	animation.play("Slide")
	animation.seek(0.0, true)

func _skid(delta: float) -> void:
	_skid_left -= delta
	velocity.x = move_toward(velocity.x, 0.0, _skid_drag * delta)
	_dust_left -= delta
	if _dust_left <= 0.0 and velocity.x != 0.0:
		_dust_left = SLIDE_DUST
		Juice.spray(global_position + Vector2(0, 26), Spray.DUST, 2, Vector2(-signf(velocity.x), -0.5))
	animation.play("Slide")
	if _skid_left <= 0.0:
		velocity.x = 0.0
		state = MOVE

# from_x — откуда пришёл удар: героя толкает в противоположную сторону. hop — подбросить вверх (взрыв бомбы)
func damage_animation(from_x: float, knock: float, hop := 0.0) -> void:
	var push: float
	if is_nan(from_x) or from_x == global_position.x:
		push = 1.0 if anim.flip_h else -1.0
	else:
		push = signf(global_position.x - from_x)
	_knock = knock
	velocity.x = push * knock
	_stun_left = hit_stun
	_flying = hop > 0.0
	_skid_left = 0.0  # ударили посреди скольжения — снова оглушён
	if _flying:
		velocity.y = -hop
	_atack_buffered = false
	# Удар мог прервать замах — выключаем меч, иначе он останется активным
	disable_hit_box.set_deferred("disabled", true)
	_redden()

func _redden() -> void:
	modulate = Color(1,0,0,1)
	create_tween().tween_property(self, "modulate", Color(1,1,1,1), 0.1)

# Удар в спину посреди серии ранит, но не сбивает: иначе, пока враг сзади, до кругового не дойти
func _back_covered(from_x: float) -> bool:
	if is_nan(from_x) or not (state in [ATTACK, ATTACK1, ATTACK2] or state == MOVE and waits and since_press() < SERIES_HOLDS):
		return false
	return (from_x > global_position.x) == anim.flip_h

func death_state():
	if not alive:
		return
	alive = false
	velocity.x = 0
	Sounds.ui("Герой_гибель")  # доиграет и в главном меню
	Juice.slow(0.25, 0.9)
	var tree = get_tree()
	animation.play("Death")
	# Ждём по часам, а не конца анимации: собьётся она — и игра застынет
	await tree.create_timer(animation.get_animation("Death").length, false).timeout
	# Остановка игры
	tree.change_scene_to_file("res://UI/MainMenu/main.tscn")

## knock — скорость отскока, если она не обычная (rebound). hop — подбросить вверх, blast — это взрыв бомбы
func take_damage(enemy_damage: int, from_x: float = NAN, knock: float = rebound, hop := 0.0, blast := false) -> void:
	if not alive:
		return
	# Если игрок блокирует или скользит, уменьшаем урон
	if state == BLOCK:
		Sounds.play("Корзина", global_position)
		Juice.block(global_position, -1.0 if anim.flip_h else 1.0)
		enemy_damage /= 5
	elif state == SLIDE:
		if not blast:
			return
		enemy_damage = roundi(enemy_damage * SLIDE_BLAST)  # от взрыва не увернуться, но скользит дальше
	if not hat:
		enemy_damage = ceili(enemy_damage * Balance.HATLESS_DAMAGE)
	if enemy_damage <= 0:
		return  # корзина поглотила удар целиком
	if not blast and (state == ROUND or state == ATTACK2 and _held_third):
		return  # палка вертится вокруг: не подойти
	var steady := not blast and _back_covered(from_x)
	dazed_left = 0.0  # от удара приходит в себя

	struck.emit(from_x)
	var blocked := state == BLOCK
	var sliding := state == SLIDE
	var lives_before := lives
	# Устанавливаем состояние урона
	if not sliding and not steady:
		state = DAMAGE
	if blocked:  # за корзиной устоял: толкает, как обычный удар, и не подбрасывает
		knock = minf(knock, rebound)
		hop = 0.0
	if steady:
		_redden()
	elif not sliding:
		damage_animation(from_x, knock, hop)
	# Вычисляем оставшийся урон после вычитания из текущего здоровья
	var loss := 0 if Tuning.immortal else enemy_damage
	var remaining_damage = loss - health
	# Здоровье кончилось (в том числе ровно до нуля)
	if remaining_damage >= 0:
		# Если остались жизни, восстанавливаем здоровье до максимума
		if lives > 0:
			lives -= 1 # Уменьшаем количество жизней
			# Один удар забирает не больше одной жизни: новая начинается хотя бы с 1 HP
			health = maxi(max_health - remaining_damage, 1)
			Signals.player_died.emit(lives)
			alive = true
			state = MOVE
		else:
			# Если жизней не осталось, устанавливаем здоровье в 0
			health = 0
			state = DEATH
	else:
		# Если урона хватает для текущего здоровья
		health -= loss
	if not blocked:
		Juice.hero_hurt(global_position, signf(velocity.x), enemy_damage, lives < lives_before)
		Juice.flash(rig, Color(1.0, 0.85, 0.85))
		Juice.squash(rig, signf(velocity.x))
	if not blocked and state != DEATH:
		Sounds.play("Герой_ранен", global_position)
	# Отправляем сигнал о количестве здоровья
	Signals.player_health_changed.emit(health)

## Ворона сорвала шляпу или её вернули
func put_hat(on: bool) -> void:
	hat = on
	rig.set_hat(on)

## Ступор на столько секунд. false — не вышло: закрылся корзиной или скользит
func daze(time: float) -> bool:
	if not alive or state in [BLOCK, SLIDE, DEATH]:
		return false
	state = MOVE
	disable_hit_box.set_deferred("disabled", true)  # замах мог остаться включённым
	atack_cooldown = true
	dazed_left = time
	Dazed.on(self)
	return true

# Укус паучка: без оглушения и отскока, иначе стая обездвижит героя.
# Корзина и подкат защищают полностью
func take_sting(amount: int) -> void:
	if not alive or state == BLOCK or state == SLIDE:
		return
	if Tuning.immortal:
		return
	if health <= amount:
		take_damage(amount)  # последняя капля — обычный путь: жизни, смерть
		return
	struck.emit(NAN)
	health -= amount
	Juice.number(global_position + Vector2(0, -45), amount, Color(1.0, 0.3, 0.25))
	Juice.shake(0.15)
	modulate = Color(1.0, 0.5, 0.5)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.15)
	Signals.player_health_changed.emit(health)

func bullet_damage() -> void:
	if state == LASER:
		_fire_laser()
		return
	if state == LIGHTNING:
		return
	var balls := balls_to_throw()
	if balls == 0:
		return
	hud.pay({"diamond": Balance.THROW_DIAMONDS})
	Sounds.play("Корзина_бросок", global_position)
	Sounds.play("Магический_шар", global_position)
	var bullet_dir := -1 if anim.flip_h else 1
	var from := Vector2(global_position.x, rig.to_global(HeroRig.AIM).y)  # на высоте корзины
	var from_y := from.y - global_position.y
	_spill_ball(0, bullet_dir, from_y)
	if balls > 1:  # остальные высыпаются следом, а не все разом
		var spill := create_tween()
		for i in range(1, balls):
			spill.tween_interval(BALL_GAP)
			spill.tween_callback(_spill_ball.bind(i, bullet_dir, from_y))
	# Отдача выстрела
	Juice.shake(0.35)
	Juice.kick(Vector2(-bullet_dir * 12.0, 0.0))
	Juice.squash(rig, -bullet_dir, 0.15)
	Juice.spray(from + Vector2(bullet_dir * 62.0, 0.0), Spray.EMBERS, 26, Vector2(bullet_dir, -0.35))

## Сколько шаров вылетит: вся корзина, если есть чем заплатить за бросок
func balls_to_throw() -> int:
	return extra_balls + 1 if hud.diamond_count >= Balance.THROW_DIAMONDS else 0

func _spill_ball(number: int, bullet_dir: int, from_y: float) -> void:
	Bullet.bullet_spawn(get_parent(), global_position, bullet_dir, from_y, number, ball_reach)

## Сколько снимет палка. Скелетов косят толпой, а гриб, дома и боссы бьются по одному: им достаётся больше
func stick_hit(target: Node) -> int:
	return roundi(damage_current * (1.0 if target.is_in_group("skeletons") else Balance.STICK_BIG)) + sword_bonus

func _on_hit_box_area_entered(area: Area2D) -> void:
	# area = Enemy HurtBox -> DamageBox -> AtackDirection -> Mushroom
	var target = area.get_parent().get_parent().get_parent()
	if target.has_method("take_damage"):
		Juice.sword_hit(disable_hit_box.global_position.lerp(area.global_position, 0.5),
			-1.0 if anim.flip_h else 1.0, maxi(state - ATTACK, 0) if state <= ATTACK2 else 0)
		target.take_damage(roundi(stick_hit(target) * stick_power))
