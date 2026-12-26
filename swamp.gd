extends "res://game.gd"
## Второй уровень, проба. Лавка стоит на границе: слева лес с грибами и теремом хромого Короля,
## справа болото, где из воды смотрят кикиморы. Скелеты идут с обеих сторон.
## Бой, лавка, сутки и волны — общие, из game.gd; сцена swamp.tscn унаследована от game.tscn.
## Попадают сюда, пройдя первый, или из «Загрузить». Для пробы — открыть swamp.tscn и нажать F6.

@export var border: float = 330.0          ## Где кончается лес и начинается болото (лавка в нуле)
@export var hero_from: float = -2600.0     ## Откуда Лукьян начинает путь
@export var coins_step: float = 230.0      ## Через сколько точек лежат кучки монет
@export var coins_to: float = 3400.0       ## Докуда они лежат на болоте
@export var shop_mushroom: float = -690.0  ## Гриб возле лавки
@export var house_mushroom: float = -4000.0 ## Гриб возле терема
@export var watchers: Array[float] = [900.0, 1700.0, 2600.0, 3500.0, 4500.0]  ## Где в воде сидят кикиморы

@export var yaga_now: bool = false         ## Для пробы: Баба-яга прилетает на бой сразу, в любой день
@export_enum("Нет", "Цветёт папоротник", "Гроза", "Туман") var night_now: int = 0  ## Для пробы: сразу такая ночь

const NEAR_SHOP := 900.0       # отсюда лавку уже видно: дальше цели обычные
const KIKIMORA_EVERY := Vector2(9.0, 16.0)  # раз в сколько секунд выныривает кикимора, пока герой на болоте
const RAID_DAY := 2            # с этого дня кикимора бегает к лавке за монетами
const RAID_EVERY := Vector2(35.0, 55.0)
const RAID_COINS := 4          # ради меньшего не вылезет
const SNAGS := [1300.0, 2150.0, 3050.0, 4000.0]  # коряги, на которых сидят вороны
const CROW_DAYS := [2, 4, 6]   # с этих дней их одна, две и три
const CROW_BACK := Vector2(15.0, 28.0)   # через сколько на место сбитой прилетает другая
const SHOP_CROW_DAY := 2       # с этого дня ещё одна кружит у лавки
const SHOP_CROW_BACK := Vector2(25.0, 45.0)

const WISPS := 14              # болотных огоньков

const SHADOW_DAY := 3          # ночью по луне проносится тень
const PRANK_DAY := 5           # с этого дня Яга раз в день задевает помелом
const YAGA_DAY := 10           # не позвали свистком — явится сама, и не раньше чем через день после Короля
const WHISTLE_NEAR := 520.0    # свистеть нужно у лавки
const HUT_HEARS := 1700.0      # дальше избушка свиста Яги не слышит

const HOME_DAY := 15           # кто остался после победы, на рассвете этого дня идёт домой

enum YagaState { AWAY, HERE, BEATEN }

var _kikimora_left: float = 6.0
var _raid_left: float = 12.0
var hoard: int = 0             # сколько монет кикиморы унесли под воду: носит с собой та, что бегает к лавке
var _arrived: bool = false     # герой дошёл до лавки
var yaga: Yaga = null
var yaga_state: YagaState = YagaState.AWAY
var _king_fell_day: int = 0
var _shadow_seen: bool = false
var _prank_day: int = 0        # в какой день уже шалила
var has_whistle: bool = false  # подобрал костяной свисток Короля
var _whistle_loot: BoneWhistle = null
var _whistle_rest: float = 0.0 # пока не отдышится, снова не свистнуть
var _yaga_called: bool = false # свистнул, она уже летит
var _hut_told: bool = false    # подсказку про ответный свист уже показали
var hut: HutWalk
var treat: MorningTreat        # утренние грибы и угощение избушки
var odd := OddNights.new()     # папоротник, гроза и туман раз в несколько ночей
var _ending: float = 14.0      # Яга удрала: столько на то, чтобы собрать добычу, потом спросим, домой ли
var _home_day: int = 0         # остался: в этот день на рассвете идёт домой
var _snags: Array[Snag] = []
var _crow_left: float = 2.0    # столько до следующей вороны
var _shop_crow_left: float = 6.0
var _hat_day: int = 0          # в какой день унесли шляпу
var _yaga_left: float = 12.0   # столько ждём после рассвета или заката

