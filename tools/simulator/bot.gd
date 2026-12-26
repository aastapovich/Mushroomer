extends Node
## Бот-игрок: проходит настоящую игру, нажимая те же действия, что и человек,
## и пишет статистику. Запускается через simulate.ps1 в отдельной копии проекта.
## Параметры после "--": profile=strong|medium|slider|thrower|home|raider|monkey  plan=full|guard|home  seed=1  minutes=40
## Три робота с разными привычками (tools/simulator/three.py): home — домосед, raider — ломатель, thrower — играет, как автор

const PROFILES := {
	# reaction — задержка реакции, с; jitter — ошибка во времени удара, с;
	# miss — доля явно неудачных замахов; guard — доля вовремя закрытых щитом ударов;
	# watch — как часто вспоминает о лавке, с; worry — при каком здоровье лавки бросает дела
	"strong": {"reaction": 0.18, "jitter": 0.03, "miss": 0.04, "guard": 0.9, "watch": 1.0, "worry": 0.75,
		"early": 30.0, "raid_hp": 0.7, "shopping": 1.0, "magic": 0.9, "loot": 400.0, "slide": false},
	"medium": {"reaction": 0.35, "jitter": 0.09, "miss": 0.2, "guard": 0.4, "watch": 12.0, "worry": 0.45,
		"early": 0.0, "raid_hp": 0.5, "shopping": 0.5, "magic": 0.35, "loot": 220.0, "slide": false},
	# Сильный игрок, который бьёт скелетов подкатом
	"slider": {"reaction": 0.18, "jitter": 0.03, "miss": 0.04, "guard": 0.9, "watch": 1.0, "worry": 0.75,
		"early": 30.0, "raid_hp": 0.7, "shopping": 1.0, "magic": 0.9, "loot": 400.0, "slide": true},
	# Отбивается шарами: алмазы покупает первым делом, а прокачивает на то, что осталось. Так играет автор
	"thrower": {"reaction": 0.35, "jitter": 0.09, "miss": 0.2, "guard": 0.4, "watch": 5.0, "worry": 0.6,
		"early": 10.0, "raid_hp": 0.5, "shopping": 1.0, "magic": 1.0, "loot": 300.0, "slide": false, "throws": 0.6},
	# Домосед: от лавки далеко не отходит, часто на неё смотрит, к дому идёт поздно и окрепнув (plan=home)
	"home": {"reaction": 0.32, "jitter": 0.08, "miss": 0.17, "guard": 0.5, "watch": 3.0, "worry": 0.7,
		"early": 30.0, "raid_hp": 0.8, "shopping": 1.0, "magic": 0.5, "loot": 260.0, "slide": false, "bolts": true},
	# Ломатель: как только нашёлся дом — туда, о лавке вспоминает редко
	"raider": {"reaction": 0.32, "jitter": 0.08, "miss": 0.17, "guard": 0.4, "watch": 14.0, "worry": 0.45,
		"early": 0.0, "raid_hp": 0.45, "shopping": 0.8, "magic": 0.5, "loot": 260.0, "slide": false, "bolts": true},
}
const SCREEN := 640.0
const SWORD_REACH := 60.0     # уверенная дальность до центра врага
const FIRST_HIT := 0.17        # через сколько после нажатия меч бьёт
const ACTIONS := ["left", "right", "run", "block", "atack", "super_atack", "laser", "lightning"]
const NIGHT_GOLD := 10000     # night=N: одна ночь N, кошелёк бездонный — считаем, во сколько она обходится
const NIGHT_BONES := 10000

var cfg := {"profile": "strong", "plan": "full", "seed": "1", "minutes": "40"}
var me: Dictionary
var rng := RandomNumberGenerator.new()
var g: Node
var p: CharacterBody2D
var hud: Node
var rules: Node               # проверка правил игры (rules.gd)
var shop: Node

var t := 0.0                  # игровое время
var done := false
var goal := "farm"
var _think := 0.0
var _watch := 0.0
var _shop_seen := 1.0         # доля здоровья лавки, какой её помнит бот
var _release := {}            # действие -> когда отпустить
var _lock := 0.0              # до этого времени бот занят начатым действием
var _block_from := -1.0
var _block_to := -1.0
var _gas_seen := {}           # раздувающийся гриб -> решил ли бот убегать
var _judged := {}             # замахи врагов, по которым решение уже принято
var _miss_now := 0.0
var _miss_until := 0.0        # ошибка относится к одному замаху, потом игрок поправляется
var _raid_house: Node = null
var _next_trade := 20.0
var _house_seen := 0          # в какой день нашёлся дом: домосед пойдёт к нему позже
var _night_known := false

# ── статистика ──
var s := {"hero_damage": {}, "lives_lost": 0, "kills": {"skeleton": 0, "mushroom": 0, "king": 0}, "swings": 0,
	"balls": 0, "lasers": 0, "slides": 0, "blocks": 0, "buys": {}, "nights": [], "events": [], "minutes": []}
