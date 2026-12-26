class_name ComboBoard
extends Control
## Ловушки серии ударов прямо в игре: зелёное — куда надо попасть, чёрточки — последние нажатия.
## Включается в админской панели, вкладка «Удары». Игроки её не видят, поэтому только по-русски.

const TRACK := Vector2(560, 26)
const ROW := 50.0
const LONG := 0.7      # сколько секунд на шкале
const KEEP := 10       # сколько нажатий помнить
const GREEN := Color(0.45, 0.85, 0.35)
const RED := Color(0.95, 0.35, 0.25)
const YELLOW := Color(1.0, 0.8, 0.3)

var _marks := [[], []]

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	Signals.player.judged.connect(_on_judged)

func _on_judged(strike: int, gap: float, verdict: int) -> void:
	var row: Array = _marks[strike - 2]
	row.append([gap, verdict == 0])
	if row.size() > KEEP:
		row.pop_front()

func _process(_delta: float) -> void:
	visible = Tuning.show_combo
	if visible:
		queue_redraw()

func _x(time: float) -> float:
	return -TRACK.x / 2.0 + clampf(time / LONG, 0.0, 1.0) * TRACK.x

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var hero = Signals.player
	draw_rect(Rect2(-TRACK.x / 2.0 - 16.0, 96.0, TRACK.x + 32.0, ROW * 2.0 + 14.0), Color(0.08, 0.06, 0.05, 0.8))
	for i in 2:
		var top := 122.0 + i * ROW
		var trap := Hand.window(i + 2)
		draw_string(font, Vector2(-TRACK.x / 2.0, top - 6.0), "%d-й удар: %.2f–%.2f с.   Серий после урока: %d" % [i + 2, trap.x, trap.y, Hand.wins],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.85))
		draw_rect(Rect2(-TRACK.x / 2.0, top, TRACK.x, TRACK.y), Color(1, 1, 1, 0.1))
		draw_rect(Rect2(_x(trap.x), top, _x(trap.y) - _x(trap.x), TRACK.y), Color(GREEN, 0.75))
		for n in _marks[i].size():   # прежние нажатия бледнее
			var mark: Array = _marks[i][n]
			draw_line(Vector2(_x(mark[0]), top - 3.0), Vector2(_x(mark[0]), top + TRACK.y + 3.0),
				Color(Color.WHITE if mark[1] else RED, 0.25 + 0.75 * (n + 1.0) / _marks[i].size()), 3.0)
		if hero.waits == i + 2:
			draw_line(Vector2(_x(hero.since_press()), top - 5.0), Vector2(_x(hero.since_press()), top + TRACK.y + 5.0), YELLOW, 4.0)
