class_name Lesson
extends Cutscene
## Урок перед первым днём: клавиши, потом удары палкой — один, два и три, по стоячему скелету и по подходящему, в конце шар.
## Паузы между ударами никто не поправляет: игра молча смотрит, какие они у игрока, и ставит по ним ловушки (Player/hand.gd).
## Порядок придумал автор. Esc — пропустить: рука останется прежней.

const SKELETON := preload("res://Mobs/skeleton.tscn")
const RISE := 0.5              # за сколько скелет вылезает из земли
# Большое слово, под ним клавиши
const KEYS := {
	"walk": ["Иди", "A  D  или  ←  →"],
	"run": ["Беги", "Shift  +  ←  →"],
	"block": ["Закройся корзиной", "держи  S  или  ↓"],
	"slide": ["Подкат", "S  или  ↓  на ходу"],
}
const TASKS := ["Один удар", "Двойной удар", "Тройной удар"]
const HIT_KEY := "Пробел"
const COMES := "Теперь скелет идёт к тебе"
const BALL := ["Брось шар", "Q"]
const LAST := "Рука у тебя верная!"
const COLORS := [Color(1.0, 0.96, 0.86), Color(1.0, 0.8, 0.25), Color(1.0, 0.55, 0.2)]   # новое задание — новый цвет
const DONE := Color(0.55, 1.0, 0.45)
const LETTERS := 84
const PLACE := 2020.0                     # поляна в стороне от лавки, между стволами у самой камеры
const ROAM := 500.0                       # дальше от неё не уйти
const LONG_ENOUGH := {"walk": 0.6, "run": 0.6, "block": 0.5, "slide": 0.0}   # сколько секунд это надо делать
const TIMES := 3                          # сколько раз повторяем каждый удар
const PATIENCE := 8                       # столько неполных серий — и идём дальше
const REACH := 74.0                       # стоячий скелет — на расстоянии палки
const FAR := Vector2(230.0, 330.0)        # подходящий выходит отсюда…
const CLOSE := 52.0                       # …и ближе не подступает
const THROW := 260.0                      # а в этого бросаем шар
const PACE := 60.0                        # точек в секунду, как в игре
const LANDED := 0.08                      # столько ждём, попала ли палка
const LOST := 0.8                         # столько игрок стоит не там — и у ног появляется стрелка к скелету
const NUDGE := 0.9                        # раз в столько секунд она толкается: тык-тык
const STUCK := 3.0                        # удар куда-то пропал — заново

var game: Node2D
var wait := Vector2(0.9, 2.0)  # скелет выходит неожиданно
var read := 2.0                # перед новым заданием: успеть прочитать
var rest := 0.9                # столько надпись зелёная
var kind: String = "stand"     # какой скелет: стоит или подходит
var need: int = 1              # сколько ударов просим
var made: int = 0
var seconds: Array[float] = [] # паузы перед вторым ударом, со всего урока
var thirds: Array[float] = []  # и перед третьим
var _hero: CharacterBody2D
var _hud: GameHUD
var _home: Vector2
var _diamonds: int = 0
var _done: String = ""         # что из клавиш сейчас получилось
var _held: float = 0.0
var _key: String = ""          # какую клавишу учим
var _warm := {}                # первый двойной и первый тройной — разминка
var _bones: Node2D             # скелет, которого надо бить
var _side: float = 1.0         # с какой он стороны
var _pressed_at: float = -1.0  # первое нажатие серии
var _before: int = 0           # здоровье скелета до серии
var _got: Array[float] = []
var _fate: String = ""         # чем кончилась серия: ok, few — ударов меньше, чем просили, air — первый по воздуху
var _started: bool = false     # пока светлеет, Esc не в счёт: его жали, чтобы пропустить заставку
var _over: bool = false
var _sign := Label.new()       # одна надпись посередине: задание, а когда вышло — она же зелёная
var _sub := Label.new()        # клавиша под ней
var _pips := Control.new()     # сколько раз уже вышло
var _tween: Tween
var _arrow := Control.new()    # куда идти, если скелета потерял
var _lost: float = 0.0
var _arrow_time: float = 0.0