var _hp_last := 0
var _lives_last := 0
var _shop_last := 0
var _night := {}
var _minute := {}
var _trail := []
var _purse := {}
var _income := {}
const HAND_SHAKE := 0.02   # на столько обычно гуляет пауза, секунд
var _combo_strike: int = 0
var _combo_at: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100   # раньше героя: нажатие действует в том же кадре
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			cfg[kv[0]] = kv[1]
	rules = load("res://rules.gd").new()
	if cfg["profile"] == "monkey":
		var monkey: Node = load("res://monkey.gd").new()
		monkey.cfg = cfg
		monkey.rules = rules
		done = true
		get_tree().root.add_child.call_deferred(rules)
		get_tree().root.add_child.call_deferred(monkey)
		return
	add_child(rules)
	me = PROFILES[cfg["profile"]]
	seed(int(cfg["seed"]))
	rng.seed = int(cfg["seed"]) * 7919
	get_tree().node_added.connect(_strip_visuals)
	Global.level = int(cfg.get("level", Levels.MEDIUM))
	if cfg.has("load"):   # продолжить с сохранения: load=autosave_king.cfg
		Saves.chosen = "user://" + str(cfg["load"])
		Global.load_on_start = true
	Global.intro_seen = true   # заставку бот не смотрит
	if cfg.has("swamp"):   # второй уровень: swamp=1 — награды как в игре, swamp=0 — без прибавки
		Global.intro_seen = true
		Global.road_loot = {"gold": 40, "diamond": 2, "red": 1}
		if cfg["swamp"] == "0":
			Balance.SWAMP_SKELETON_GOLD = 0
			Balance.SWAMP_SKELETON_BONES = 0
			Balance.SWAMP_MUSHROOM_GOLD = 0
			Balance.SWAMP_MUSHROOM_DIAMONDS = 0
			Balance.SWAMP_KIKIMORA_GOLD = 1
	g = load("res://swamp.tscn" if cfg.has("swamp") else "res://game.tscn").instantiate()
	_apply_what_if()
	get_tree().root.add_child.call_deferred(g)
	await g.ready
	rules.watch(g)
	p = Signals.player
	p.clock = func() -> float: return t   # игра идёт быстрее настоящих часов
	Hand.wins = Balance.COMBO_WINS        # рука уже набита
	shop = Signals.shop
	hud = g.get_node("UI/HUD")
	if cfg.has("night"):
		_start_night()
	_hp_last = p.health
	_lives_last = p.lives
	_shop_last = shop.health
	Signals.player_health_changed.connect(func(_v): _note_hero_damage())
	Signals.shop_health_progress.connect(_on_shop_health)
	Signals.skeleton_killed.connect(func(): s["kills"]["skeleton"] += 1; _minute["kills"] = _minute.get("kills", 0) + 1)
	Signals.mushroom_killed.connect(func(): s["kills"]["mushroom"] += 1)
	for h in get_tree().get_nodes_in_group("monster_houses"):
		h.destroyed.connect(func(house): _event("дом разрушен: %s" % house.name))
	_new_minute()
	if cfg.has("king_falls"):
		_last_stand(float(cfg["king_falls"]))
	if cfg.has("siege_house"):
		_house_fight(g.get_node("House/" + str(cfg["siege_house"])))

# Одна ночь: night=8 gold_ups=3 bone_ups=4. Прокачка — какая обычно бывает к этому дню, в самой ночи её не покупают.
# Алмазов в запасе нет: всё, что брошено сверх подобранного, пришлось бы купить
func _start_night() -> void:
	var gold_ups := int(cfg.get("gold_ups", 1))
	var bone_ups := int(cfg.get("bone_ups", 1))
	g.odd.quiet = true        # обычная ночь: без грозы, тумана и цветка
	g.set_upgrades({"sword": gold_ups, "basket": int(cfg.get("basket", gold_ups)), "lightning": gold_ups, "magnet": gold_ups,
		"reach": bone_ups, "vitality": bone_ups, "slide": bone_ups, "walls": bone_ups})
	shop.health = shop.max_value_health
	p.health = p.max_health
	Signals.player_health_changed.emit(p.health)
	if g.current_day >= 5:    # первый дом к этому дню обычно уже пал
		p.unlock_laser()
	hud.load_state({"gold": NIGHT_GOLD, "diamond": 0, "killed": 0, "bones_bank": NIGHT_BONES, "skill": 30, "red": int(cfg.get("red", 3))})
	p.position.x = _shop_x() - 100.0
	if not g.skip_to_night():   # первая минута игры — ещё та, прошлая ночь
		g.state = g.NIGHT
		g._on_day_night_timeout()
	if cfg.get("fed", "") == "1":   # лавку накормили с вечера
		g.treat.feed_hut()
	goal = "guard"
	_next_trade = 0.0

# Сразу бой у дома: siege_house=MonsterHouse — герой стоит рядом, прогон кончается, когда дом падёт
func _house_fight(house: Node2D) -> void:
	var ups := int(cfg.get("ups", 1))
	g.set_upgrades({"sword": ups, "vitality": ups, "walls": ups, "slide": ups})
	shop.health = shop.max_value_health
	p.health = p.max_health
	Signals.player_health_changed.emit(p.health)
	p.position.x = house.position.x - 700.0 * signf(house.position.x)
	_raid_house = house
	goal = "raid"
	house.destroyed.connect(func(_h): _finish.call_deferred("дом пал"))

# Сразу последний бой: king_falls=4000 — Король только что погиб в этом месте, герой рядом.
# ups — уровень всех улучшений, к этому времени игрок их уже купил
func _last_stand(x: float) -> void:
	var ups := int(cfg.get("ups", 2))
	g.set_upgrades({"sword": ups, "vitality": ups, "walls": ups, "slide": ups})
	shop.health = shop.max_value_health
	p.health = p.max_health
	Signals.player_health_changed.emit(p.health)
	p.unlock_laser()
	hud.load_state({"gold": 0, "diamond": 0, "killed": 0, "bones_bank": 0, "skill": int(cfg.get("stars", 10)), "red": 0})
	p.position.x = float(cfg.get("hero_x", x - 60.0 * signf(x)))
	p.lives = int(cfg.get("lives", p.lives))
	Signals.player_died.emit(p.lives)
	g.boss_state = g.Boss.ALIVE
	if cfg.has("king_hp"):   # весь финал: king_hp=0 — Король выходит с полным здоровьем
		g._spawn_king(x, int(cfg["king_hp"]))
		return
	g._spawn_king(x, 1)
	g.king.take_damage(1)