func _enter_tree() -> void:
	if Places.now == 1:   # пришли из меню: пробы из сцены не в счёт
		start_day = 1
		yaga_now = false
		night_now = 0
	$House/MonsterHouse2.terem = true
	$House/MonsterHouse2.spider_fury = 2
	super._enter_tree()
	king_scene = preload("res://Mobs/limping_king.tscn")
	$UI/HUD.boss_title = "👑 Хромой Король 👑"
	calm_music = "Музыка_болото"
	siege_music = "Музыка_болото_осада"
	# Справа леса нет: ни чащи, ни кустов, а валуны нарисованы прямо в воде (swamp_generator.py)
	$Decor/Спереди.modulate = Color(0.78, 0.74, 0.6)   # зелень пожухла
	for prop in $Decor/Спереди.get_children():
		if prop.position.x > border:
			prop.free()
	for thicket in $Decor/Чаща.get_children():
		if thicket.position.x > border:
			thicket.free()
	$UI/HUD.extra_bones = Balance.SWAMP_SKELETON_BONES
	$Mobs.child_entered_tree.connect(_enrich)    # и те, что уже стоят в сцене: они входят в дерево позже уровня
	$House.child_entered_tree.connect(_enrich)   # скелеты из терема
	_place($Mobs/Mushroom1, shop_mushroom)
	_place($Mobs/Mushroom2, house_mushroom)

# На болоте враги щедрее: до терема нужно успеть прокачаться
func _enrich(mob: Node) -> void:
	if mob is SkeletonKing or not "gold_coin_count" in mob:
		return
	if "diamond_coin_count" in mob:
		mob.gold_coin_count += Balance.SWAMP_MUSHROOM_GOLD
		mob.diamond_coin_count += Balance.SWAMP_MUSHROOM_DIAMONDS
	else:
		mob.gold_coin_count += Balance.SWAMP_SKELETON_GOLD

# Дом один — терем Короля, в лесу. Обычный дом монстров здесь не просыпается
func _place_houses() -> void:
	var forest: Vector2 = $House/MonsterHouse.position
	$House/MonsterHouse.position = $House/MonsterHouse2.position
	$House/MonsterHouse2.position = forest
	_lair_x = forest.x

func _stage_for_day(day: int) -> int:
	return 2 if day >= lair_day else 0

func _awaken_houses() -> void:
	var house := get_node_or_null("House/MonsterHouse2")
	if story_stage == 2 and house:
		house.awaken()

# Терем рухнул — из обломков выбирается хромой Король. Войска у него нет: пал он — и бой окончен
func _on_house_destroyed(house: Node2D) -> void:
	_give_moon_gift(house)
	if boss_state != Boss.SLEEPING:
		return
	boss_state = Boss.ALIVE
	var x := house.global_position.x   # пока ждём, дом исчезнет
	await get_tree().create_timer(HouseFall.AGONY + 0.5, false).timeout
	_show_siege_text("Терем рухнул!\nИз обломков лезет хромой Король")
	await get_tree().create_timer(2.0, false).timeout
	if boss_state == Boss.ALIVE and not is_instance_valid(king):
		_spawn_king(x)
		$Manager.save_king()

func _on_king_died() -> void:
	boss_state = Boss.DEFEATED
	_king_fell_day = current_day
	player.rig.face.triumph()
	_show_siege_text("Хромой Король пал!")
	_drop_whistle(king.global_position)

func _drop_whistle(at: Vector2) -> void:
	_whistle_loot = BoneWhistle.drop(self, at)
	_whistle_loot.taken.connect(_on_whistle_taken)

