## HUD: прогресс костей к переходу, здоровье, жизни, тачка, золото и уровень.
## Подписывается на Events-сигналы и обновляет UI-элементы при каждом изменении.
class_name GameHUD
extends CanvasLayer

@onready var level_value       = $MarginContainer/VBoxContainer/Row1/LevelValue
@onready var gold              = $MarginContainer/VBoxContainer/Row1/Gold
@onready var diamond           = $MarginContainer/VBoxContainer/Row1/Diamond
@onready var red               = $MarginContainer/VBoxContainer/Row1/Red
@onready var bones_bank        = $MarginContainer/VBoxContainer/Row1/BonesBank
@onready var skill             = $MarginContainer/VBoxContainer/Row1/Skill
@onready var killed            = $MarginContainer/VBoxContainer/Row1/Killed
@onready var health_bar        = $MarginContainer/VBoxContainer/Row1/HealthBar
@onready var health_text       = $MarginContainer/VBoxContainer/Row1/HpValue
@onready var lives_text        = $MarginContainer/VBoxContainer/Row1/HeartBox/LivesCount
@onready var heart             = $MarginContainer/VBoxContainer/Row1/HeartBox/HeartBG
@onready var shop_bar          = $MarginContainer/VBoxContainer2/Row2/ShoptBar
@onready var shop_health_text  = $MarginContainer/VBoxContainer2/Row2/ShopHealth

var gold_count: int         = 0
var diamond_count: int      = 0
var killed_count: int       = 0
var bones_bank_count: int   = 0
var skill_count: int        = 0
var red_count: int          = 0  # красные алмазы
var skeleton_kill_count: int = 0  # для отсчёта каждых 10 скелетов
var _hint_label: WoodLabel
var _hint_tween: Tween
var _boss_box: Control
var _boss_bar: ProgressBar
var _boss_trail: ProgressBar  # светлый след: сколько сняли последними ударами
var _boss_value: Label
var extra_bones: int = 0       # на болоте скелеты костлявее (swamp.gd)
var boss_title := "👑 Король скелетов 👑"  # на болоте — другой Король (swamp.gd)
var _boss_title: WoodLabel
var _boss_mark: ColorRect
var _boss_tween: Tween
var _laser_label: Label
var _magnet_row: HBoxContainer
var _magnet_bar: ProgressBar
var _magnet_text: Label
var _lightning_row: HBoxContainer
var _lightning_bar: ProgressBar
var _mushroom: TextureRect     # съеденный утром гриб (Building/morning_treat.gd)
var _heart_tween: Tween
var _heart_lives: int  # сколько жизней было: сердечко бьётся, только когда их стало больше


func _ready() -> void:
	_outline_labels()
	health_bar.add_theme_stylebox_override("fill", _boss_style(Color(0.8, 0.16, 0.1)))
	Signals.diamond_changed.connect(_on_diamond_changed)
	Signals.gold_changed.connect(_on_gold_changed)
	Signals.player_health_changed.connect(_on_health_changed)
	Signals.player_died.connect(_on_died_changed)
	Signals.life_fill_changed.connect(_on_life_fill_changed)
	_setup_heart()
	Signals.skeleton_killed.connect(_on_skeleton_killed)
	Signals.mushroom_killed.connect(_on_mushroom_killed)
	Signals.shop_health_progress.connect(_on_shop_hearth_changed)
	Signals.boss_health_changed.connect(_on_boss_health_changed)
	Signals.horde_changed.connect(_on_horde_changed)
	Signals.laser_changed.connect(_on_laser_changed)
	Signals.red_changed.connect(_on_red_changed)
	healt_recarge()

func _process(_delta: float) -> void:
	_update_magnet()
	_update_lightning()

## Полоска молнии вверху справа, во второй строке — под здоровьем (слева там строка задания). Заполнилась — можно бить (W)
func _update_lightning() -> void:
	var hero = Signals.player
	var charge: float = hero.lightning_charge() if is_instance_valid(hero) else -1.0
	if charge < 0.0:
		if _lightning_row:
			_lightning_row.visible = false
		return
	if not _lightning_row:
		_build_lightning_row()
	_lightning_row.visible = true
	_lightning_bar.value = charge
	_lightning_row.modulate = Color.WHITE if charge >= 1.0 else Color(0.75, 0.75, 0.85, 0.75)

