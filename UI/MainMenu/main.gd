extends Node2D

var speed = 40
var bg_scroll = preload("res://BG/bg.tscn")

func _ready() -> void:
	var bg = bg_scroll.instantiate()
	add_child(bg)
	process_mode = Node.PROCESS_MODE_ALWAYS
	$CanvasLayer/Start.grab_focus()
	Sounds.music("Музыка_день")
	Sounds.ambient("")
	
func _process(delta: float) -> void:
	position.x -= speed * delta

func _on_settings_pressed() -> void:
	SettingsScreen.open(self, $CanvasLayer, $CanvasLayer/Settings)

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_start_pressed() -> void:
	Global.intro_seen = false
	get_tree().change_scene_to_file("res://game.tscn")
