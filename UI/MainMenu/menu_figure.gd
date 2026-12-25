class_name MenuFigure
extends RefCounted
## Герой или враг для меню — только внешний вид: без своих скриптов фигура стоит и дышит.

static func add(parent: Node, scene: PackedScene, zoom: float, side := 1.0) -> Node2D:
	var figure: Node2D = scene.instantiate()
	figure.set_script(null)
	for extra in figure.find_children("*", "", true, false):
		if not is_instance_valid(extra):
			continue  # ушёл вместе с родителем
		if extra.name == "Mob_health":
			extra.free()
		elif extra is Area2D:
			extra.monitoring = false
			extra.monitorable = false
		elif extra is Camera2D:
			extra.enabled = false
		elif extra is Light2D or extra is LightOccluder2D:
			extra.hide()  # их двигает скрипт гриба: спрятать можно, убрать нельзя
	figure.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(figure)
	figure.scale = Vector2(side, 1.0) * zoom
	figure.modulate = Color.WHITE
	figure.get_node("AnimatedSprite2D").modulate = Color.WHITE
	figure.get_node("AnimationPlayer").play("Idle")
	return figure
