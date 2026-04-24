extends Parallax2D
@onready var light_1 = $Layer_4/Light_1
@onready var light_2 = $Layer_7/Light_1
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	light_1.add_to_group("bg_lights")
	light_2.add_to_group("bg_lights")