# Молния — в первой строке, перед здоровьем: вторая строка слева занята целью
func _build_lightning_row() -> void:
	_lightning_row = HBoxContainer.new()
	_lightning_row.add_theme_constant_override("separation", 8)
	var row: HBoxContainer = $MarginContainer/VBoxContainer/Row1
	row.add_child(_lightning_row)
	# Порядок справа: молния, магнит, здоровье
	row.move_child(_lightning_row, (_magnet_row if _magnet_row else health_text).get_index())
	var label := Label.new()
	label.text = "⚡ W"
	label.modulate = Color(0.5, 0.95, 1.0)  # обводка — из темы MarginContainer
	_lightning_row.add_child(label)
	_lightning_bar = ProgressBar.new()
	_lightning_bar.show_percentage = false
	_lightning_bar.max_value = 1.0
	_lightning_bar.step = 0.0
	_lightning_bar.custom_minimum_size = Vector2(120, 14)
	_lightning_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lightning_bar.add_theme_stylebox_override("background", _boss_style(Color(0.02, 0.04, 0.08, 0.7)))
	_lightning_bar.add_theme_stylebox_override("fill", _boss_style(Color(0.35, 0.85, 1.0)))
	_lightning_row.add_child(_lightning_bar)
	var gap := Control.new()  # отступ до числа здоровья
	gap.custom_minimum_size.x = 14.0
	_lightning_row.add_child(gap)

