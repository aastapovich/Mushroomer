extends Node
## «Обезьянка»: жмёт всё подряд в самый неудобный момент — ищет баги, а не победу.
## Каждая новая игра начинается со случайного дня, дни короткие, дома и Король слабее,
## поэтому за несколько минут она успевает побывать во всех главах.
## Правила проверяет rules.gd, а здесь — ещё и «сохранил — загрузил — всё на месте».

const TAPS := ["atack", "atack", "atack", "block", "super_atack", "laser"]
const GOODS := ["sword", "vitality", "walls", "magnet", "slide", "repair", "diamond", "charge", "life", "basket"]

var cfg := {}
var rules: Node
var rng := RandomNumberGenerator.new()
var t := 0.0
var g: Node
var _release := {}
var _next := 0.0
var _log := []
var _saved := {}              # файл сохранения -> что было в тот момент
var _prepare := false
var _raze_at := -1.0          # когда логово падёт само, чтобы обезьянка чаще встречала Короля
var stats := {"games": 0, "deaths": 0, "defeats": 0, "saves": 0, "auto": 0, "loads": 0, "trades": 0, "pauses": 0, "kings": 0, "hordes": 0, "endings": 0, "farewells": 0, "actions": 0, "days": {}}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100
	seed(int(cfg["seed"]))
	rng.seed = int(cfg["seed"]) * 7919
	rules.note = func() -> String: return " ".join(_log)
	get_tree().node_added.connect(_on_node_added)
	Global.level = rng.randi_range(0, 2)
	get_tree().change_scene_to_file("res://game.tscn")

# Срабатывает до _ready игры: самое время подменить настройки
func _on_node_added(node: Node) -> void:
	if node is SkeletonKing:
		# Половина Королей падает от первого удара: иначе до последнего боя почти не доходит
		node.king_health = rng.randi_range(100, 700) if rng.randf() < 0.5 else 5
		stats["kings"] += 1
	elif node is KingHorde:
		stats["hordes"] += 1
	if node.get_parent() != get_tree().root or node.scene_file_path != "res://game.tscn":
		return
	g = node
	stats["games"] += 1
	g.morning_time = rng.randf_range(6.0, 20.0)
	g.night_time = g.morning_time * 1.5
	g.wave_pause = rng.randf_range(0.5, 5.0)
	g.start_day = 1 if Global.load_on_start else [1, 1, 3, 4, 6, 7, 7, 7, 9].pick_random()  # день сохранения важнее
	g.current_day = g.start_day
	g._update_difficulty()
	for house in [g.get_node("House/MonsterHouse"), g.get_node("House/MonsterHouse2")]:
		house.home_hearth = 150
	_prepare = not Global.load_on_start
	g.ready.connect(_on_game_ready, CONNECT_ONE_SHOT)

func _on_game_ready() -> void:
	rules.watch(g)
	g.get_node("Manager").saved.connect(func(path):
		_saved[path] = _snapshot()
		stats["auto" if path != Saves.MANUAL else "saves"] += 1)
	if not _prepare:
		_compare_save.call_deferred()   # сразу после _load_game из manager.gd, пока ничего не изменилось
		return
	var p = Signals.player
	p.position.x = [0.0, 300.0, -4950.0, 4250.0, -5500.0, 5500.0].pick_random()
	Signals.gold_changed.emit(rng.randi_range(0, 300))
	Signals.diamond_changed.emit(rng.randi_range(0, 8))
	Signals.red_changed.emit(rng.randi_range(0, 5))
	g.get_node("UI/HUD").load_state({"gold": rng.randi_range(0, 300), "diamond": rng.randi_range(0, 8), "bones_bank": rng.randi_range(0, 400),
		"skill": rng.randi_range(0, 40), "red": rng.randi_range(0, 5)})
	g.set_upgrades({"sword": rng.randi_range(0, 5), "vitality": rng.randi_range(0, 5), "walls": rng.randi_range(0, 5), "magnet": rng.randi_range(0, 5), "slide": rng.randi_range(0, 5), "basket": rng.randi_range(0, 5), "reach": rng.randi_range(0, 5)})
	p.health = p.max_health
	Signals.player_health_changed.emit(p.health)
	if rng.randf() < 0.5:
		p.unlock_laser()
	if rng.randf() < 0.3:
		Signals.shop.health = rng.randi_range(20, 200)
	_raze_at = t + rng.randf_range(3.0, 15.0) if g.start_day >= 7 and rng.randf() < 0.6 else -1.0