# Гриб живёт здесь и сюда же возвращается после гибели
func _place(mushroom: Node2D, x: float) -> void:
	mushroom.position.x = x
	mushroom.spavn_position_x = absf(x)
	mushroom.respavn_mob = x > 0.0
	mushroom.rest_more = Balance.SWAMP_MUSHROOM_REST

func _ready() -> void:
	SwampSide.add(self, border)
	var voices := SwampVoices.new()
	voices.game = self
	add_child(voices)
	hut = HutWalk.new()
	hut.reached.connect(_on_hut_reached)
	add_child(hut)
	treat = MorningTreat.new()
	treat.game = self
	add_child(treat)
	odd.game = self
	add_child(odd)
	Global.ensure_key("whistle", KEY_R)
	has_whistle = yaga_now   # для пробы боя свисток уже в кармане
	super._ready()
	owl.forest_to = border - 200.0
	player.lightning_gift = true
	if not Tuning.testing:
		_give_upgrades(1)   # всё первой ступени: и лавка уже не развалюха
	Signals.gold_changed.emit(Global.road_loot.get("gold", 0))  # собранное на пути за лавкой
	Signals.diamond_changed.emit(Global.road_loot.get("diamond", 0))
	Signals.red_changed.emit(Global.road_loot.get("red", 0))
	if Places.now == 1 and not $Manager.loading:
		Saves.keep_start(1)
	player.position.x = hero_from
	player.get_node("Camera2D").reset_smoothing()
	if not $Manager.loading:   # из сохранения вернутся только неподобранные
		lay_coins(hero_from + 420.0, -300.0, coins_step)
		lay_coins(border + 250.0, coins_to, coins_step)
	for x in watchers:
		var eyes := KikimoraEyes.new()
		eyes.position.x = x
		add_child(eyes)
	for x in SNAGS:
		var snag := Snag.new()
		snag.position.x = x
		snag.side = [-1.0, 1.0].pick_random()
		add_child(snag)
		_snags.append(snag)
	for i in WISPS:
		var wisp := SwampWisp.new()
		wisp.position = Vector2(lerpf(border + 250.0, world_edge_x, (i + randf()) / WISPS), randf_range(430.0, 560.0))
		add_child(wisp)
	if not Global.intro_seen and not $Manager.loading:   # после поражения сценку не повторяем
		Global.intro_seen = true
		_play_scene.call_deferred()
	elif night_now > 0:
		_try_night.call_deferred()

func _play_scene() -> void:
	var scene := SwampIntro.new()
	scene.game = self
	scene.finished.connect(func():
		end_cutscene()
		day_text_play()
		if night_now > 0:
			_try_night())
	begin_cutscene(scene)

# Проба ночи: Лукьян сразу у лавки
func _try_night() -> void:
	player.position.x = -200.0
	player.get_node("Camera2D").reset_smoothing()
	odd.try_now(night_now)

func own_goal() -> String:
	if chasing:
		return super.own_goal()
	if boss_state == Boss.ALIVE and is_instance_valid(king):
		return "Одолей хромого Короля!"
	if yaga_state == YagaState.HERE:
		return "Прогони Бабу-ягу!"
	if raider():
		return "Кикимора крадёт монеты у лавки! Ударь её — всё высыплется"
	for crow in get_tree().get_nodes_in_group("crows"):
		if crow.has_hat:
			return "Ворона кружит с твоей шляпой! Сбей её, когда подлетит" if crow is ShopCrow else "Ворона сидит в твоей шляпе! Стукни по коряге"
	if odd.goal() != "":
		return odd.goal()
	if new_hat_waits():
		return "Лавочник припас новую шляпу"
	if yaga_state == YagaState.BEATEN and not is_night() and _siege_remaining == 0 and not _siege_coming:
		return "Баба-яга удрала. Болото притихло"
	if yaga_state == YagaState.AWAY and is_instance_valid(_whistle_loot) and not has_whistle:
		return "Король что-то обронил"
	if yaga_state == YagaState.AWAY and has_whistle and _calm():
		return "Наберись сил и свистни у лавки [R]"
	if not treat.tasted and treat.tray_out():
		return "Лавочник вынес грибы. Подойди и нажми [G]"
	if boss_state == Boss.DEFEATED and not is_night() and _siege_remaining == 0 and not _siege_coming:
		return "Король пал. Но болото ещё не спит"
	if not _arrived and absf(player.global_position.x) < NEAR_SHOP:
		_arrived = true
	if _arrived or _siege_coming or _siege_remaining > 0:
		return ""
	return "Монеты ведут к болоту"

