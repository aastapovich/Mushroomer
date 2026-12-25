extends Node
# Снимает меню и игру при заданном размере окна: -- out=папка name=имя [full]

var out := ""
var tag := ""
var full := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("name="): tag = a.substr(5)
		if a == "full": full = true
		if a == "max": get_tree().root.mode = Window.MODE_MAXIMIZED
	_go.call_deferred()

func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	await _wait(0.5)
	tree.change_scene_to_file("res://UI/MainMenu/main.tscn")
	await _wait(1.5)
	await _shot("menu")
	Global.intro_seen = true
	tree.change_scene_to_file("res://game.tscn")
	await _wait(4.0)
	await _shot("game")
	if full:
		tree.root.mode = Window.MODE_FULLSCREEN
	Signals.player.position.x = 2600.0
	# Полоски молнии и магнита вверху: молния заряжена наполовину
	Signals.player.unlock_laser()
	Signals.player.notify_laser()
	Signals.player.lightning_left = Signals.player.lightning_cooldown * 0.5
	Signals.player.magnet_left = Signals.player.magnet_time
	await _wait(2.0)
	await _shot("walk")
	tree.current_scene.set_night(false, 0.1)
	tree.current_scene._sky._day_time = 90.0
	Signals.player.position.x = -4400.0
	await _wait(2.0)
	await _shot("day")
	tree.current_scene.open_trade()
	await _wait(1.0)
	await _shot("trade")
	tree.quit()

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true).timeout

func _shot(what: String) -> void:
	RenderingServer.force_draw()  # окно могут закрыть другие окна: сам кадр тогда не рисуется
	var root := get_tree().root
	print("%s %s window=%s mode=%s scale_size=%s visible=%s tex=%s" % [tag, what, root.size, root.mode,
		root.content_scale_size, root.get_visible_rect().size, root.get_texture().get_size()])
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, what])
