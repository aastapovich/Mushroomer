class_name WoodButton
extends Button
## Кнопка-доска. Пользоваться как обычной Button. Выбранная светлеет, и на ней вырастают мухоморы.

const MARGIN := 46.0

@export var letter_size: int = 36:
	set(value):
		letter_size = value
		add_theme_font_size_override("font_size", value)
		material = Wood.gold(value)
@export var carved: bool = true:         ## false — спокойные буквы: для длинных строк
	set(value):
		carved = value
		add_theme_font_override("font", Wood.TITLE_FONT if value else Wood.TEXT_FONT)
@export var sway: bool = true            ## покачивается на верёвках
var right_text: String = "":             ## вторая надпись, у правого края; основная тогда слева
	set(value):
		right_text = value
		queue_redraw()
var right_note: String = "":             ## приглушённая часть перед ней
	set(value):
		right_note = value
		queue_redraw()
var dim: bool = false:                   ## тусклая, но выбирается: нет денег или уже куплено
	set(value):
		dim = value
		queue_redraw()

var chosen: bool = false:                ## открытая вкладка: светится, даже когда фокус на другой доске
	set(value):
		chosen = value
		queue_redraw()

var _main := WoodText.new()
var _right := WoodText.new()
var _note := WoodText.new()
var _time: float = 0.0
var _swing: float = 0.0    # качнулась, когда её выбрали
var _seed: int = 0

func _init() -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		var style := StyleBoxEmpty.new()
		style.content_margin_left = MARGIN
		style.content_margin_right = MARGIN
		add_theme_stylebox_override(state, style)
	# Свои буквы Button рисует невидимыми: она только держит место
	for state in ["", "_hover", "_pressed", "_disabled", "_focus", "_hover_pressed"]:
		add_theme_color_override("font%s_color" % state, Color.TRANSPARENT)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	carved = true
	letter_size = letter_size

func _ready() -> void:
	_seed = absi(hash(text))
	_time = _seed % 100
	set_process(sway)
	focus_entered.connect(func(): _swing = 1.0)

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		_swing = move_toward(_swing, 0.0, delta * 1.6)
		queue_redraw()

## Наклон доски сейчас. Длинные наклонены меньше, иначе концы заденут соседей
func angle() -> float:
	var limit := 5.0 / (size.x / 2.0)
	var rest := clampf(deg_to_rad((_seed % 45) / 10.0 - 2.2), -limit, limit)
	if not sway:
		return rest * 0.5
	return rest + sin(_time * 1.1) * limit * 0.22 + sin(_time * 10.0) * limit * 0.55 * _swing * _swing

func _draw() -> void:
	var lit := not disabled and (has_focus() or is_hovered() or chosen)
	var turn := angle()
	var center := size / 2.0 + Vector2(0, 2.0 if button_pressed or get_draw_mode() == DRAW_PRESSED else 0.0)
	var shade := 0.5 if disabled else (0.62 if dim and not chosen else 1.0)
	if lit:
		Wood.glow(self, center, Vector2(size.x * 1.35, size.y * 3.0), Color(1.16, 0.94, 0.49, 0.34))
	var look := "plank_%d" % (_seed % 4) if size.x < 440.0 else "long_%d" % (_seed % 3)
	Wood.board(self, look + ("_lit" if lit else ""), center, size, turn, Color(shade, shade, shade))
	var base := Wood.GOLD if carved else Wood.CREAM
	var bright := (1.0 if lit else 0.88) * (0.6 if shade < 1.0 else 1.0)
	var color := Color(base.r * bright, base.g * bright, base.b * bright)
	_main.write(text, letter_size, carved)
	if right_text == "" and right_note == "":
		_main.draw(self, center, color, turn)
	else:
		_draw_row(center, color, turn)
	if has_focus() and not disabled:
		var small := clampf(size.y / 62.0, 0.6, 0.9)
		for side in [-1.0, 1.0]:
			var corner := Vector2(side * (size.x / 2.0 - 15.0), -size.y / 2.0 - 8.0 * small)
			Wood.picture(self, "mushroom", center + corner.rotated(turn), small, turn + side * 0.22)

# Строка списка: слева название, справа цена или время
func _draw_row(center: Vector2, color: Color, turn: float) -> void:
	var edge := size.x / 2.0 - MARGIN * 0.9
	_main.draw(self, center + Vector2(_main.width / 2.0 - edge, 0).rotated(turn), color, turn)
	_right.write(right_text, letter_size, carved)
	_right.draw(self, center + Vector2(edge - _right.width / 2.0, 0).rotated(turn), color, turn)
	if right_note != "":
		_note.write(right_note, letter_size, carved)
		_note.draw(self, center + Vector2(edge - _right.width - _note.width / 2.0, 0).rotated(turn), Color(color, 0.45), turn)
