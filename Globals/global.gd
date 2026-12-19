extends Node
var sceleton_count: int
var load_on_start: bool = false  # загрузить сохранение сразу после перезапуска сцены
var difficulty: float = 1.0      # сила врагов сегодня, 1.0 — обычная (считает game.gd)
var intro_seen: bool = false     # предыстория уже показана: после поражения не повторяем
var learned := {}                # пройденные подсказки обучения (tutorial.gd)

# Ночь (DirectionalLight2D) затемняет и надписи. Всем элементам интерфейса, даже
# созданным на ходу, даём материал, на который освещение не действует
var _ui_material := CanvasItemMaterial.new()

func _enter_tree() -> void:
	_ui_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	get_tree().node_added.connect(_keep_ui_bright)
	add_child(Sounds.new())

func _keep_ui_bright(node: Node) -> void:
	if node is Control and node.material == null:
		node.material = _ui_material

# Добавляет клавишу по умолчанию, если действия нет в Input Map
func ensure_key(action: String, keycode: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	InputMap.action_add_event(action, key)
