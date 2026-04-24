extends Node2D

var speed = 40
var bg_scroll = preload("res://BG/bg.tscn")

func _ready() -> void:
	var bg = bg_scroll.instantiate()
	add_child(bg)
	process_mode = Node.PROCESS_MODE_ALWAYS
	$CanvasLayer/Start.grab_focus()
	
func _process(delta: float) -> void:
	position.x -= speed * delta

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://game.tscn")