func _ready() -> void:
	super._ready()
	_look_down(0.0)
	_top.hide()
	_bottom.hide()
	_hero = game.player
	_hud = game.get_node("UI/HUD")
	_home = _hero.global_position
	_diamonds = _hud.diamond_count
	_black.color.a = 1.0
	_build_sign()
	move_child(_black, -1)
	hide_mobs(game)
	forest()
	_hero.pressed.connect(_on_pressed)
	_hero.touched.connect(_on_touched)
	_hero.judged.connect(_on_judged)
	_hero.forgot.connect(_on_forgot)
	_hero.combo_free = true
	game.set_night(false, 0.0)     # светло: всё должно быть видно
	_move_hero(Vector2(PLACE, _home.y))
	_run()

func _build_sign() -> void:
	var bold := FontVariation.new()
	bold.base_font = Wood.TEXT_FONT
	bold.variation_embolden = 1.1
	for label: Label in [_sign, _sub]:
		label.add_theme_font_override("font", bold if label == _sign else ThemeDB.fallback_font)
		label.add_theme_font_size_override("font_size", LETTERS if label == _sign else 34)
		label.add_theme_color_override("font_outline_color", Wood.DARK)
		label.add_theme_constant_override("outline_size", 22 if label == _sign else 12)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sign.modulate.a = 0.0
	add_child(_sign)
	_sign.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	_sign.offset_left = 0.0    # чуть выше середины: под надписью герой
	_sign.offset_right = 0.0
	_sign.offset_top = -160.0
	_sign.offset_bottom = -60.0
	_sign.add_child(_sub)
	_sub.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_sub.offset_top = 0.0
	_sub.offset_bottom = 46.0
	_pips.draw.connect(_draw_pips)
	_arrow.modulate.a = 0.0
	_arrow.draw.connect(_draw_arrow)
	add_child(_arrow)
	_sign.add_child(_pips)
	var skip := Wood.text(self, "Esc — пропустить урок", 18, Color(Wood.CREAM, 0.7))
	skip.add_theme_font_override("font", Wood.TEXT_FONT)
	skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	skip.offset_top = -40.0

# Клавиши идут герою, себе забираем только Esc
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _started:
			skip()

func skip() -> void:
	skipped = true
	_finish()

func _run() -> void:
	await get_tree().process_frame     # надпись узнаёт свою ширину
	_hero.puppet = false
	await fade(0.0)
	_started = true
	for key in KEYS:
		await _teach(key)
	for how in ["stand", "walk"]:
		kind = how
		if kind == "walk":
			_write(COMES, COLORS[0])
			await _rest(read)
		for stage in TASKS.size():
			await _drill(stage)
	await _throw_ball()
	_write(LAST, DONE)
	Hand.learn(seconds, thirds)
	await _rest(1.6)
	await fade(1.0)
	_finish()

# Всё как было: герой у лавки, враги на местах
func _finish() -> void:
	if _over:
		return
	_over = true
	if is_instance_valid(_bones):
		_bones.queue_free()
	_hero.combo_free = false
	_hero.waits = 0
	_hero.state = _hero.MOVE
	_hero.anim.flip_h = false
	_hero.health = _hero.max_health
	_hud.diamond_count = _diamonds
	_hud.diamond.text = str(_diamonds)
	show_mobs()
	_move_hero(_home)
	finished.emit()
	queue_free()

func _move_hero(to: Vector2) -> void:
	_hero.global_position = to
	_hero.velocity = Vector2.ZERO
	_hero.get_node("Camera2D").reset_smoothing()

func _physics_process(delta: float) -> void:
	_hero.global_position.x = clampf(_hero.global_position.x, PLACE - ROAM, PLACE + ROAM)
	_hero.add_health = 0.0         # лишние жизни за урок не капают
	_watch_keys(delta)
	_walk_bones(delta)
	_point_way(delta)

# ─── Клавиши ─────────────────────────────────────────────────────────────────

func _teach(key: String) -> void:
	_write(KEYS[key][0], COLORS[0], KEYS[key][1])
	_held = 0.0
	_done = ""
	_key = key
	while _done != key:
		await get_tree().process_frame
	_key = ""
	_write(KEYS[key][0], DONE, KEYS[key][1])
	await _rest(rest)

func _watch_keys(delta: float) -> void:
	if _key == "":
		return
	var going: bool = _hero.state == _hero.MOVE and Input.get_axis("left", "right") != 0.0
	var now: bool = {"walk": going, "run": going and _hero.run_speed == 2,
		"block": _hero.state == _hero.BLOCK, "slide": _hero.state == _hero.SLIDE}[_key]
	if now:
		_held += delta
		if _held >= LONG_ENOUGH[_key]:
			_done = _key

