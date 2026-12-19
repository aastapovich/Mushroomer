extends Area2D

@export var home_hearth: int         = 1000   # Здоровье Магазина
@export var home_remote: int         = 1      # Количество восстанавливаемого здоровья за один раз
@export var home_remote_timer: float = 0.5    # Время последующего восстановления

@onready var  animation = $AnimationPlayer
@onready var damage_text_health = $Progress/DamageText
@onready var timer = $AddHealth
@onready var ligth = $Light
 

var health = home_hearth:
	set(value):
		if is_destroyed:
			return
		health = maxi(value, 0)
		Signals.shop_health_progress.emit(health)
		if health == 0:
			is_destroyed = true
			Signals.shop_destroyed.emit()

var is_destroyed: bool = false


var max_value_health: int

func _ready() -> void:
	Signals.shop = self
	#ligth.add_to_group("entity_lights")
	timer.wait_time = home_remote_timer
	max_value_health = health
	damage_text_health.modulate.a = 255

# Сердечко с домиком: не больше полного здоровья
func repair(amount: int) -> void:
	health = mini(health + amount, max_value_health)

func animation_text(damge):
	damage_text_health.text = str(damge)
	animation.play("TextVisual")
	
func _on_add_health_timeout() -> void:
	if health  < max_value_health:
		health += home_remote
	else:
		health = max_value_health	
		damage_text_health.text = ""
