## Меню паузы: работает даже когда дерево на паузе (PROCESS_MODE_ALWAYS).
## Испускает сигналы resume_pressed, menu_pressed, quit_pressed open_pressed,
## save_pressed в game.gd и player.gd.
extends CanvasLayer

signal resume_pressed
signal menu_pressed
signal quit_pressed

var save: Callable        # сохранить игру; ставит game.gd. Пустой — здесь сохраняться нельзя

var _level_label: Label

## Включает always-режим; фокус на первую кнопку ставится при каждом открытии.
func _ready():
	# Устанавливаем режим обработки - работает даже на паузе
	process_mode = Node.PROCESS_MODE_ALWAYS
	_show_level()
	# Спрятанное меню теряет фокус. Отложенно: в момент сигнала кнопки ещё не видны
	visibility_changed.connect(_focus_first, CONNECT_DEFERRED)

# Без выбранной кнопки стрелки в меню не работают
func _focus_first() -> void:
	if visible:
		$Background/Container/ResumeButton.grab_focus()

# Выбранная сложность под словом «ПАУЗА»
func _show_level() -> void:
	_level_label = Wood.text($Background/Container/Spacer, "", 20)
	_write_level()
	var label := _level_label
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Wood.DARK)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sign := WoodSign.new()
	sign.setup($Background/Container/Title, $Background/Container)
	$Background.add_child(sign)
	$Background.move_child(sign, 0)

func _write_level() -> void:
	_level_label.text = Lang.t("Сложность: %s") % Lang.t(Levels.now()["name"]).to_lower()

# В настройках сменили язык
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _level_label:
		_write_level()

## Esc на паузе возвращает в игру: game.gd сам стоит на паузе и клавишу не слышит.
## Первый Esc сюда не попадает: меню ещё скрыто. Открытые настройки забирают Esc себе.
func _input(event: InputEvent) -> void:
	if visible and $Background/Container.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume_pressed.emit()

## Настройки поверх паузы; после закрытия возвращаемся на ту же кнопку.
func _on_settings_button_pressed() -> void:
	SettingsScreen.open(self, $Background/Container, $Background/Container/SettingsButton)

func _on_controls_button_pressed() -> void:
	StoryScreen.open(self, $Background/Container, $Background/Container/ControlsButton, Story.CONTROLS)

## Испускает сигнал продолжения игры.
func _on_resume_button_pressed():
	resume_pressed.emit()

## Прежде чем уйти в меню или из игры, переспрашиваем: недосохранённое пропадёт
func _on_menu_button_pressed():
	LeaveScreen.open(self, $Background/Container, $Background/Container/MenuButton, "Выйти в меню?", menu_pressed.emit, save)

func _on_quit_button_pressed():
	LeaveScreen.open(self, $Background/Container, $Background/Container/QuitButton, "Выйти из игры?", quit_pressed.emit, save)

func _on_open_button_pressed() -> void:
	# Реализовать позже
	pass # Replace with function body.


func _on_save_button_pressed() -> void:
	# Реализовать позже
	pass # Replace with function body.