## Утренний гриб в первой строке, пока действует; null — прошёл
func show_mushroom(art: Texture2D) -> void:
	if not _mushroom:
		if art == null:
			return
		_mushroom = TextureRect.new()
		_mushroom.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_mushroom.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_mushroom.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_mushroom.custom_minimum_size = Vector2(38, 34)
		_mushroom.pivot_offset = Vector2(19, 17)
		var row: HBoxContainer = $MarginContainer/VBoxContainer/Row1
		row.add_child(_mushroom)
		row.move_child(_mushroom, (_lightning_row if _lightning_row else _magnet_row if _magnet_row else health_text).get_index())
	_mushroom.visible = art != null
	_mushroom.texture = art
	var tween := create_tween()
	tween.tween_property(_mushroom, "scale", Vector2.ONE, 0.6).from(Vector2.ONE * 1.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Полоска магнита в первой строке: сколько ещё монетки летят сами. В конце мигает
func _update_magnet() -> void:
	var left: float = Signals.player.magnet_left
	if not _magnet_row:
		if left <= 0.0:
			return
		_build_magnet_row()
	_magnet_row.visible = left > 0.0
	_magnet_bar.max_value = Signals.player.magnet_time
	_magnet_bar.value = left
	_magnet_text.text = str(ceili(left))
	_magnet_row.modulate.a = 0.35 if left < 4.0 and fmod(left, 0.5) < 0.25 else 1.0

func _build_magnet_row() -> void:
	_magnet_row = HBoxContainer.new()
	_magnet_row.add_theme_constant_override("separation", 8)
	var row: HBoxContainer = $MarginContainer/VBoxContainer/Row1
	row.add_child(_magnet_row)
	row.move_child(_magnet_row, health_text.get_index())  # между молнией и здоровьем
	_magnet_text = Label.new()
	_magnet_text.modulate = Color(1.0, 0.7, 0.45)
	_magnet_row.add_child(_magnet_text)
	_magnet_bar = ProgressBar.new()
	_magnet_bar.show_percentage = false
	_magnet_bar.step = 0.0
	_magnet_bar.custom_minimum_size = Vector2(120, 14)
	_magnet_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_magnet_bar.add_theme_stylebox_override("background", _boss_style(Color(0.05, 0.02, 0.03, 0.7)))
	_magnet_bar.add_theme_stylebox_override("fill", _boss_style(Color(0.95, 0.4, 0.25)))
	_magnet_row.add_child(_magnet_bar)
	var icon := TextureRect.new()
	icon.texture = Heart.ART[Heart.Kind.MAGNET]
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(34, 30)
	_magnet_row.add_child(icon)
	var gap := Control.new()  # отступ до числа здоровья
	gap.custom_minimum_size.x = 14.0
	_magnet_row.add_child(gap)

func _on_diamond_changed(d_value: int) -> void:
	diamond_count += d_value
	diamond.text = str(diamond_count)

func _on_red_changed(value: int) -> void:
	red_count += value
	red.text = str(red_count)

## Сколько в кошельке: "gold", "bones", "diamond" или "red"
func balance(money: String) -> int:
	return {"gold": gold_count, "bones": bones_bank_count, "diamond": diamond_count, "red": red_count}[money]

## Цена — словарь вроде {"gold": 370, "red": 1}, см. Balance.cost()
func can_pay(cost: Dictionary) -> bool:
	return cost.keys().all(func(money): return balance(money) >= cost[money])

func pay(cost: Dictionary) -> bool:
	if not can_pay(cost):
		return false
	gold_count -= cost.get("gold", 0)
	bones_bank_count -= cost.get("bones", 0)
	diamond_count -= cost.get("diamond", 0)
	red_count -= cost.get("red", 0)
	gold.text = str(gold_count)
	bones_bank.text = str(bones_bank_count)
	diamond.text = str(diamond_count)
	red.text = str(red_count)
	return true

func try_spend_skill(cost: int) -> bool:
	if skill_count < cost:
		return false
	skill_count -= cost
	skill.text = str(skill_count)
	return true

## Значок лазера рядом со звёздами: скрыт без дара, тусклый без заряда
func _on_laser_changed(unlocked: bool, charged: bool, spare: int) -> void:
	if not _laser_label:
		_laser_label = Label.new()
		skill.add_sibling(_laser_label)
	_laser_label.text = "  ⚡ E" + (" +%d" % spare if spare > 0 else "")
	_laser_label.visible = unlocked
	_laser_label.modulate = Color(0.4, 0.9, 1.0) if charged or spare > 0 else Color(0.5, 0.5, 0.5, 0.5)

## Большая полоса босса сверху: появляется с боссом, прячется, когда здоровье 0
func _on_boss_health_changed(value: int, max_value: int) -> void:
	if not _boss_box:
		_build_boss_bar()
	_boss_title.text = boss_title
	_boss_mark.visible = true
	var fresh := not _boss_box.visible
	_boss_box.visible = value > 0
	_boss_bar.max_value = max_value
	_boss_trail.max_value = max_value
	_boss_bar.value = value
	_boss_value.text = "%d / %d" % [value, max_value]
	if _boss_tween:
		_boss_tween.kill()
	if fresh or value > _boss_trail.value:
		_boss_trail.value = value
		return
	_boss_tween = create_tween()
	_boss_tween.tween_interval(0.35)
	_boss_tween.tween_property(_boss_trail, "value", value, 0.45)

# Та же полоса после гибели Короля показывает, сколько его войска ещё живо
func _on_horde_changed(left: int, total: int) -> void:
	_on_boss_health_changed(left, total)
	_boss_title.text = "💀 Войско Короля 💀"
	_boss_mark.visible = false

func _build_boss_bar() -> void:
	_boss_box = Control.new()
	_boss_box.visible = false
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boss_box)
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_box.offset_left = -420.0
	_boss_box.offset_right = 420.0
	_boss_box.offset_top = 84.0
	_boss_box.offset_bottom = 118.0
	_boss_trail = _add_boss_layer(_boss_style(Color(0.05, 0.02, 0.03, 0.9)), _boss_style(Color(1.0, 0.85, 0.55)))
	_boss_bar = _add_boss_layer(StyleBoxEmpty.new(), _boss_style(Color(0.78, 0.1, 0.08)))
	# Засечка посередине: здесь Король впадает в ярость
	var mark := ColorRect.new()
	mark.color = Color(0.78, 0.58, 0.22, 0.8)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_child(mark)
	mark.position = Vector2(419, 3)
	mark.size = Vector2(2, 28)
	_boss_mark = mark
	var frame := _boss_style(Color.TRANSPARENT)
	frame.border_color = Color(0.78, 0.58, 0.22)
	frame.set_border_width_all(3)
	var border := Panel.new()
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.add_theme_stylebox_override("panel", frame)
	_boss_box.add_child(border)
	border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := WoodLabel.new()
	title.letter_size = 28
	_boss_title = title
	_boss_box.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.offset_top = -54.0
	title.offset_bottom = -8.0
	_boss_value = _add_boss_label(18, Color(1.0, 0.95, 0.9))

func _boss_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(6)
	return style

func _add_boss_layer(back: StyleBox, fill: StyleBox) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.step = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	_boss_box.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return bar

func _add_boss_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.0, 0.0))
	label.add_theme_constant_override("outline_size", 7)
	_boss_box.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return label
