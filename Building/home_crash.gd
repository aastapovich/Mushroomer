extends Node2D

@onready var home_light: Node2D = $HomeLight
@onready var wood_light: Node2D = $WoodLight
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var smoke: CPUParticles2D = $Smoke/Smoke
@onready var home: Sprite2D = $Home
@onready var sprite: Sprite2D = $Sprite
@onready var sparks: CPUParticles2D = $Sparks


func _ready() -> void:
	home_light.add_to_group("entity_lights")
	wood_light.add_to_group("entity_lights")
	home.visible = false
	sprite.visible = false
	smoke.emitting = false
	sparks.emitting = false

func _on_zone_visuals():
	animated_sprite_2d.play("Flame")
	home.visible = true
	sprite.visible = true
	smoke.emitting = true
	sparks.emitting = true

func _off_zone_visuals():
	animated_sprite_2d.stop()
	home.visible = false
	sprite.visible = false
	smoke.emitting = false
	sparks.emitting = false

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body == Signals.player:
		_on_zone_visuals()

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body == Signals.player:
		_off_zone_visuals()