# «А что если»: параметры игры, подменённые только на время прогона
func _apply_what_if() -> void:
	for pair in str(cfg.get("set", "")).split(",", false):   # set=SIEGE_DIAMONDS:8,DIAMOND_PER_BASKET:3 — числа из balance.gd
		(Balance as Script).set(pair.get_slice(":", 0), int(pair.get_slice(":", 1)))
		assert((Balance as Script).get(pair.get_slice(":", 0)) == int(pair.get_slice(":", 1)))
	var game_keys := {"wave": "skeleton_wave_count", "growth": "skeleton_wave_growth", "wave_max": "skeleton_wave_max"}
	for key in game_keys:
		if cfg.has(key):
			g.set(game_keys[key], int(cfg[key]))
	for key in ["first_house_day", "first_house_health", "lair_day", "lair_health", "start_day", "horde_skeletons", "horde_spiders", "horde_health", "horde_speed"]:
		if cfg.has(key):
			g.set(key, int(cfg[key]))
	if cfg.has("bomb"):   # какую долю здоровья героя снимает бомба, например 0.4
		get_tree().node_added.connect(func(node):
			if node.has_method("_release_spiders") and "bomb_damage" in node:
				node.bomb_damage = float(cfg["bomb"]))
	for key in ["difficulty_start", "difficulty_step", "wanderer_interval", "horde_interval"]:
		if cfg.has(key):
			g.set(key, float(cfg[key]))
	for house in [g.find_child("MonsterHouse"), g.find_child("MonsterHouse2")]:
		if cfg.has("house_every"):
			house.skeleton_spawn_interval = float(cfg["house_every"])
		if cfg.has("house_limit"):
			house.skeleton_spawn_limit = int(cfg["house_limit"])
	if cfg.has("mushroom_damage"):
		get_tree().node_added.connect(func(node):
			if node.name.begins_with("Mushroom") and "damage" in node:
				node.damage = int(cfg["mushroom_damage"]))
func _physics_process(delta: float) -> void:
	if done or p == null or not is_instance_valid(p):
		return
	if g._defeated:
		_finish("лавка разрушена")
		return
	if p.state == p.DEATH or not p.alive:
		_finish("герой погиб")
		return
	if get_tree().paused:
		for screen in g.get_children():
			if screen is StoryScreen:
				_event("история: " + screen.pages[0]["title"])
				screen.close()
		return
	t += delta
	_track(delta)
	for bomb in _blown():
		bomb.set_meta("old", true)
	if cfg.has("trace"):
		_trace()
	if g.yaga_state == g.YagaState.BEATEN if "yaga_state" in g else g.boss_state == g.Boss.DEFEATED:   # на болоте после Короля ещё Яга
		_finish("победа")
		return
	_count_income()
	if cfg.has("night") and t > 1.0 and g._siege_remaining == 0:
		_finish("отбился")
		return
	if t >= float(cfg["minutes"]) * 60.0 or g.current_day > int(cfg.get("days", 999)):
		_finish("время вышло")
		return
	for a in _release.keys():
		if t >= _release[a]:
			Input.action_release(a)
			_release.erase(a)
	_defend()
	if _block_to > t and t >= _block_from:
		return
	if _flee_gas():
		return
	_continue_combo()
	if t < _lock:
		return
	_think -= delta
	if _think <= 0.0:
		_think = me["reaction"] * rng.randf_range(0.6, 1.2)
		_choose_goal()
	_act()

# Без экрана красота не нужна: фон, куклы персонажей, частицы и огни не считаем
func _strip_visuals(node: Node) -> void:
	if node is CPUParticles2D or node is SkeletonRig or node is MushroomRig or node is HeroRig \
			or node is Light2D or node is LightOccluder2D or node.name == "BG":
		node.process_mode = Node.PROCESS_MODE_DISABLED
		if node is CanvasItem:
			node.visible = false

# ── Управление ──────────────────────────────────────────────────────────────

func _tap(action: String, hold := 0.05) -> void:
	Input.action_press(action)
	_release[action] = t + hold
	if action == "atack":
		p.note_press()   # настоящих клавиш у бота нет

func _walk(dir: int, run := true) -> void:
	for a in ["left", "right"]:
		var want: bool = (a == "left" and dir < 0) or (a == "right" and dir > 0)
		if want:
			Input.action_press(a)
		else:
			Input.action_release(a)
	if run and dir != 0:
		Input.action_press("run")
	else:
		Input.action_release("run")

func _go(x: float, tolerance := 12.0) -> bool:
	var dx := x - p.global_position.x
	if absf(dx) <= tolerance:
		_walk(0)
		return true
	_walk(1 if dx > 0 else -1, absf(dx) > 40.0)
	return false

func _face(dir: int) -> bool:
	var now := -1 if p.anim.flip_h else 1
	if now == dir:
		return true
	_walk(dir, false)
	return false

# ── Что видно ───────────────────────────────────────────────────────────────

func _dx(node: Node2D) -> float:
	return node.global_position.x - p.global_position.x

func _skeletons(radius := SCREEN) -> Array:
	return get_tree().get_nodes_in_group("skeletons").filter(func(k): return k.alive and absf(_dx(k)) <= radius)

func _mushrooms(radius := SCREEN) -> Array:
	return g.get_node("Mobs").get_children().filter(func(m):
		return m.name.begins_with("Mushroom") and m.state not in [m.State.DEATH, m.State.GROW, m.State.HIDE] and absf(_dx(m)) <= radius)