## Короткая подсказка под верхней строкой HUD
func hint(text: String, hold: float = 1.2) -> void:
	if not _hint_label:
		_hint_label = WoodLabel.new()
		_hint_label.carved = false
		_hint_label.on_board = true
		_hint_label.tint = Wood.CREAM
		_hint_label.letter_size = 27
		add_child(_hint_label)
		_hint_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint_label.position.y = 130.0 if _boss_box and _boss_box.visible else 85.0  # не под полосой босса
	_hint_label.text = text
	_hint_label.modulate.a = 1.0
	if _hint_tween:
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_interval(hold)
	_hint_tween.tween_property(_hint_label, "modulate:a", 0.0, 0.5)

func _on_gold_changed(g_value: int) -> void:
	gold_count += g_value
	gold.text = str(gold_count)

func _on_health_changed(h_value: int) -> void:
	health_bar.value = h_value
	health_text.text = str(h_value)

func _shop_hearth(sh_value):
	shop_bar.value = sh_value

func _on_died_changed(di_value: int) -> void:
	_on_life_fill_changed(Signals.player.life_fill)
	if di_value == 0:
		lives_text.text = ""
	else:
		lives_text.text = str(di_value)
		healt_recarge()

## Лавка ушла: её полоска больше не нужна
func hide_shop() -> void:
	shop_bar.get_parent().hide()

func _on_shop_hearth_changed(value: int):
	shop_bar.value = value
	shop_health_text.text = str(value)

## Скелет убит: +5 костей, каждые 10 убийств → +1 Skill
func _on_skeleton_killed() -> void:
	killed_count += 1
	killed.text = str(killed_count)
	bones_bank_count += Balance.SKELETON_BONES + extra_bones
	bones_bank.text = str(bones_bank_count)
	skeleton_kill_count += 1
	if skeleton_kill_count % 10 == 0:
		skill_count += 1
		skill.text = str(skill_count)

## Гриб убит: +1 Skill
func _on_mushroom_killed() -> void:
	killed_count += 1
	killed.text = str(killed_count)
	skill_count += 1
	skill.text = str(skill_count)

func healt_recarge():
	var value = Signals.player.max_health
	health_bar.max_value = value
	health_bar.value = value
	health_text.text = str(value)
	var s_value = Signals.shop.health
	shop_bar.max_value = Signals.shop.max_value_health  # не текущее: иначе после потери жизни полоса кажется полной
	shop_bar.value = s_value
	shop_health_text.text = str(s_value)
	
func load_state(data: Dictionary) -> void:
	gold_count       = data.get("gold",       0)
	diamond_count    = data.get("diamond",    0)
	killed_count     = data.get("killed",     0)
	bones_bank_count = data.get("bones_bank", 0)
	skill_count      = data.get("skill",      0)
	red_count        = data.get("red",        0)

	gold.text        = str(gold_count)
	diamond.text     = str(diamond_count)
	killed.text      = str(killed_count)
	bones_bank.text  = str(bones_bank_count)
	skill.text       = str(skill_count)
	red.text         = str(red_count)

# ─── Сердечко-стакан ─────────────────────────────────────────────────────────

func _setup_heart() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://UI/Hud/heart_fill.gdshader")
	heart.material = material
	heart.pivot_offset = heart.custom_minimum_size / 2.0
	_set_heart_level(0.0)
	_heart_lives = Signals.player.lives

func _set_heart_level(level: float) -> void:
	heart.material.set_shader_parameter("level", level)

## Плавно доливает сердечко. Новая жизнь: наполняется доверху, бьётся и пустеет
func _on_life_fill_changed(fill: float) -> void:
	var now: float = heart.material.get_shader_parameter("level")
	if _heart_tween:
		_heart_tween.kill()
	heart.scale = Vector2.ONE
	_heart_tween = create_tween()
	if Signals.player.lives > _heart_lives:
		_heart_tween.tween_method(_set_heart_level, now, 1.0, 0.3)
		_heart_tween.tween_property(heart, "scale", Vector2.ONE * 1.35, 0.15)
		_heart_tween.tween_property(heart, "scale", Vector2.ONE, 0.25)
		now = 1.0
	_heart_lives = Signals.player.lives
	if Signals.player.lives >= Signals.player.max_lives:
		fill = 1.0  # жизней максимум — сердечко остаётся полным
	_heart_tween.tween_method(_set_heart_level, now, fill, 0.6)

# Тёмная обводка: мелкие цифры читаются и на дневном небе, и на ночном лесу
func _outline_labels() -> void:
	var style := Theme.new()
	style.set_constant("outline_size", "Label", 5)
	style.set_color("font_outline_color", "Label", Color(0.02, 0.03, 0.06, 0.9))
	$MarginContainer.theme = style