# ─── Удары ───────────────────────────────────────────────────────────────────

func _drill(stage: int) -> void:
	need = stage + 1
	made = 0
	var tries := 0
	while made < TIMES and tries < PATIENCE:
		_write(TASKS[stage], COLORS[stage], HIT_KEY, true)
		if await _attempt(read if tries == 0 else randf_range(wait.x, wait.y)):
			made += 1
			_write(TASKS[stage], DONE, HIT_KEY, true)   # получилось — та же надпись зелёная
			await _rest(rest)
		tries += 1

func _attempt(pause: float) -> bool:
	await _calm()
	var left := pause
	while left > 0.0:
		await get_tree().process_frame
		left -= _real_delta()
		if _pressed_at >= 0.0:     # махнул, пока никого нет, — ждём заново
			await _calm()
			left = pause
	_show_bones({"stand": REACH, "walk": randf_range(FAR.x, FAR.y)}[kind])
	_fate = "air"
	while _fate == "air":          # промахнулся первым — скелет всё ещё тут, серия с начала
		await _calm()
		while _fate == "":
			await get_tree().process_frame
			if _pressed_at >= 0.0 and _hero.clock.call() - _pressed_at > STUCK:
				_fate = "air"
	_hero.waits = 0
	var bones := _bones
	_bones = null
	if _fate != "ok":
		_melt(bones)
		return false
	if _warm.has(need):            # первый двойной и первый тройной не в счёт
		if need > 1:
			seconds.append(_got[0])
		if need > 2:
			thirds.append(_got[1])
	_warm[need] = true
	_crumble(bones)
	return true

# Герой свободен и снова может бить, прошлая серия забыта
func _calm() -> void:
	while _hero.state != _hero.MOVE or not _hero.atack_cooldown:
		await get_tree().process_frame
	_hero.waits = 0
	_got.clear()
	_pressed_at = -1.0
	_fate = ""

func _on_pressed() -> void:
	if _pressed_at < 0.0:
		_pressed_at = _hero.clock.call()
		if _bones:
			_before = _bones.health

# Засчитываем, только если первый удар попал. Второй и третий могут и промахнуться
func _on_touched(strike: int) -> void:
	if not _bones or _fate != "" or _pressed_at < 0.0:
		return
	var bones := _bones
	await _rest(LANDED)
	if bones != _bones or _fate != "":
		return
	if strike == 1 and bones.health >= _before:
		_fate = "air"
	elif strike == need and _got.size() >= need - 1:
		_fate = "ok"

func _on_judged(strike: int, gap: float, verdict: int) -> void:
	if _bones and _fate == "" and strike <= need and verdict == 0:
		_got.append(gap)

func _on_forgot(strike: int) -> void:
	if _bones and _fate == "" and strike <= need:
		_fate = "few"

# ─── Шар ─────────────────────────────────────────────────────────────────────

# Алмаз на урок одолжили: потом их будет сколько было
func _throw_ball() -> void:
	_write(BALL[0], COLORS[0], BALL[1])
	await _calm()
	_show_bones(THROW)
	var bones := _bones
	while bones.health == bones.max_health:   # промахнулся — бросай ещё
		_hud.diamond_count = _diamonds + Balance.THROW_DIAMONDS
		await get_tree().process_frame
	_bones = null
	_write(BALL[0], DONE, BALL[1])
	_crumble(bones)
	await _rest(rest)

# ─── Скелет ──────────────────────────────────────────────────────────────────

func _show_bones(away: float) -> void:
	_side = -1.0 if _hero.anim.flip_h else 1.0
	_bones = SKELETON.instantiate()
	_bones.position = Vector2(_hero.global_position.x + _side * away, 618.0)
	Global.sceleton_count += 1
	game.get_node("Mobs").add_child(_bones)
	_bones.max_health = 1000000
	_bones.health = _bones.max_health
	_bones.set_physics_process(false)
	_bones.disable_hit_box.disabled = true   # сам не дерётся
	_bones.anim_flip.flip_h = _side > 0.0
	_bones.animation_player.play("Walk" if kind == "walk" and away != THROW else "Idle")
	_bones._glow_after(RISE)
	Climb.out(_bones.rig, SkeletonRig.GROUND, _bones.TALL, RISE)
	Juice.spray(Vector2(_bones.global_position.x, Gib.GROUND - 3.0), Spray.SOULS, 8, Vector2.UP)