# Грибницы растут только в лесу
func mycelium_spots() -> Array:
	return super.mycelium_spots().filter(func(spot): return spot[1] < border)

# ─── Кикиморы ────────────────────────────────────────────────────────────────

func _process(delta: float) -> void:
	super._process(delta)
	if cutscene or chasing or _defeated or not player.alive:
		return
	_whistle_rest -= delta
	if hut.away() and not _calm():
		hut.release()   # скелеты идут к лавке: ей пора на место
	_watch_yaga(delta)
	_watch_crows(delta)
	if _near_shop and new_hat_waits():
		give_hat()
	if yaga_state == YagaState.BEATEN:
		_watch_home(delta)
	_watch_raid(delta)
	if player.global_position.x < border + 260.0:
		return
	_kikimora_left -= delta
	if _kikimora_left > 0.0 or not get_tree().get_nodes_in_group("kikimoras").is_empty():
		return
	_kikimora_left = randf_range(KIKIMORA_EVERY.x, KIKIMORA_EVERY.y) * (0.8 if is_night() else 1.0)
	var plans := kikimora_plans()
	if not plans.is_empty():
		send_kikimora(plans.pick_random())

## Чему она научилась к этому дню: в первый только смотрит из воды, дальше каждый день вреднее
func kikimora_plans() -> Array:
	var plans := []
	if current_day >= 2 and Kikimora.nearest_coin(get_tree(), player.global_position.x + 260.0, 200.0):
		plans.append(Kikimora.Plan.COINS)
	if current_day >= 3:
		plans.append(Kikimora.Plan.LEGS)
	if current_day >= 4 and $UI/HUD.balance("gold") > 0:
		plans.append(Kikimora.Plan.POCKET)
	if current_day >= 5 and is_night():
		plans.append(Kikimora.Plan.CLAWS)
	return plans

## Выныривает: за ноги — прямо у героя, за монетами — там, где они лежат, остальное — чуть впереди
func send_kikimora(plan: Kikimora.Plan) -> Kikimora:
	var way := -1.0 if player.anim.flip_h else 1.0
	var x: float = player.global_position.x + way * 270.0
	if plan == Kikimora.Plan.LEGS:
		x = player.global_position.x + way * 42.0 + player.velocity.x * Kikimora.RISE_TIME
	elif plan == Kikimora.Plan.COINS:
		var coin := Kikimora.nearest_coin(get_tree(), player.global_position.x + 260.0, 200.0)
		if coin:
			x = coin.global_position.x - 40.0
	elif plan == Kikimora.Plan.RAID:
		x = border + 240.0
		if absf(player.global_position.x - x) < 170.0:
			x += 340.0
	var kikimora := Kikimora.new()
	kikimora.plan = plan
	if plan == Kikimora.Plan.RAID:
		kikimora.loot = hoard
		hoard = 0
	kikimora.carried_off.connect(_on_carried_off.bind(plan))
	kikimora.border = border
	kikimora.position.x = clampf(x, border + 200.0, 5400.0)
	$Mobs.add_child(kikimora)
	return kikimora

# Одна из них бегает к самой лавке: сгребает монеты, что лежат на земле. И днём, и в осаду
func _watch_raid(delta: float) -> void:
	_raid_left -= delta
	if _raid_left > 0.0 or current_day < RAID_DAY or hut.away() or yaga_state == YagaState.HERE or boss_state == Boss.ALIVE:
		return
	if absf(player.global_position.x - Signals.shop.global_position.x) > NEAR_SHOP or not get_tree().get_nodes_in_group("kikimoras").is_empty():
		return
	if Kikimora.coins_by_shop(get_tree()).size() >= (1 if hoard > 0 else RAID_COINS):
		_raid_left = randf_range(RAID_EVERY.x, RAID_EVERY.y)
		send_kikimora(Kikimora.Plan.RAID)

