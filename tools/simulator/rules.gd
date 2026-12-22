extends Node
## Правила, которые игра не должна нарушать никогда. Проверяются в каждом кадре,
## кто бы ни играл: сильный, средний или «обезьянка».
## Новое правило — одна строчка в _check(): _rule(текст, нарушено_ли, сколько_секунд_терпеть, подробности)

const FALL_Y := 900.0
const EDGE := 5900.0
const MAX_NODES := 4000

var horde_skeletons := 0      # живых скелетов из войска Короля
var g: Node                   # текущая игра (после перезапуска сцены — новая)
var t := 0.0
var broken := {}              # текст правила -> первое нарушение и сколько раз повторилось
var note := func() -> String: return ""   # что делал игрок (заполняет «обезьянка»)
var _since := {}              # с какого времени правило нарушено подряд
var _reported := {}           # уже записано: ждём, пока правило снова начнёт выполняться
var _seen := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 100   # после всех: проверяем готовый кадр

func watch(game: Node) -> void:
	g = game
	_since.clear()
	_reported.clear()

func _physics_process(delta: float) -> void:
	t += delta
	if g == null or not is_instance_valid(g) or not g.is_inside_tree() or not g.is_node_ready():
		return
	_seen.clear()
	_check()
	for key in _since.keys():
		if not _seen.has(key):
			_since.erase(key)
			_reported.erase(key)

func _rule(text: String, violated: bool, patience := 0.0, details := "", who := 0) -> void:
	if not violated:
		return
	var key := "%s#%d" % [text, who]
	_seen[key] = true
	if not _since.has(key):
		_since[key] = t
	if t - _since[key] < patience or _reported.has(key):
		return
	_reported[key] = true
	if broken.has(text):
		broken[text]["count"] += 1
		return
	broken[text] = {"at": snappedf(t, 0.1), "count": 1, "details": details, "doing": note.call()}
	print("RULE %.1f %s | %s | %s" % [t, text, details, broken[text]["doing"]])

func _check() -> void:
	var p = Signals.player
	if not is_instance_valid(p):
		return
	var hud: Node = g.get_node("UI/HUD")
	var paused := get_tree().paused
	_check_screens(paused)
	# Здоровье и жизни
	_rule("живой герой без здоровья", p.alive and p.state != p.DEATH and p.health <= 0, 0.0, "hp=%d жизней=%d" % [p.health, p.lives])
	_rule("здоровье героя больше максимума", p.health > p.max_health, 0.0, "%d/%d" % [p.health, p.max_health])
	_rule("жизней меньше 0 или больше максимума", p.lives < 0 or p.lives > p.max_lives, 0.0, str(p.lives))
	var shop = Signals.shop
	_rule("здоровье лавки вне пределов", shop.health < 0 or shop.health > shop.max_value_health, 0.0, "%d/%d" % [shop.health, shop.max_value_health])
	_rule("лавка разрушена, а поражения нет", shop.is_destroyed and not g._defeated, 0.5)
	# Кошелёк и надписи
	for pair in [["золото", hud.gold_count, hud.gold], ["алмазы", hud.diamond_count, hud.diamond], ["кости", hud.bones_bank_count, hud.bones_bank],
			["звёзды", hud.skill_count, hud.skill], ["красные алмазы", hud.red_count, hud.red]]:
		_rule("%s ушли в минус" % pair[0], pair[1] < 0, 0.0, str(pair[1]))
		_rule("%s на экране не те, что в кошельке" % pair[0], str(pair[1]) != pair[2].text, 0.1, "%s / %s" % [pair[1], pair[2].text])
	_rule("здоровье на экране не то, что у героя", hud.health_text.text != str(p.health) and p.alive, 0.2, "%s / %d" % [hud.health_text.text, p.health])
	_rule("день на экране не тот", hud.level_value.text != str(g.current_day), 0.1, "%s / %d" % [hud.level_value.text, g.current_day])
	if paused:
		return   # дальше — только то, что должно двигаться
	_check_hero(p)
	_check_mobs(p)
	_check_story(hud)
	_rule("слишком много объектов: утечка", get_tree().get_node_count() > MAX_NODES, 0.0, str(get_tree().get_node_count()))

func _check_screens(paused: bool) -> void:
	var open := []
	for child in g.get_children():
		if (child is StoryScreen or child is TradeScreen or child is DefeatScreen) and not child.is_queued_for_deletion():
			open.append(child.get_script().get_global_name())
	if g.pause_menu.visible:
		open.append("Пауза")
	_rule("игра на паузе, а на экране ничего нет", paused and open.is_empty(), 0.1)
	_rule("открыто окно, а игра идёт", not paused and not open.is_empty(), 0.1, str(open))
	_rule("открыто два окна сразу", open.size() > 1, 0.1, str(open))

func _check_hero(p: Node) -> void:
	_rule("герой провалился или ушёл за край мира", p.global_position.y > FALL_Y or absf(p.global_position.x) > EDGE, 0.5, str(p.global_position))
	_rule("герой застрял в одном действии", p.alive and p.state not in [p.MOVE, p.BLOCK], 10.0 if p.state == p.ATTACK3 else 3.0, "состояние %d" % p.state, p.state)
	_rule("герой держит щит, хотя кнопка отпущена", p.state == p.BLOCK and not Input.is_action_pressed("block"), 0.5)
	_rule("меч включён, хотя герой не бьёт", p.state in [p.MOVE, p.BLOCK] and not p.disable_hit_box.disabled, 0.3)
	_rule("удар не перезаряжается", p.alive and not p.atack_cooldown, 2.0)
	_rule("газ замедляет героя дольше 3 секунд", p.poison_left > 3.0, 0.0, str(p.poison_left))
	_rule("газ прошёл, а герой зелёный", p.poison_left <= 0.0 and p.rig.modulate.r < 0.9, 0.2)
	_rule("герой остался красным после удара", p.alive and p.modulate.g < 0.9, 1.5, str(p.modulate))