func _walk_bones(delta: float) -> void:
	if not _bones or kind != "walk" or _bones.animation_player.current_animation != "Walk":
		return
	var left := (_bones.global_position.x - _hero.global_position.x) * _side - CLOSE
	if left > 0.0:
		_bones.global_position.x -= _side * minf(PACE * delta, left)
	else:
		_bones.animation_player.play("Idle")

# Рассыпается, но наград и счёта убитых за урок нет
func _crumble(bones: Node2D) -> void:
	bones.alive = false
	bones._fall_apart()
	Sounds.play("Скелет_гибель", bones.global_position)
	bones.animation_player.play("Death")
	bones.animation_player.animation_finished.connect(func(_name): _remove(bones), CONNECT_ONE_SHOT)

func _melt(bones: Node2D) -> void:
	var tween := bones.create_tween()
	tween.tween_property(bones, "modulate:a", 0.0, 0.4)
	tween.tween_callback(_remove.bind(bones))

func _remove(bones: Node2D) -> void:
	Global.sceleton_count -= 1
	bones.queue_free()

# ─── Надпись ─────────────────────────────────────────────────────────────────

# Скелет далеко или за спиной — у ног героя стрелка в его сторону
func _point_way(delta: float) -> void:
	var astray := false
	if _bones and _fate == "":
		var away := _bones.global_position.x - _hero.global_position.x
		var far := 350.0 if _sign.text == BALL[0] else (REACH + 16.0 if kind == "stand" else FAR.y + 20.0)
		var back: bool = (away < 0.0) != _hero.anim.flip_h and absf(away) > 20.0
		astray = absf(away) > far or back and _hero.state == _hero.MOVE
		if astray:
			_arrow.scale.x = signf(away)
	_lost = _lost + delta if astray else 0.0
	_arrow.modulate.a = move_toward(_arrow.modulate.a, 1.0 if _lost > LOST else 0.0, delta * 6.0)
	if _arrow.modulate.a == 0.0:
		_arrow_time = 0.0
		return
	_arrow_time += delta
	var beat := fmod(_arrow_time, NUDGE)       # два коротких толчка и передышка
	var push := absf(sin(beat / 0.36 * PI)) if beat < 0.72 * NUDGE else 0.0
	var at := get_viewport().get_canvas_transform() * Vector2(_hero.global_position.x, Gib.GROUND)
	_arrow.position = at + Vector2(_arrow.scale.x * (74.0 + 20.0 * push), 4.0)
	_arrow.queue_redraw()

func _draw_arrow() -> void:
	var shape := PackedVector2Array([Vector2(0, -9), Vector2(30, -9), Vector2(30, -25), Vector2(66, 0), Vector2(30, 25), Vector2(30, 9), Vector2(0, 9)])
	var edge := shape.duplicate()
	edge.append(shape[0])
	edge.append(shape[1])
	_arrow.draw_polyline(edge, Wood.DARK, 11.0, true)
	for corner in shape:
		_arrow.draw_circle(corner, 5.5, Wood.DARK)
	_arrow.draw_colored_polygon(shape, COLORS[1])

# Каждый раз появляется заново, с толчком: новое задание не пропустишь
func _write(words: String, color: Color, key := "", pips := false) -> void:
	_sign.text = words
	_sign.add_theme_color_override("font_color", color)
	_sub.text = key
	_pips.visible = pips
	_pips.queue_redraw()
	_sign.pivot_offset = _sign.size / 2.0
	_sign.scale = Vector2.ONE * 1.4
	_sign.modulate.a = 1.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_sign, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _draw_pips() -> void:
	for i in TIMES:
		var at := Vector2(_sign.size.x / 2.0 + (i - (TIMES - 1) / 2.0) * 34.0, _sign.size.y + 66.0)
		_pips.draw_circle(at, 12.0, Wood.DARK)
		_pips.draw_circle(at, 8.0, DONE if i < made else Color(1, 1, 1, 0.25))

# Стоп-кадр от удара урок не задерживает
func _real_delta() -> float:
	return get_process_delta_time() / Engine.time_scale

func _rest(time: float) -> void:
	await get_tree().create_timer(time, true, false, true).timeout