func _on_carried_off(gold: int, plan: Kikimora.Plan) -> void:
	hoard += gold
	if plan == Kikimora.Plan.RAID:
		$UI/HUD.hint("Кикимора унесла монеты. Поймаешь — всё высыплется")

## Та, что бежит к лавке или от неё
func raider() -> Kikimora:
	for kikimora in get_tree().get_nodes_in_group("kikimoras"):
		if kikimora.plan == Kikimora.Plan.RAID and (kikimora.loot > 0 or kikimora.hits == 0):
			return kikimora
	return null

# ─── Вороны ──────────────────────────────────────────────────────────────────

# Ночью и в бою с Ягой их нет: и без них тесно
func _watch_crows(delta: float) -> void:
	var crows := get_tree().get_nodes_in_group("crows")
	if deep_night() or not _calm() or yaga_state == YagaState.HERE:
		for crow in crows:
			crow.leave()
		_crow_left = 4.0
		_shop_crow_left = 12.0
		return
	var above_shop := crows.filter(func(crow): return crow is ShopCrow)
	_shop_crow_left -= delta
	if above_shop.is_empty() and _shop_crow_left <= 0.0 and current_day >= SHOP_CROW_DAY and not hut.away():
		send_shop_crow()
	_crow_left -= delta
	if _crow_left > 0.0 or crows.size() - above_shop.size() >= CROW_DAYS.filter(func(day): return current_day >= day).size():
		return
	var free := _snags.filter(func(snag): return snag.bird == null and absf(snag.position.x - player.global_position.x) > 380.0)
	if not free.is_empty():
		_crow_left = 1.5
		send_crow(free.pick_random())

func send_crow(snag: Snag) -> Crow:
	var crow := Crow.new()
	crow.snag = snag
	snag.bird = crow
	crow.beaten.connect(func(): _crow_left = randf_range(CROW_BACK.x, CROW_BACK.y))
	return _let_out(crow)

func send_shop_crow() -> Crow:
	var crow := ShopCrow.new()
	crow.beaten.connect(func(): _shop_crow_left = randf_range(SHOP_CROW_BACK.x, SHOP_CROW_BACK.y))
	return _let_out(crow)

func _let_out(crow: Crow) -> Crow:
	crow.game = self
	crow.stole.connect(func():
		_hat_day = current_day
		$UI/HUD.hint("Без шляпы удары больнее"))
	$Mobs.add_child(crow)
	return crow

## Унесли вчера — утром у лавочника есть другая
func new_hat_waits() -> bool:
	return not player.hat and current_day > _hat_day and _calm() and not deep_night() and shop_open() \
		and get_tree().get_nodes_in_group("lost_hats").is_empty()

func give_hat() -> void:
	LostHat.toss(self, Signals.shop.global_position + Vector2(0, -40))
	$UI/HUD.hint("Лавочник дал новую шляпу")
	for crow in get_tree().get_nodes_in_group("crows"):
		crow.hold(12.0)   # дать хоть поносить

# ─── Баба-яга ────────────────────────────────────────────────────────────────

# Сначала тень на луне, потом шалости, потом бой
func _watch_yaga(delta: float) -> void:
	if yaga_state != YagaState.AWAY or is_instance_valid(yaga) or _yaga_called:
		return
	var shadow_time := current_day >= SHADOW_DAY and is_night() and not _shadow_seen
	var fight_time := yaga_now or boss_state == Boss.DEFEATED and current_day >= maxi(YAGA_DAY, _king_fell_day + 1) and not is_night() and _siege_remaining == 0
	var prank_time := current_day >= PRANK_DAY and _prank_day < current_day and _arrived and boss_state != Boss.ALIVE
	if not (shadow_time or fight_time or prank_time):
		return
	_yaga_left -= delta
	if _yaga_left > 0.0:
		return
	_yaga_left = 12.0
	if fight_time:
		call_yaga()
	elif shadow_time:
		_shadow_seen = true
		YagaShadow.cross($BG/MoonLayer/Moon)
	else:
		_prank_day = current_day
		send_prank()