func _king() -> Node2D:
	if is_instance_valid(g.king) and g.king.alive and absf(_dx(g.king)) <= SCREEN:
		return g.king
	return null

func _nearest(list: Array) -> Node2D:
	var best: Node2D = null
	for n in list:
		if best == null or absf(_dx(n)) < absf(_dx(best)):
			best = n
	return best

func _shop_x() -> float:
	return shop.global_position.x

# Сколько секунд до начала ночной волны (сильный игрок чувствует цикл дня)
func _to_siege() -> float:
	var phases: int = (g.NIGHT - g.state + 4) % 4
	return g.timer.time_left + phases * g.morning_time

func _siege_on() -> bool:
	return g._siege_remaining > 0

# ── Решения ─────────────────────────────────────────────────────────────────

func _choose_goal() -> void:
	_watch -= me["reaction"]
	if _watch <= 0.0:
		_watch = me["watch"] * rng.randf_range(0.7, 1.3)
		_shop_seen = float(shop.health) / shop.max_value_health
		_night_known = _siege_on()
	var hp: float = float(p.health) / p.max_health
	var boss_alive: bool = g.boss_state in [g.Boss.ALIVE, g.Boss.LAST_STAND]
	boss_alive = boss_alive or _yaga() != null
	var danger: bool = _night_known or _to_siege() < me["early"] or _shop_seen < me["worry"] or boss_alive
	if danger:
		goal = "guard"
		return
	if hp < 0.4 and p.lives <= 2:
		goal = "heal"
		return
	if goal == "raid" and is_instance_valid(_raid_house) and not _raid_house.is_destroyed and hp > 0.3:
		return
	if _may_raid() and hp >= me["raid_hp"] and (p.lives >= 2) and t > 25.0:
		# Идти к дому, только если до волны есть время дойти и поработать
		var houses := get_tree().get_nodes_in_group("monster_houses").filter(func(h): return not h.is_destroyed and not h.dormant)
		houses.sort_custom(func(a, b): return a.home_hearth < b.home_hearth)
		if not houses.is_empty():
			var trip := absf(_dx(houses[0])) / 200.0
			if _to_siege() > me["early"] + trip * 2.0 + 15.0 or me["early"] == 0.0:
				_raid_house = houses[0]
				goal = "raid"
				return
	goal = "farm"

# Домосед ждёт пару дней после находки, ломатель идёт сразу
func _may_raid() -> bool:
	if cfg["plan"] == "full":
		return true
	if cfg["plan"] != "home":
		return false
	if _house_seen == 0 and get_tree().get_nodes_in_group("monster_houses").any(func(h): return not h.is_destroyed and not h.dormant):
		_house_seen = g.current_day
	return _house_seen > 0 and g.current_day >= _house_seen + 2 and p.lives >= 3

func _act() -> void:
	var foe := _pick_foe()
	if _try_laser() or _try_lightning() or _try_trade(foe):
		return
	if _yaga() and (foe == null or absf(_dx(foe)) > 130.0):
		_fight_yaga(_yaga())
		return
	if foe:
		_fight(foe)
		return
	if _want_whistle():
		return
	for kikimora in get_tree().get_nodes_in_group("kikimoras"):
		if absf(_dx(kikimora)) < 90.0:
			if _face(1 if _dx(kikimora) > 0 else -1) and p.atack_cooldown:
				_swing()
			return
	var loot := _pick_loot()
	if loot:
		_go(loot.global_position.x, 6.0)
		return
	match goal:
		"raid":
			_raid()
		"farm":
			# Гриб рядом с лавкой — золото, алмазы и звёзды
			var m := _nearest(_mushrooms(1400.0))
			var coin := _nearest(get_tree().get_nodes_in_group("loot")) if cfg.has("swamp") else null   # монеты на гати
			if coin and _to_siege() > me["early"] + 25.0 + absf(coin.global_position.x) / 150.0:
				_go(coin.global_position.x, 6.0)
				return
			if m and float(p.health) / p.max_health > 0.55 and absf(m.global_position.x - _shop_x()) < 1400.0:
				_go(m.global_position.x, 50.0)
			else:
				_go(_shop_x(), 60.0)
		_:
			_go(_shop_x() + 60.0, 70.0)

func _pick_foe() -> Node2D:
	var king := _king()
	var list := _skeletons(SCREEN if goal != "raid" else 170.0)
	if goal == "guard" or goal == "heal":
		# Далеко от лавки не убегаем: сначала те, кто ближе к ней
		list = list.filter(func(k): return absf(k.global_position.x - _shop_x()) < 750.0 or absf(_dx(k)) < 140.0)
	var foe := _nearest(list)
	if king and (foe == null or absf(_dx(king)) < absf(_dx(foe)) + 40.0):
		foe = king
	# Гриб вплотную опаснее далёкого скелета
	var close := 130.0 if goal in ["guard", "raid", "heal"] else 420.0
	if float(p.health) / p.max_health < (0.45 if me["miss"] < 0.1 else 0.25):
		close = 95.0  # мало здоровья — на гриба не лезем
	var mushroom := _nearest(_mushrooms(close))
	if mushroom and (foe == null or absf(_dx(mushroom)) < absf(_dx(foe))):
		foe = mushroom
	return foe

func _pick_loot() -> Node2D:
	var best: Node2D = null
	for n in g.get_node("Mobs").get_children() + g.get_node("House").get_children():
		if (n is Gold or n is Diamond or n is Heart) and n.modulate.a > 0.95 and absf(_dx(n)) < me["loot"]:
			if best == null or absf(_dx(n)) < absf(_dx(best)):
				best = n
	return best

# ── Баба-яга ────────────────────────────────────────────────────────────────

