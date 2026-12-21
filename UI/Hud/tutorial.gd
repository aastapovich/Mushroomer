class_name Tutorial
extends PanelContainer
## Обучение в первый день: одна подсказка за раз. Сделал — она уходит, появляется следующая.
## Чему герой уже научился, помнит Global.learned: после поражения не повторяем.

const DONE_COLOR := Color(0.55, 1.0, 0.55)
const DONE_TIME := 0.8     # сколько держится «готово»
const TOP := 348.0         # высота на экране: между надписями и героем
const PAUSE_TIME := 0.5    # отдых перед следующей подсказкой
# По порядку. "shot" ждёт, пока появится алмаз
const STEPS := {
	"walk":  "A  D  или  ←  →  — идти",
	"run":   "Держи Shift на ходу — бежать",
	"atack": "Пробел — удар палкой, жми до трёх раз подряд",
	"block": "Стоя держи S или ↓ — закрыться корзиной",
	"slide": "На ходу нажми S или ↓ — подкат",
	"trade": "Подойди к лавке и нажми F — торговать",
	"shot":  "Q — бросить шар из корзины, каждый тратит алмаз",
}

var game: Node2D
var _label: Label
var _shown: String = ""    # какая подсказка сейчас на экране
var _wait: float = 1.0
var _walked: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxEmpty.new()
	style.set_content_margin_all(12)
	style.content_margin_left = 48
	style.content_margin_right = 48
	add_theme_stylebox_override("panel", style)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 25)
	_label.add_theme_color_override("font_color", Wood.CREAM)
	_label.add_theme_color_override("font_outline_color", Wood.DARK)
	_label.add_theme_constant_override("outline_size", 7)
	add_child(_label)
	position.y = TOP
	modulate.a = 0.0

func _draw() -> void:
	Wood.board(self, "long_2", size / 2.0, size, -0.004)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		hide()
	elif what == NOTIFICATION_UNPAUSED:
		show()

## Герой это сделал (сам или по подсказке)
func learn(step: String) -> void:
	if Global.learned.has(step):
		return
	Global.learned[step] = true
	if step == _shown:
		_label.text = "✔  " + Lang.t(STEPS[step])
		_label.modulate = DONE_COLOR
		_wait = DONE_TIME + PAUSE_TIME

func _physics_process(delta: float) -> void:
	_watch(delta)
	reset_size()  # панель точно по тексту и всегда посередине
	position.x = (get_viewport_rect().size.x - size.x) / 2.0
	_wait = maxf(_wait - delta, 0.0)
	var busy := _shown != "" and (not Global.learned.has(_shown) or _wait > PAUSE_TIME)
	modulate.a = move_toward(modulate.a, 1.0 if busy else 0.0, delta * 4.0)
	if busy:
		if game.current_day > 1:
			queue_free()
		return
	if _wait > 0.0:
		return
	_shown = _next_step()
	if _shown != "":
		_label.text = STEPS[_shown]
		_label.modulate = Color.WHITE
	elif game.current_day > 1 or Global.learned.size() == STEPS.size():
		queue_free()

func _next_step() -> String:
	if game.current_day > 1:
		return ""
	for step in STEPS:
		if not Global.learned.has(step) and (step != "shot" or game.get_node("UI/HUD").diamond_count > 0):
			return step
	return ""

func _watch(delta: float) -> void:
	var hero = game.player
	if hero.state == hero.MOVE and Input.get_axis("left", "right") != 0.0:
		_walked += delta
		if _walked > 0.4:
			learn("walk")
		if hero.run_speed == 2:
			learn("run")
	match hero.state:
		hero.ATTACK, hero.ATTACK1, hero.ATTACK2:
			learn("atack")
		hero.BLOCK:
			learn("block")
		hero.SLIDE:
			learn("slide")
		hero.ATTACK3:
			learn("shot")