## Пролетит низко и заденет помелом
func send_prank() -> Yaga:
	yaga = _new_yaga()
	yaga.prank = true
	yaga.position.x = player.global_position.x - yaga.direction * 1000.0
	$Mobs.add_child(yaga)
	return yaga

## saved_health — сколько у неё оставалось в сохранении; 0 — бой начинается сначала
func call_yaga(saved_health: int = 0) -> void:
	yaga_state = YagaState.HERE
	_show_siege_text("Баба-яга летит!")
	yaga = _new_yaga()
	yaga.full_health = roundi(yaga.full_health * Balance.difficulty("boss"))
	yaga.health = mini(saved_health, yaga.full_health)
	yaga.position.x = clampf(player.global_position.x - yaga.direction * 900.0, -Yaga.EDGE, Yaga.EDGE)
	yaga.called.connect(_on_yaga_called)
	yaga.beaten.connect(_on_yaga_beaten)
	yaga.whistled.connect(_on_yaga_whistled)
	yaga.hushed.connect(hut.release)
	yaga.can_whistle = _hut_hears
	$UI/HUD.boss_title = "🧹 Баба-яга 🧹"
	$Mobs.add_child(yaga)
	Signals.boss_health_changed.emit(yaga.health, yaga.full_health)
	if saved_health == 0:
		$Manager.save_yaga()
	elif yaga.health <= yaga.full_health / 2.0:
		yaga.come_on_foot()

func _new_yaga() -> Yaga:
	var witch := Yaga.new()
	witch.direction = [-1.0, 1.0].pick_random()
	witch.broom_hit = roundi(witch.broom_hit * Balance.difficulty("king_damage"))
	witch.burn = roundi(witch.burn * Balance.difficulty("king_damage"))
	_shade.call_deferred(witch)
	return witch

# Тень на воде, пока летит
func _shade(witch: Yaga) -> void:
	WaterShade.under(witch, load(YagaRig.ART % "shadow"), 170.0, border,
		func(): return witch.look.in_mortar or witch.move == Yaga.Move.FLEE, func(): return witch.direction)

# На болоте ей служат кикиморы, в лесу — мертвецы
func _on_yaga_called(from: Vector2) -> void:
	if player.global_position.x > border + 260.0:
		if get_tree().get_nodes_in_group("kikimoras").is_empty():
			send_kikimora([Kikimora.Plan.LEGS, Kikimora.Plan.CLAWS].pick_random())
	else:
		_on_king_summon(2, from)

func _on_yaga_beaten() -> void:
	player.rig.face.triumph()
	yaga_state = YagaState.BEATEN
	hut.release()
	_show_siege_text("Баба-яга удрала верхом на помеле!")

# ─── Сохранение ──────────────────────────────────────────────────────────────

# Общее (герой, лавка, терем, Король, день) пишет manager.gd, здесь — то, чего нет на первом уровне
func save_own(cfg: ConfigFile) -> void:
	treat.save(cfg)
	odd.save(cfg)
	var whistle_x: Variant = null
	if boss_state == Boss.DEFEATED and not has_whistle and is_instance_valid(_whistle_loot):
		whistle_x = _whistle_loot.position.x
	elif is_instance_valid(king) and not king.alive and boss_state == Boss.ALIVE:   # как раз падает: войска у него нет
		cfg.set_value("boss", "state", Boss.DEFEATED)
		whistle_x = king.position.x
	cfg.set_value("swamp", "whistle_x", whistle_x)
	cfg.set_value("swamp", "whistle", has_whistle)
	cfg.set_value("swamp", "arrived", _arrived)
	cfg.set_value("swamp", "king_fell", _king_fell_day if _king_fell_day > 0 else current_day)
	cfg.set_value("swamp", "shadow", _shadow_seen)
	cfg.set_value("swamp", "prank_day", _prank_day)
	cfg.set_value("swamp", "hut_told", _hut_told)
	cfg.set_value("swamp", "yaga", yaga_state)
	cfg.set_value("swamp", "yaga_health", yaga.health if yaga_state == YagaState.HERE and is_instance_valid(yaga) else 0)
	cfg.set_value("swamp", "home_day", _home_day)
	cfg.set_value("swamp", "hat", player.hat or not get_tree().get_nodes_in_group("lost_hats").is_empty())
	cfg.set_value("swamp", "hat_day", _hat_day)
	cfg.set_value("swamp", "hoard", get_tree().get_nodes_in_group("kikimoras").reduce(func(sum, kikimora): return sum + kikimora.loot, hoard))
	cfg.set_value("swamp", "coins", get_tree().get_nodes_in_group("road_coins").filter(
		func(coin): return not coin._gone).map(func(coin): return coin.position.x))