func _yaga() -> Node2D:
	if "yaga" in g and is_instance_valid(g.yaga) and g.yaga.alive and not g.yaga.prank:
		return g.yaga
	return null

# Подобрать свисток; окреп — свистнуть у лавки утром. Домосед ждёт, пока она прилетит сама
func _want_whistle() -> bool:
	if not "has_whistle" in g or not g._calm() or _to_siege() < 60.0:
		return false
	if not g.has_whistle and is_instance_valid(g._whistle_loot):
		_go(g._whistle_loot.global_position.x, 5.0)
		return true
	if g.has_whistle and cfg["plan"] == "full" and g.yaga_state == g.YagaState.AWAY and not g._yaga_called and g._whistle_rest <= 0.0 \
			and p.lives >= 3 and float(p.health) / p.max_health > 0.8:
		if _go(_shop_x() + 60.0, 70.0):
			g.blow_whistle()
		return true
	return false

# В ступе — шары летят к ней сами, палкой бьёт, когда она повисла низко. Пешком — как обычного врага
func _fight_yaga(yaga: Node2D) -> void:
	var dx := _dx(yaga)
	var dir := 1 if dx > 0 else -1
	var dist := absf(dx)
	if not p.atack_cooldown or p.state != p.MOVE:
		return
	var low: bool = not yaga.look.in_mortar or yaga.move == yaga.Move.LOW
	if low and dist < 72.0:
		if _face(dir):
			_walk(0)
			_swing()
		return
	if p.balls_to_throw() > 0 and dist > 60.0 and dist < 420.0 and yaga.move in [yaga.Move.HOVER, yaga.Move.LOW, yaga.Move.WALK, yaga.Move.CALL, yaga.Move.WHISTLE] and rng.randf() < 0.5:
		if _face(dir):
			_walk(0)
			_tap("super_atack")
			s["balls"] += 1
			_lock = t + 1.2
		return
	if low:
		_walk(dir, dist > 160.0)
	else:   # от склянок спасаются ногами: туда-сюда возле лавки
		_go(_shop_x() + 240.0 * (1.0 if fmod(t, 5.0) < 2.5 else -1.0), 20.0)

func _is_king(foe: Node2D) -> bool:
	return foe.is_in_group("bosses")

func _fight(foe: Node2D) -> void:
	var dx := _dx(foe)
	var dir := 1 if dx > 0 else -1
	var dist := absf(dx)
	var skeleton := foe.is_in_group("skeletons")
	if not p.atack_cooldown:
		# Меч ещё не готов: держим дистанцию удара, от скелета чуть отходим
		if skeleton and dist < 90.0 and me["guard"] > 0.6:
			_walk(-dir, false)
		elif not skeleton and dist > 95.0:
			_walk(dir, false)
		else:
			_walk(0)
		return
	if me["slide"] and skeleton and dist < 150.0 and p.state == p.MOVE:
		_walk(dir, true)
		if dist < 130.0 and absf(p.velocity.x) > 150.0:
			_tap("block")
			s["slides"] += 1
			_lock = t + 0.75
		return
	# Магический шар: по боссу, по грибу или когда скелеты идут кучей
	if p.balls_to_throw() > 0 and not (me.has("throws") and skeleton and not _siege_on()) and dist > 90.0 and dist < 330.0 and (not skeleton or me.has("throws") or _in_line(dir) >= 2):
		if rng.randf() < me.get("throws", me["magic"] * 0.15):
			if _face(dir):
				_walk(0)
				_tap("super_atack")
				s["balls"] += 1
				_lock = t + 1.3
			return
	# Насколько враг приблизится, пока меч опускается
	var closing: float = -foe.velocity.x * dir * FIRST_HIT
	if t > _miss_until or dist < 50.0:
		_miss_now = 0.0
	var reach := SWORD_REACH + (14.0 if _is_king(foe) else 0.0)
	var start := reach + clampf(closing, -20.0, 45.0) + _miss_now
	if dist <= start:
		if _face(dir):
			_walk(0)
			_swing()
		return
	# К идущему навстречу скелету незачем бежать: ждём его на расстоянии удара
	if skeleton and closing > 8.0 and dist < 260.0:
		_face(dir)
		if (-1 if p.anim.flip_h else 1) == dir:
			_walk(0)
		return
	_walk(dir, dist > 160.0)

func _in_line(dir: int) -> int:
	return _skeletons(420.0).filter(func(k): return signf(_dx(k)) == dir).size()

func _swing() -> void:
	_tap("atack", 0.03)
	s["swings"] += 1
	# Ошибка для следующего замаха: поспешил или опоздал
	_miss_now = rng.randfn(0.0, me["jitter"] * 110.0)
	if rng.randf() < me["miss"]:
		_miss_now += 55.0 if rng.randf() < 0.5 else -30.0
	_miss_until = t + 2.0
	_lock = t + 0.1

# Продолжение серии: второе и третье нажатия через привычную паузу. Рука дрожит, иногда мимо ловушки
func _continue_combo() -> void:
	if not (p.state in [p.ATTACK, p.ATTACK1]):
		_combo_strike = 0
		return
	_lock = maxf(_lock, t + 0.05)
	if p.waits != _combo_strike:
		_combo_strike = p.waits
		_combo_at = Hand.USUAL + rng.randfn(0.0, HAND_SHAKE + me["jitter"] * 0.3)
	if p.waits == 0 or p.since_press() < _combo_at or _release.has("atack") or Input.is_action_pressed("atack"):
		return
	var dir := -1 if p.anim.flip_h else 1
	# Бить дальше есть смысл, только если враг ещё в пределах меча (гриба отбрасывает)
	var anyone := func(n): return _dx(n) * dir > -10.0 and absf(_dx(n)) < 78.0 + (25.0 if me["miss"] > 0.1 else 0.0)
	var targets: Array = _skeletons(100.0) + _mushrooms(100.0)
	if _king():
		targets.append(_king())
	if _yaga():
		targets.append(_yaga())
	if targets.any(anyone) or (goal == "raid" and _at_tree()):
		_tap("atack", 0.03)
		s["swings"] += 1