func _physics_process(delta: float) -> void:
	t += delta
	if t >= float(cfg["minutes"]) * 60.0:
		_finish()
		return
	for a in _release.keys():
		if t >= _release[a]:
			Input.action_release(a)
			_release.erase(a)
	if _raze_at > 0.0 and t >= _raze_at and is_instance_valid(g) and not get_tree().paused:
		_raze_at = -1.0
		var lair := g.get_node_or_null("House/MonsterHouse2")
		if lair:
			_do("логово пало", lair.take_damage.bind(9999))
	_next -= delta
	if _next > 0.0:
		return
	_next = rng.randf_range(0.02, 0.35)
	stats["actions"] += 1
	var scene := get_tree().current_scene
	if scene == null:
		return
	if scene.scene_file_path != "res://game.tscn":
		if _poke_load(scene):
			return
		if Saves.any() and rng.randf() < 0.3:
			_do("меню: Загрузить", scene.get_node("CanvasLayer/Load").pressed.emit)
			return
		var levels := scene.get_children().filter(func(n): return n is LevelScreen and not n.is_queued_for_deletion())
		if levels.is_empty():
			_do("меню: Игра", scene._on_start_pressed)
			return
		var button: Button = levels[0].find_children("*", "Button", true, false).pick_random()
		if not button.text.begins_with("Назад"):
			stats["deaths"] += 1
		_do("сложность: " + button.text, button.pressed.emit)
		return
	if not is_instance_valid(g) or not g.is_node_ready():
		return
	stats["days"][g.current_day] = stats["days"].get(g.current_day, 0) + 1
	var screen := _screen()
	if screen:
		_poke_screen(screen)
	elif g.pause_menu.visible:
		_poke_pause()
	else:
		_play()

func _screen() -> Node:
	for child in g.get_children():
		if (child is StoryScreen or child is TradeScreen or child is DefeatScreen) and not child.is_queued_for_deletion():
			return child
	return null

func _do(what: String, action: Callable) -> void:
	_log.append("%.1f:%s" % [t, what])
	_log = _log.slice(-10)
	action.call()

func _key(action: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)

func _hold(action: String, time: float) -> void:
	Input.action_press(action)
	_release[action] = t + time

func _play() -> void:
	var roll := rng.randf()
	if roll < 0.03:
		_do("Esc", _key.bind("ui_cancel"))
		stats["pauses"] += 1
	elif roll < 0.1:
		_do("F", _key.bind("trade"))
	elif roll < 0.45:
		var side: String = ["left", "right"].pick_random()
		if is_instance_valid(g.king) and rng.randf() < 0.5:   # к Королю тянет чаще
			side = "right" if g.king.position.x > Signals.player.position.x else "left"
		Input.action_release("right" if side == "left" else "left")
		_do(side, _hold.bind(side, rng.randf_range(0.05, 2.5)))
	elif roll < 0.55:
		_do("run", _hold.bind("run", rng.randf_range(0.1, 3.0)))
	else:
		var action: String = TAPS.pick_random()
		_do(action, _hold.bind(action, rng.randf_range(0.02, 1.2 if action == "block" else 0.2)))

func _poke_screen(screen: Node) -> void:
	if rng.randf() < 0.15:
		_do("Esc в окне", _key.bind("ui_cancel"))
	elif rng.randf() < 0.1:
		_do("F в окне", _key.bind("trade"))
	elif screen is TradeScreen:
		if rng.randf() < 0.2:
			_do("закрыть лавку", screen.close)
			stats["trades"] += 1
		elif rng.randf() < 0.3:
			_do("вкладка", _key.bind(["left", "right"].pick_random()))
		else:
			var id: String = GOODS.pick_random()
			_do("купить " + id, screen.buy.bind(id))
	elif screen is StoryScreen:
		if screen.pages == Story.ENDING:
			stats["endings"] += 1
			if screen._choices and rng.randf() < 0.4:   # проводить лавку: финальная сценка и главное меню
				stats["farewells"] += 1
				_do("проводить лавку", screen._choices[0].pressed.emit)
				return
		_do("дальше", screen.next)
	elif _poke_load(screen):
		return
	elif rng.randf() < 0.3:   # поражение: любая из кнопок
		var buttons := screen.find_children("*", "Button", true, false)
		var button: Button = buttons.pick_random()
		stats["defeats"] += 1
		_raze_at = -1.0
		_do(button.text, button.pressed.emit)

