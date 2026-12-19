extends Node2D
## Живая лавка: мерцают фонари, торговец покачивается за прилавком.

@onready var keeper: Sprite2D = $Keeper
@onready var light: Sprite2D = $Light
@onready var _keeper_y: float = keeper.position.y

var _time: float = 0.0

func _process(delta: float) -> void:
	_time += delta
	keeper.position.y = _keeper_y + sin(_time * 1.8) * 1.5
	# Две несовпадающие волны дают неровное, «живое» пламя
	light.modulate.a = 0.88 + sin(_time * 7.0) * 0.06 + sin(_time * 11.3) * 0.06