# Щит: заметил замах — закрылся. Решение по каждому замаху принимается один раз
func _defend() -> void:
	if _block_to > 0.0 and t >= _block_to:
		Input.action_release("block")
		_block_to = -1.0
	if _block_to > 0.0:
		if t >= _block_from and p.state == p.MOVE:
			_walk(0)
			if not Input.is_action_pressed("block") and absf(p.velocity.x) < 1.0:
				Input.action_press("block")
				s["blocks"] += 1
		return
	var king := _king()
	if king and king.state == king.State.ATTACK and king._state_time < 0.1 and absf(_dx(king)) < 150.0:
		_judge("king%d" % int(t * 2.0), 0.5, 0.2)
	if king and king.state == king.State.STOMP and king._state_time < 0.1 and absf(_dx(king)) < king.stomp_radius:
		_judge("stomp%d" % int(t), king.STOMP_TIME, 0.2)
	if king is LimpingKing and king.move == king.Move.SWING and king._move_time < 0.1 and absf(_dx(king)) < 175.0:
		_judge("lame%d" % int(t * 2.0), LimpingKingRig.STRIKE - king._swing_from, 0.2)
	var yaga := _yaga()
	if yaga and yaga.move == yaga.Move.WHACK and yaga._time < 0.1 and absf(_dx(yaga)) < 150.0:
		_judge("whack%d" % int(t * 2.0), YagaRig.WHACK, 0.2)
	elif yaga and yaga.move == yaga.Move.DIVE and absf(_dx(yaga)) < 380.0:
		_judge("dive%d" % int(t / 3.0), maxf(absf(_dx(yaga)) - 90.0, 0.0) / yaga.DIVE_SPEED, 0.35)
	for m in _mushrooms(75.0):
		if m.state == m.State.ATTACK and m.animation.current_animation_position < 0.3:
			_judge("m%s%d" % [m.name, int(t)], 0.7 - m.animation.current_animation_position, 0.15)
	# Скелет вот-вот врежется, а ударить уже не успеть: на щите он разобьётся
	if p.state == p.MOVE:
		for k in _skeletons(75.0):
			var speed: float = -k.velocity.x * signf(_dx(k))
			if speed > 5.0 and (absf(_dx(k)) < 48.0 or not p.atack_cooldown):
				_judge("s%d" % k.get_instance_id(), maxf(absf(_dx(k)) - 31.0, 0.0) / speed, 0.15)
	for bomb in g.get_node("House").get_children():
		if bomb is CharacterBody2D and bomb.has_method("_explode") and bomb.sprite_on_off.visible \
				and absf(_dx(bomb)) < 110.0 and absf(bomb.global_position.y - p.global_position.y) < 170.0:
			_judge("b%d" % bomb.get_instance_id(), 0.2, 0.9)

# Гриб раздувается — сейчас выпустит газ. Заметил — отбежал за круг; решение одно на каждый раз
func _flee_gas() -> bool:
	if p.state != p.MOVE:
		return false
	for m in _mushrooms(200.0):
		if m.state != m.State.GAS or m._gassed:
			_gas_seen.erase(m)
			continue
		if not _gas_seen.has(m):
			_gas_seen[m] = rng.randf() <= me["guard"]
		if _gas_seen[m] and m._state_time >= me["reaction"] and absf(_dx(m)) < m.gas_radius + 25.0:
			_walk(-1 if _dx(m) > 0 else 1)
			return true
	return false

func _judge(key: String, hit_in: float, hold: float) -> void:
	if _judged.has(key):
		return
	_judged[key] = true
	if rng.randf() > me["guard"]:
		return
	var from: float = maxf(hit_in - 0.2, 0.0)
	_block_from = t + maxf(me["reaction"] * rng.randf_range(0.8, 1.3), from)
	_block_to = t + hit_in + hold
	if _block_from > t + hit_in:
		_block_to = -1.0  # не успел

# ── Дом монстров ────────────────────────────────────────────────────────────

func _tree_x() -> float:
	return _raid_house.global_position.x + _raid_house.heart_at.x

func _at_tree() -> bool:
	return is_instance_valid(_raid_house) and absf(_tree_x() - p.global_position.x) < 70.0

func _raid() -> void:
	if not is_instance_valid(_raid_house) or _raid_house.is_destroyed:
		goal = "farm"
		return
	var side := -1.0 if p.global_position.x < _tree_x() else 1.0
	if not _go(_tree_x() + side * 34.0, 12.0):
		return
	if _face(int(-side)) and p.atack_cooldown and p.state == p.MOVE:
		_walk(0)
		_swing()

# ── Лазер и торговля ────────────────────────────────────────────────────────

func _try_laser() -> bool:
	if not p.laser_unlocked or not p._has_laser_charge() or hud.skill_count < p.laser_cost:
		return false
	if absf(_dx(shop)) > p.laser_radius - 40.0 or p.state != p.MOVE or not p.atack_cooldown:
		return false
	var seen := _skeletons().filter(func(k): return absf(k.global_position.x - _shop_x()) < p.laser_radius).size()
	if seen < 4 and not (_king() and absf(_king().global_position.x - _shop_x()) < p.laser_radius):
		return false
	if rng.randf() > me["magic"] * 0.1:
		return false
	_walk(0)
	_tap("laser")
	s["lasers"] += 1
	_lock = t + 1.3
	return true