func _poke_settings(screen: SettingsScreen) -> void:
	if rng.randf() < 0.3:
		_do("Esc в настройках", _key.bind("ui_cancel"))
	elif rng.randf() < 0.2:
		_do("закрыть настройки", screen.close)
	else:
		var sliders := screen.find_children("*", "HSlider", true, false)
		_do("ползунок", sliders.pick_random().set_value.bind(rng.randi_range(0, 10)))

func _poke_pause() -> void:
	for child in g.pause_menu.get_children():
		if child is SettingsScreen and not child.is_queued_for_deletion():
			_poke_settings(child)
			return
	if _poke_load(g.pause_menu):
		return
	var manager := g.get_node("Manager")
	var roll := rng.randf()
	if roll < 0.3:
		_do("сохранить", manager.save_button.pressed.emit)
	elif roll < 0.5:
		_do("загрузить", manager.open_button.pressed.emit)
	elif roll < 0.53:
		_do("в меню", g.pause_menu.menu_pressed.emit)
	elif roll < 0.6:
		_do("F на паузе", _key.bind("trade"))
	elif roll < 0.7:
		_do("настройки", g.pause_menu._on_settings_button_pressed)
	else:
		_do("продолжить", g.pause_menu.resume_pressed.emit)

# Список сохранений открыт поверх parent: выбираем любое или закрываем
func _poke_load(parent: Node) -> bool:
	for child in parent.get_children():
		if child is LoadScreen and not child.is_queued_for_deletion():
			var button: Button = child.find_children("*", "Button", true, false).pick_random()
			if button.text.begins_with("День"):
				stats["loads"] += 1
				_raze_at = -1.0
			if rng.randf() < 0.2:
				_do("Esc в списке", _key.bind("ui_cancel"))
			else:
				_do(button.text, button.pressed.emit)
			return true
	return false

# ── Сохранил — загрузил ─────────────────────────────────────────────────────

func _snapshot() -> Dictionary:
	var hud := g.get_node("UI/HUD")
	var p = Signals.player
	return {"золото": hud.gold_count, "алмазы": hud.diamond_count, "кости": hud.bones_bank_count, "звёзды": hud.skill_count,
		"красные алмазы": hud.red_count, "убито": hud.killed_count, "жизни": p.lives, "здоровье": p.health, "место героя": roundi(p.position.x / 60.0),
		"улучшения": str(g.upgrades), "день": g.current_day, "осады": g.sieges_won, "дома": [g.houses_swapped, g._lair_x], "грибницы": g._mycelia.size(), "глава": g.story_stage, "босс": g.boss_state,
		"лазер": [p.laser_unlocked, p.laser_charged, p.laser_spare], "лавка": Signals.shop.health, "запас лавки": Signals.shop.max_value_health, "сложность": Global.level}

func _compare_save() -> void:
	if not _saved.has(Saves.chosen):
		return
	var was: Dictionary = _saved[Saves.chosen]
	var now := _snapshot()
	var slack := {"здоровье": 10, "лавка": 5, "место героя": 1}   # за долю секунды успевает измениться
	for key in was:
		var same: bool = absi(now[key] - was[key]) <= slack[key] if slack.has(key) else now[key] == was[key]
		if same:
			continue
		if key == "босс" and was[key] == g.Boss.SLEEPING and now[key] == g.Boss.ALIVE:
			continue   # сохранились, пока Король выходил из руин
		if key == "босс" and was[key] == g.Boss.ALIVE and now[key] == g.Boss.LAST_STAND:
			continue   # сохранились, пока Король падал
		rules._rule("после загрузки другое: %s" % key, true, 0.0, "было %s, стало %s" % [was[key], now[key]])

func _finish() -> void:
	set_physics_process(false)
	rules.set_physics_process(false)
	for a in ["left", "right", "run", "block", "atack", "super_atack", "laser"]:
		Input.action_release(a)
	print("RESULT " + JSON.stringify({"profile": "monkey", "plan": cfg["plan"], "cfg": cfg, "seed": int(cfg["seed"]), "result": "время вышло",
		"time": snappedf(t, 0.1), "nights": [], "broken": rules.broken, "monkey": stats}))
	get_tree().quit()