func load_own(cfg: ConfigFile) -> void:
	treat.restore(cfg)
	odd.restore(cfg)
	_arrived = cfg.get_value("swamp", "arrived", false)
	has_whistle = cfg.get_value("swamp", "whistle", false)
	_king_fell_day = cfg.get_value("swamp", "king_fell", 0) if boss_state == Boss.DEFEATED else 0
	_shadow_seen = cfg.get_value("swamp", "shadow", false)
	_prank_day = cfg.get_value("swamp", "prank_day", 0)
	_hut_told = cfg.get_value("swamp", "hut_told", false)
	_home_day = cfg.get_value("swamp", "home_day", 0)
	_hat_day = cfg.get_value("swamp", "hat_day", 0)
	hoard = cfg.get_value("swamp", "hoard", 0)
	if not cfg.get_value("swamp", "hat", true):
		player.put_hat(false)
	for x in cfg.get_value("swamp", "coins", []):
		_lay_coin(x)
	if cfg.has_section_key("swamp", "whistle_x"):
		_drop_whistle(Vector2(cfg.get_value("swamp", "whistle_x"), Gib.GROUND - 60.0))
	player.get_node("Camera2D").reset_smoothing()
	match int(cfg.get_value("swamp", "yaga", YagaState.AWAY)):
		YagaState.HERE:
			call_yaga(maxi(cfg.get_value("swamp", "yaga_health", 0), 1))
		YagaState.BEATEN:
			yaga_state = YagaState.BEATEN

# ─── Домой ───────────────────────────────────────────────────────────────────

func _watch_home(delta: float) -> void:
	if not _calm():
		return
	if _home_day > 0:
		if current_day >= _home_day and not is_night():
			go_home()
		return
	_ending -= delta
	if _ending > 0.0:
		return
	var screen := _show_story(Story.SWAMP_ENDING)   # show_story на болоте выключен: он про страницы первого уровня
	if screen == null:
		return   # пауза или сценка: спросим, как закончится
	_home_day = maxi(HOME_DAY, current_day + 1)
	screen.closed.connect(func():
		if screen.choice == 0:
			go_home.call_deferred())

## Лавка прощается и уходит, а он — домой: UI/Story/swamp_farewell.gd, потом home_scene.gd
func go_home() -> void:
	if cutscene:
		return
	var scene := SwampFarewell.new()
	scene.game = self
	begin_cutscene(scene)

# ─── Костяной свисток ────────────────────────────────────────────────────────

func _on_whistle_taken() -> void:
	has_whistle = true
	_show_siege_text("Костяной свисток…\nЧей же он?")

func _input(event: InputEvent) -> void:
	super._input(event)
	if event.is_action_pressed("whistle") and has_whistle and _whistle_rest <= 0.0 and not get_tree().paused \
			and not (cutscene or chasing or _defeated) and player.alive and player.dazed_left <= 0.0:
		blow_whistle()
	elif event.is_action_pressed("mushrooms") and _near_shop and treat.tray_out() and player.alive and not get_tree().paused:
		get_viewport().set_input_as_handled()
		treat.open()

