## HUD: прогресс костей к переходу, здоровье, жизни, тачка, золото и уровень.
## Подписывается на Events-сигналы и обновляет UI-элементы при каждом изменении.
extends CanvasLayer

@onready var level_value       = $MarginContainer/VBoxContainer/Row1/LevelValue
@onready var gold              = $MarginContainer/VBoxContainer/Row1/Gold
@onready var diamond           = $MarginContainer/VBoxContainer/Row1/Diamond
@onready var tokens            = $MarginContainer/VBoxContainer/Row1/Tokens
@onready var bones_bank        = $MarginContainer/VBoxContainer/Row1/BonesBank
@onready var skill             = $MarginContainer/VBoxContainer/Row1/Skill
@onready var killed            = $MarginContainer/VBoxContainer/Row1/Killed
@onready var health_bar        = $MarginContainer/VBoxContainer/Row1/HealthBar
@onready var health_text       = $MarginContainer/VBoxContainer/Row1/HpValue
@onready var lives_text        = $MarginContainer/VBoxContainer/Row1/HeartBox/LivesCount
@onready var shop_bar          = $MarginContainer/VBoxContainer2/Row2/ShoptBar
@onready var shop_health_text  = $MarginContainer/VBoxContainer2/Row2/ShopHealth

var gold_count: int         = 0
var diamond_count: int      = 0
var killed_count: int       = 0
var bones_bank_count: int   = 0
var skill_count: int        = 0
var skeleton_kill_count: int = 0  # для отсчёта каждых 10 скелетов


func _ready() -> void:
	Signals.diamond_changed.connect(_on_diamond_changed)
	Signals.gold_changed.connect(_on_gold_changed)
	Signals.player_health_changed.connect(_on_health_changed)
	Signals.player_died.connect(_on_died_changed)
	Signals.skeleton_killed.connect(_on_skeleton_killed)
	Signals.mushroom_killed.connect(_on_mushroom_killed)
	Signals.shop_health_progress.connect(_on_shop_hearth_changed)
	healt_recarge()

func _on_diamond_changed(d_value: int) -> void:
	diamond_count += d_value
	diamond.text = str(diamond_count)

func _on_gold_changed(g_value: int) -> void:
	gold_count += g_value
	gold.text = str(gold_count)

func _on_health_changed(h_value: int) -> void:
	health_bar.value = h_value
	health_text.text = str(h_value)

func _shop_hearth(sh_value):
	shop_bar.value = sh_value

func _on_died_changed(di_value: int) -> void:
	if di_value == 0:
		lives_text.text = ""
	else:
		lives_text.text = str(di_value)
		healt_recarge()

func _on_shop_hearth_changed(value: int):
	shop_bar.value = value
	shop_health_text.text = str(value)

## Скелет убит: +5 костей, каждые 10 убийств → +1 Skill
func _on_skeleton_killed() -> void:
	killed_count += 1
	killed.text = str(killed_count)
	bones_bank_count += 5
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
	shop_bar.max_value = s_value
	shop_bar.value = s_value
	shop_health_text.text = str(s_value)
	