func _check_mobs(p: Node) -> void:
	var counted := 0
	var siege := 0
	horde_skeletons = 0
	for sk in get_tree().get_nodes_in_group("skeletons"):
		if sk.is_queued_for_deletion():
			continue
		var id: int = sk.get_instance_id()
		var anim: String = sk.animation_player.current_animation
		var about := "x=%d hp=%d %s" % [sk.global_position.x, sk.health, anim]
		if not sk.respawnable:
			counted += 1
		if sk.died.is_connected(g._on_siege_skeleton_died):
			siege += 1
		if sk.died.get_connections().any(func(c): return c["callable"].get_object() is KingHorde):
			horde_skeletons += 1
		_rule("скелет провалился или ушёл за край мира", sk.global_position.y > FALL_Y or absf(sk.global_position.x) > EDGE, 0.5, about, id)
		_rule("мёртвый скелет не исчезает", not sk.alive and (sk.visible or not sk.respawnable), 4.0, about, id)
		_rule("мёртвый скелет стоит как живой", not sk.alive and sk.visible and sk.anim_flip.modulate.a > 0.5 and anim != "Death", 0.2, about, id)
		_rule("скелет без здоровья жив", sk.alive and sk.health <= 0, 0.1, about, id)
		_rule("живой скелет застыл на месте", sk.alive and absf(sk.velocity.x) < 1.0, 5.0, about, id)
		_rule("скелет прошёл сквозь героя", sk.alive and not sk.from_door and p.alive and p.state != p.SLIDE and sk.global_position.distance_to(p.global_position) < 18.0, 0.5, about, id)
	_rule("счётчик скелетов сбился", counted != Global.sceleton_count, 0.2, "на карте %d, в счётчике %d" % [counted, Global.sceleton_count])
	_rule("счётчик осады сбился", siege + g._siege_to_spawn != g._siege_remaining, 0.2,
		"живых %d, ещё выйдут %d, в счётчике %d" % [siege, g._siege_to_spawn, g._siege_remaining])
	for m in g.get_node("Mobs").get_children():
		if not m.name.begins_with("Mushroom"):
			continue
		var about := "x=%d %s" % [m.global_position.x, m.State.keys()[m.state]]
		_rule("гриб провалился или ушёл за край мира", m.global_position.y > FALL_Y or absf(m.global_position.x) > EDGE, 0.5, about, m.get_instance_id())
		_rule("гриб застрял в одном действии", m.state in [m.State.ATTACK, m.State.DAMAGE, m.State.RECOVER, m.State.PATROL_TURN, m.State.DEATH, m.State.BLINK, m.State.GAS], 6.0,
			about, m.get_instance_id() * 10 + m.state)
		_rule("гриб знает приём раньше своего дня", (m.state == m.State.BLINK and g.current_day < m.blink_day) or (m.state == m.State.GAS and g.current_day < m.gas_day),
			0.0, "%s, день %d" % [about, g.current_day], m.get_instance_id())

func _check_story(hud: Node) -> void:
	var king_alive: bool = is_instance_valid(g.king) and g.king.alive
	var last_stand: bool = g.boss_state == g.Boss.LAST_STAND
	var bar: bool = hud._boss_box != null and hud._boss_box.visible
	_rule("полоса босса не соответствует боссу", bar != (king_alive or last_stand), 0.2, "полоса %s, Король %s, войско %s" % [bar, king_alive, last_stand])
	_rule("последний бой идёт, а войска нет", last_stand and not is_instance_valid(g.horde), 0.2)
	if is_instance_valid(g.horde):
		_rule("счётчик войска сбился", horde_skeletons + g.horde.skeletons_waiting() != g.horde.skeletons_left(), 0.2,
			"живых %d, вылетят %d, в счётчике %d" % [horde_skeletons, g.horde.skeletons_waiting(), g.horde.skeletons_left()])
	_rule("Король должен прийти, но его нет", g.boss_state == g.Boss.ALIVE and not is_instance_valid(g.king), 5.0)
	_rule("Король жив, а игра считает иначе", king_alive and g.boss_state != g.Boss.ALIVE, 0.2)
	if king_alive:
		_rule("Король провалился или ушёл за край мира", g.king.global_position.y > FALL_Y or absf(g.king.global_position.x) > EDGE, 0.5, str(g.king.global_position))
		_rule("Король застыл в одном действии", g.king._state_time > 4.0 and absf(g.king.velocity.x) < 1.0, 0.5, "состояние %d" % g.king.state)
	_rule("грибниц не столько, сколько положено к этому дню", g._mycelia.size() != g.mycelium_spots().filter(func(m): return m[0] <= g.current_day).size(), 0.2, "день %d, грибниц %d" % [g.current_day, g._mycelia.size()])
	for i in 2:
		var house := g.get_node_or_null(["House/MonsterHouse", "House/MonsterHouse2"][i])
		if house and not house.is_destroyed:
			_rule("дом появился не в свой день", house.visible != (g.story_stage > i), 0.2, "%s, глава %d" % [house.name, g.story_stage])
			_rule("здоровье дома вне пределов", house.current_health <= 0 or house.current_health > house.home_hearth, 0.0, "%d/%d" % [house.current_health, house.home_hearth])