# Молния: рядом хотя бы двое — или один, а шаров нет
func _try_lightning() -> bool:
	if not (me.has("throws") or me.has("bolts")) or p.lightning_charge() < 1.0 or p.state != p.MOVE or not p.atack_cooldown:
		return false
	var near: int = _skeletons(p.lightning_reach * 1.2).size()
	if near < 1 or (near < 2 and hud.diamond_count > 0) or rng.randf() > 0.4:
		return false
	_walk(0)
	_tap("lightning")
	s["bolts"] = s.get("bolts", 0) + 1
	_lock = t + 1.0
	return true

# Ночью с бездонным кошельком: алмазы, починка, заряд лазера и жизнь
func _night_trade(foe: Node2D) -> bool:
	if t < _next_trade or not g._near_shop or (foe and absf(_dx(foe)) < 140.0):
		return false
	var broken: bool = float(shop.health) / shop.max_value_health < 0.7
	if hud.diamond_count > 2 and not broken:
		return false
	_next_trade = t + 3.0
	g.open_trade()
	var screen: TradeScreen = g.get_children().filter(func(c): return c is TradeScreen).back()
	var many := {"repair": 4 if broken else 0, "life": 1 if p.lives <= 2 else 0, "charge": 1 if p.laser_unlocked and p.laser_spare == 0 else 0, "diamond": 10 - hud.diamond_count}
	for id in many:
		for i in many[id]:
			var before := [hud.gold_count, hud.bones_bank_count, hud.red_count]
			screen.buy(id)
			if before != [hud.gold_count, hud.bones_bank_count, hud.red_count]:
				s["buys"][id] = s["buys"].get(id, 0) + 1
				if id == "diamond" and _income.has(str(g.current_day)):
					_income[str(g.current_day)]["for_diamonds"] += before[0] - hud.gold_count
	screen.close()
	return true

func _try_trade(foe: Node2D) -> bool:
	if cfg.has("night"):
		return _night_trade(foe)
	if t < _next_trade or not g._near_shop or (foe and absf(_dx(foe)) < 300.0):
		return false
	_next_trade = t + (25.0 if me["shopping"] >= 1.0 else 60.0)
	if rng.randf() > me["shopping"]:
		return false
	var order := ["sword", "vitality", "walls", "slide", "basket", "reach", "magnet", "life", "charge", "diamond"]
	if me["shopping"] < 1.0:
		order.shuffle()
	if me.has("throws"):
		order = ["diamond", "basket", "sword", "reach", "vitality", "walls", "slide", "magnet", "life", "charge", "diamond"]
	if float(shop.health) / shop.max_value_health < 0.6:
		order.push_front("repair")
	if g.get("treat"):
		order.insert(order.find("walls") + 1, "feed")   # на болоте: гриб для лавки
	g.open_trade()
	var screen: TradeScreen = null
	for c in g.get_children():
		if c is TradeScreen:
			screen = c
	var stock := 5   # столько алмазов берёт сразу; прокачал, что смог, — и на сдачу до десятка
	for id in order:
		if id != "diamond": stock = 10
		for i in 10:
			var before := [hud.gold_count, hud.bones_bank_count, hud.red_count]
			if id == "diamond" and (hud.diamond_count >= stock if me.has("throws") else hud.gold_count < 40 or hud.diamond_count >= 6):
				break
			screen.buy(id)
			if before == [hud.gold_count, hud.bones_bank_count, hud.red_count]:
				break
			s["buys"][id] = s["buys"].get(id, 0) + 1
			if id == "diamond" and _income.has(str(g.current_day)):
				_income[str(g.current_day)]["for_diamonds"] += before[0] - hud.gold_count
	screen.close()
	return true

# Сколько заработано и потрачено за каждый день
func _count_income() -> void:
	var now := {"gold": hud.gold_count, "bones": hud.bones_bank_count, "diamond": hud.diamond_count, "red": hud.red_count, "kills": hud.killed_count}
	if _purse.is_empty():
		_purse = now
	var day := str(g.current_day)
	if not _income.has(day):
		_income[day] = {"gold": 0, "bones": 0, "diamond": 0, "red": 0, "kills": 0, "spent_gold": 0, "spent_bones": 0, "for_diamonds": 0}
	for kind in now:
		var gain: int = now[kind] - _purse[kind]
		if gain > 0:
			_income[day][kind] += gain
		elif gain < 0 and kind in ["gold", "bones"]:
			_income[day]["spent_" + kind] -= gain
	_purse = now
	s["income"] = _income

# ── Статистика ──────────────────────────────────────────────────────────────

func _event(text: String) -> void:
	s["events"].append([snappedf(t, 0.1), text])

# Бомба, которая взорвалась в этом кадре; прежние помечает _mark_blasts
func _fresh_blast() -> bool:
	return _blown().any(func(b): return not b.has_meta("old"))

func _blown() -> Array:
	return g.get_node("House").get_children().filter(func(b): return b.has_method("_release_spiders") and not b.sprite_on_off.visible)

