class_name Cutscene
extends CanvasLayer
## Основа сюжетных сценок: игра идёт сама, сверху и снизу чёрные полосы, внизу печатается титр.
## Пробел, Enter или щелчок — следующий кадр, Esc — пропустить сценку целиком.
## Что происходит в кадрах — в наследниках (intro_scene.gd, farewell_scene.gd), тексты — в story.gd.

signal finished

const BAR := 86.0              # высота чёрных полос
const LETTER := 0.035          # секунд на букву титра
const FADE := 0.6
const DROP := 72.0             # на сколько опускается взгляд камеры: ноги героя над нижней полосой

var skipped: bool = false      # Esc: сценка доигрывает до конца мгновенно
var _next: bool = false        # нажали «дальше»: текущий кадр обрывается
var _top := ColorRect.new()
var _bottom := ColorRect.new()
var _black := ColorRect.new()
var _caption: Label
var _hint: Label
var _type: Tween
var _stashed: Array[Node] = []   # спрятанные враги: вернуть и показать
var _asleep: Array[Node] = []    # дома: только разбудить, видны они станут в свой день
var _stop_at: float = 1.0      # докуда печатать титр: весь или до строки, что выйдет позже

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bar in [_top, _bottom]:
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_top.offset_bottom = BAR
	_bottom.offset_top = -BAR
	_caption = Wood.text(_bottom, "", 27, Wood.CREAM)
	_caption.add_theme_font_override("font", Wood.TEXT_FONT)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.offset_left = 120.0
	_caption.offset_right = -120.0
	_hint = Wood.text(_top, "пробел — дальше    Esc — пропустить", 17, Color(1, 1, 1, 0.35))
	_hint.add_theme_font_override("font", Wood.TEXT_FONT)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.offset_right = -24.0
	_black.color = Color(0, 0, 0, 0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_black)
	_look_down(DROP)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		skipped = true
	elif event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed):
		_next = true
	else:
		return
	get_viewport().set_input_as_handled()

## Печатает титр по буквам. Нажали «дальше», пока печатается, — допечатывается сразу
func say(text: String) -> void:
	if _type:
		_type.kill()
	_caption.text = text
	_caption.visible_ratio = 0.0
	_caption.visible_characters_behavior = TextServer.VC_CHARS_BEFORE_SHAPING
	_stop_at = 1.0
	_type = create_tween()
	_type.tween_property(_caption, "visible_ratio", 1.0, text.length() * LETTER)

## Печатает титр только до этого знака, остальное место уже занято. Дальше — say_rest()
func say_until(text: String, stop: String) -> void:
	say(text)
	_caption.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING   # первая строка не прыгнет, когда выйдет вторая
	_type.kill()
	var shown := atr(text)   # на другом языке строка другой длины
	_stop_at = float(maxi(shown.find(stop), 0)) / shown.length()
	_type = create_tween()
	_type.tween_property(_caption, "visible_ratio", _stop_at, shown.length() * _stop_at * LETTER)

func say_rest() -> void:
	_type.kill()
	_caption.visible_ratio = maxf(_caption.visible_ratio, _stop_at)
	_stop_at = 1.0
	_type = create_tween()
	_type.tween_property(_caption, "visible_ratio", 1.0, atr(_caption.text).length() * (1.0 - _caption.visible_ratio) * LETTER)

## Ждёт столько секунд или нажатия. false — сценку пропустили
func hold(seconds: float) -> bool:
	_next = false
	var left := seconds
	while left > 0.0 and not _next and not skipped and is_inside_tree():
		await get_tree().process_frame
		left -= get_process_delta_time()
		if _next and _caption.visible_ratio < _stop_at - 0.001:  # первое нажатие только допечатывает
			_next = false
			_type.kill()
			_caption.visible_ratio = _stop_at
	return not skipped

## Затемнение: 1.0 — чёрный экран
func fade(to: float, time: float = FADE) -> void:
	if skipped:
		_black.color.a = to
		return
	var tween := create_tween()
	tween.tween_property(_black, "color:a", to, time)
	await tween.finished

func clear_caption() -> void:
	if _type:
		_type.kill()
	_caption.text = ""

## Золотая надпись на чёрном: следующего уровня ещё нет
func to_be_continued() -> void:
	skipped = false  # надпись показываем и после Esc
	clear_caption()
	_hint.hide()
	var title := Wood.text(_black, Story.TO_BE_CONTINUED, 64, Wood.GOLD)
	title.add_theme_font_override("font", Wood.TITLE_FONT)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(title, "modulate:a", 1.0, 1.0)
	tween.tween_interval(2.5)
	await tween.finished

## Шум леса и птицы вместо музыки: живут, пока идёт сценка
func forest(birds: bool = true) -> ForestVoices:
	var voices := ForestVoices.new(birds)
	add_child(voices)
	return voices

## Скелеты и грибы, что ждут у лавки в первый день, в сценку не попадают
func hide_mobs(game: Node2D) -> void:
	for mob in game.get_node("Mobs").get_children():
		if mob is CharacterBody2D and mob.visible:
			mob.visible = false
			mob.process_mode = Node.PROCESS_MODE_DISABLED
			_stashed.append(mob)
	for house in ["House/MonsterHouse", "House/MonsterHouse2"]:  # чтобы не выпустили скелета
		if game.has_node(house) and game.get_node(house).process_mode != Node.PROCESS_MODE_DISABLED:
			game.get_node(house).process_mode = Node.PROCESS_MODE_DISABLED
			_asleep.append(game.get_node(house))

func show_mobs() -> void:
	for mob in _stashed:
		if is_instance_valid(mob):
			mob.visible = true
			mob.process_mode = Node.PROCESS_MODE_INHERIT
	for house in _asleep:
		if is_instance_valid(house):
			house.process_mode = Node.PROCESS_MODE_INHERIT

## Полосы уезжают, сценка закончилась
func close() -> void:
	clear_caption()
	_hint.hide()
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_top, "offset_bottom", 0.0, 0.5)
	tween.tween_property(_bottom, "offset_top", 0.0, 0.5)
	tween.tween_property(_black, "color:a", 0.0, 0.5)
	tween.chain().tween_callback(queue_free)
	_look_down(0.0)
	finished.emit()

func _look_down(to: float) -> void:
	var tween := create_tween()
	tween.tween_method(func(y: float): Juice.view_drop = y, Juice.view_drop, to, 0.5)

func _exit_tree() -> void:
	Juice.view_drop = 0.0
