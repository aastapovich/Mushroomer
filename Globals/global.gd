extends Node
var sceleton_count: int
var load_on_start: bool = false  # загрузить сохранение сразу после перезапуска сцены
var difficulty: float = 1.0      # сила врагов сегодня, 1.0 — обычная (считает game.gd)
var intro_seen: bool = false     # предыстория уже показана: после поражения не повторяем
var level: int = Levels.MEDIUM   # выбранная сложность (levels.gd)
var day: int = 1                 # какой сегодня день (считает game.gd)
var learned := {}                # пройденные подсказки обучения (tutorial.gd)

# Ночь (DirectionalLight2D) затемняет и надписи. Всем элементам интерфейса, даже
# созданным на ходу, даём материал, на который освещение не действует
var _ui_material := CanvasItemMaterial.new()

# Картинка всегда 720 в высоту и растягивается под окно, а в ширину видно столько леса,
# сколько влезает: от 16:9 до 21:9. На остальных экранах по краям тонкие чёрные поля
const VIEW_HEIGHT := 720.0
const VIEW_WIDTH_MIN := 1280.0
const VIEW_WIDTH_MAX := 1728.0   # шире нельзя: в небе появится вторая луна

func _fit_screen() -> void:
	var window := get_tree().root
	if window.size.y <= 0:
		return  # окно свёрнуто
	var width := clampf(VIEW_HEIGHT * window.size.x / window.size.y, VIEW_WIDTH_MIN, VIEW_WIDTH_MAX)
	var view := Vector2i(roundi(width), int(VIEW_HEIGHT))
	if window.content_scale_size != view:
		window.content_scale_size = view

func _enter_tree() -> void:
	get_tree().root.size_changed.connect(_fit_screen)
	_fit_screen()
	_ui_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	get_tree().node_added.connect(_keep_ui_bright)
	add_child(Sounds.new())
	add_child(Juice.new())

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
