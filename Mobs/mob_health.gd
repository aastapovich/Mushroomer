extends Node2D

signal no_health()
signal damage_received()

@onready var health_bar = $HealthBar

var health = 150:
	set(value):
		health = value
		health_bar.value = health
		if health <= 0:
			health_bar.visible = false
		else:
			health_bar.visible = true

func _ready() -> void:
	health_bar.visible = false
	health_bar.max_value = health


func take_damage(player_damage):
	health -= player_damage
	if health <= 0:
		health = 0
		emit_signal("no_health")
	else :
		emit_signal("damage_received")


## Новый запас здоровья. Полученный урон остаётся
func set_max(value: int) -> void:
	var lost: float = health_bar.max_value - health
	var was_visible: bool = health_bar.visible
	health_bar.max_value = value
	health = maxi(roundi(value - lost), 1)
	health_bar.visible = was_visible

func reset() -> void:
	health = health_bar.max_value
	health_bar.visible = false
	