## У лавки в спокойный час — зовёт Бабу-ягу. В бою с ней — останавливает избушку
func blow_whistle() -> void:
	_whistle_rest = 1.5
	player.rig.blow()
	Sounds.play("Свисток", player.global_position, 0.02)
	Juice.ground(GroundFx.WAVE, Vector2(player.global_position.x, Gib.GROUND - 3.0), 150.0, BoneWhistle.GLOW, 0.6)
	var hud = $UI/HUD
	if yaga_state == YagaState.HERE:
		if hut.coming():
			_whistle_rest = 8.0
			hut.doubt()
			hud.hint("Избушка задумалась")
	elif yaga_state == YagaState.AWAY and not _yaga_called and not is_instance_valid(yaga):
		if not _calm():
			hud.hint("Не до свиста: скелеты близко")
		elif absf(player.global_position.x - Signals.shop.global_position.x) > WHISTLE_NEAR:
			hud.hint("Никто не отозвался. Может, у лавки?")
		else:
			_yaga_called = true
			await get_tree().create_timer(1.1, false).timeout
			Signals.shop.stretch()   # избушка узнала свисток
			await get_tree().create_timer(2.4, false).timeout
			_yaga_called = false
			if yaga_state == YagaState.AWAY and not _defeated:
				call_yaga()

func _calm() -> bool:
	return _siege_remaining == 0 and not _siege_coming

# Далеко — не услышит, рядом — идти некуда, в осаду — лавка нужна на месте
func _hut_hears() -> bool:
	var gap := absf(yaga.global_position.x - Signals.shop.global_position.x)
	return _calm() and not hut.away() and gap < HUT_HEARS and gap > HutWalk.CLOSE + 80.0

func _on_yaga_whistled() -> void:
	hut.call_to(yaga)
	_show_siege_text("Яга свистит избушке!")
	if has_whistle and not _hut_told:
		_hut_told = true
		$UI/HUD.hint("[R] — свистнуть в ответ")
	elif treat.hut_fed:
		$UI/HUD.hint("Сытая избушка упирается")

func _on_hut_reached() -> void:
	if is_instance_valid(yaga) and yaga.alive:
		yaga.feed()
		_show_siege_text("Яга подкрепилась в избушке!")

func shop_open() -> bool:
	return hut == null or not hut.away()

func shop_hint() -> String:
	return "[F] — торговать     [G] — грибы на сегодня" if treat.tray_out() else super.shop_hint()

## Утром Яга не торопится: сначала гриб
func yaga_waits(seconds: float) -> void:
	if not yaga_now:
		_yaga_left = maxf(_yaga_left, seconds)

func landmarks() -> Array:
	var marks := []
	if is_instance_valid(_whistle_loot) and not has_whistle:
		marks.append([_whistle_loot, "Свисток"])
	for crow in get_tree().get_nodes_in_group("crows"):
		if crow.has_hat:
			marks.append([crow, "Шляпа"])
	if raider():
		marks.append([raider(), "Кикимора"])
	if yaga_state == YagaState.HERE and is_instance_valid(yaga):
		marks.append([yaga, "Баба-яга"])
	return marks

func boss_fight() -> bool:
	return yaga_state == YagaState.HERE or super.boss_fight()

func _update_sound() -> void:
	if yaga_state != YagaState.HERE or cutscene or _defeated:
		super._update_sound()
		return
	Sounds.music("Музыка_Яга")
	Sounds.ambient(night_voice())

## В грозу вместо сверчков дождь
func night_voice() -> String:
	return "Дождь" if odd.night is StormNight and odd.night.power > 0.25 else super.night_voice()

# ─── Особенные ночи ──────────────────────────────────────────────────────────

# В туман скелетов меньше
func start_siege() -> void:
	var share := wave_share
	wave_share *= odd.wave()
	super.start_siege()
	wave_share = share

# И о второй волне никто не предупредит
func _announce_second_wave() -> void:
	if odd.kind != OddNights.Kind.FOG:
		super._announce_second_wave()