func _note_hero_damage() -> void:
	var now: int = p.health
	var lost := _hp_last - now
	if p.lives < _lives_last:
		lost += p.max_health * (_lives_last - p.lives)
		s["lives_lost"] += _lives_last - p.lives
		_event("потеряна жизнь, осталось %d" % p.lives)
	_hp_last = now
	_lives_last = p.lives
	if lost <= 0:
		return
	if cfg.get("trace", "") == "hits":
		print("HIT -%d" % lost)
		for line in _trail:
			print("   ", line)
		_trail.clear()
	var by := "skeleton"
	var king := _king()
	if lost == 1:
		by = "spider"
	elif king and king.state in [king.State.ATTACK, king.State.STOMP] and absf(_dx(king)) < 190.0 and lost in [king.damage, king.damage / 5, king.stomp_damage, king.stomp_damage / 5]:
		by = "king"
	elif _fresh_blast():
		by = "bomb"
	elif _mushrooms(90.0).any(func(m): return lost in [roundi(m.damage * Global.difficulty), roundi(m.damage * Global.difficulty) / 5]):
		by = "mushroom"
	s["hero_damage"][by] = s["hero_damage"].get(by, 0) + lost
	_minute["hero"] = _minute.get("hero", 0) + lost

func _on_shop_health(value: int) -> void:
	if value < _shop_last:
		_minute["shop_damage"] = _minute.get("shop_damage", 0) + _shop_last - value
		if not _night.is_empty():
			_night["shop_damage"] += _shop_last - value
	_shop_last = value

func _new_minute() -> void:
	if not _minute.is_empty():
		_minute["shop"] = shop.health
		_minute["lives"] = p.lives
		_minute["hp"] = p.health
		_minute["busy"] = snappedf(_minute["busy"], 0.1)
		_minute["goal"] = goal
		s["minutes"].append(_minute)
	_minute = {"max_on_screen": 0, "max_alive": 0, "busy": 0.0, "at_shop": 0}

func _track(delta: float) -> void:
	# счётчики по кадрам: сколько врагов в кадре и сколько времени есть чем заняться
	var on_screen := _skeletons().size()
	var alive := get_tree().get_nodes_in_group("skeletons").filter(func(k): return k.alive)
	var at_shop := alive.filter(func(k): return absf(k.global_position.x - _shop_x()) < 420.0).size()
	_minute["max_on_screen"] = maxi(_minute["max_on_screen"], on_screen)
	_minute["max_alive"] = maxi(_minute["max_alive"], alive.size())
	_minute["at_shop"] = maxi(_minute["at_shop"], at_shop)
	if on_screen > 0 or not _mushrooms().is_empty() or _king() or (goal == "raid" and _at_tree()):
		_minute["busy"] += delta
	if s["minutes"].size() < int(t / 60.0):
		_new_minute()
	# ночь: от начала волны до последнего убитого
	if _night.is_empty() and _siege_on():
		_night = {"n": g._siege_night, "start": snappedf(t, 0.1), "size": g._siege_remaining, "shop_start": shop.health,
			"shop_max": shop.max_value_health, "shop_min": shop.health, "shop_damage": 0, "peak": 0, "peak_shop": 0, "first_contact": -1.0}
	elif not _night.is_empty():
		_night["shop_min"] = mini(_night["shop_min"], shop.health)
		_night["peak"] = maxi(_night["peak"], on_screen)
		_night["peak_shop"] = maxi(_night["peak_shop"], at_shop)
		if _night["first_contact"] < 0.0 and on_screen > 0 and alive.any(func(k): return k.speed > 90 and absf(_dx(k)) < SCREEN):
			_night["first_contact"] = snappedf(t - _night["start"], 0.1)
		if not _siege_on():
			_night["cleared"] = snappedf(t - _night["start"], 0.1)
			s["nights"].append(_night)
			_night = {}
	if is_instance_valid(g.king) and not s.has("king_at"):
		s["king_at"] = snappedf(t, 0.1)
		_event("вышел Король")

func _finish(result: String) -> void:
	done = true
	for a in ACTIONS:
		Input.action_release(a)
	if not _night.is_empty():
		s["nights"].append(_night)  # ночь не отбита
	s.merge({"profile": cfg["profile"], "plan": cfg["plan"], "cfg": cfg, "seed": int(cfg["seed"]), "result": result, "time": snappedf(t, 0.1),
		"day": g.day_count, "shop": shop.health, "shop_max": shop.max_value_health, "lives": p.lives, "upgrades": g.upgrades, "gold": hud.gold_count,
		"bones": hud.bones_bank_count, "stars": hud.skill_count, "red": hud.red_count, "diamonds": hud.diamond_count})
	if is_instance_valid(g.king):
		s["king_hp"] = g.king.health
	for h in get_tree().get_nodes_in_group("monster_houses"):
		s["hp_" + h.name] = h.current_health
	s["boss"] = g.boss_state
	s["broken"] = rules.broken
	print("RESULT " + JSON.stringify(s))
	get_tree().quit()

# Покадровый журнал для отладки бота: trace=200-230
func _trace() -> void:
	var range_: PackedStringArray = str(cfg["trace"]).split("-")
	var hits: bool = cfg["trace"] == "hits"
	if Engine.get_physics_frames() % (12 if hits else 9) != 0 or (not hits and (t < float(range_[0]) or t > float(range_[1]))):
		return
	var foes := []
	for k in _skeletons(400.0):
		foes.append("%d%s%d" % [_dx(k), ">" if k.velocity.x > 0 else ("<" if k.velocity.x < 0 else "="), k.health])
	for m in _mushrooms(400.0):
		foes.append("M%d:%s:%d" % [_dx(m), m.State.keys()[m.state], m.get_node("Mob_health").health])
	_trail.append("%.2f %s x=%d v=%d st=%d %s %.2f face=%s cd=%s hp=%d L%d  %s" % [t, goal, p.global_position.x, p.velocity.x, p.state, p.animation.current_animation,
		p.animation.current_animation_position if p.animation.is_playing() else -1.0, "<" if p.anim.flip_h else ">", p.atack_cooldown, p.health, p.lives, " ".join(foes)])
	if hits:
		_trail = _trail.slice(-7)
	else:
		print(_trail.pop_back())
