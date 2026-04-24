extends Node2D

signal no_health()
signal damage_received()

@onready var health_bar = $HealthBar
@onready var health_text = $HealthText
@onready var animation = $AnimationPlayer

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
	health_text.modulate.a = 0


func take_damage(player_damage):
	health -= player_damage
	health_text.text = str(player_damage)
	animation.stop()
	animation.play("TextVisual")
	if health <= 0:
		health = 0
		emit_signal("no_health")
	else :
		emit_signal("damage_received")


func reset() -> void:
	health = health_bar.max_value
	health_bar.visible = false
	
