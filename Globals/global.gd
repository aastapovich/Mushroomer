extends Node
var sceleton_count: int
var load_on_start: bool = false  # загрузить сохранение сразу после перезапуска сцены
var difficulty: float = 1.0      # сила врагов сегодня, 1.0 — обычная (считает game.gd)
var intro_seen: bool = false     # предыстория уже показана: после поражения не повторяем
var only_lesson: bool = false    # из меню позвали один урок: потом снова в меню
var level: int = Levels.MEDIUM   # выбранная сложность (levels.gd)
var day: int = 1                 # какой сегодня день (считает game.gd)
var road_loot := {}              # что Лукьян собрал, пока шёл за лавкой: с этим он приходит на второй уровень

# Ночь (DirectionalLight2D) затемняет и надписи. Всем элементам интерфейса, даже
# созданным на ходу, даём материал, на который освещение не действует
var _ui_material := CanvasItemMaterial.new()

# Кадр 1280×720 виден целиком на любом экране. Шире 16:9 — видно больше леса по сторонам,
# выше (16:10, 4:3) — больше неба, земля всегда у нижнего края (forest_bg.gd, main.gd).
# Чёрные поля остаются только за пределами от 4:3 до 32:9: дальше лес не нарисован
const VIEW := Vector2i(1280, 720)
const VIEW_MAX := Vector2i(2560, 960)

func _fit_screen() -> void:
	var window := get_tree().root
	if window.size.x <= 0 or window.size.y <= 0:
		return  # окно свёрнуто
	var shape := float(window.size.x) / window.size.y
	var view := VIEW
	var aspect := Window.CONTENT_SCALE_ASPECT_EXPAND
	if shape > float(VIEW_MAX.x) / VIEW.y:
		view.x = VIEW_MAX.x
		aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	elif shape < float(VIEW.x) / VIEW_MAX.y:
		view.y = VIEW_MAX.y
		aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	if window.content_scale_aspect != aspect:
		window.content_scale_aspect = aspect
	if window.content_scale_size != view:
		window.content_scale_size = view

## На сколько экран сейчас больше кадра 1280×720
func extra_view() -> Vector2:
	return (get_tree().root.get_visible_rect().size - Vector2(VIEW)).max(Vector2.ZERO)

func _enter_tree() -> void:
	Lang.start()
	Tuning.start()
	Hand.start()
	get_tree().root.size_changed.connect(_fit_screen)
	_fit_screen()
	_ui_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	get_tree().node_added.connect(_keep_ui_bright)
	add_child(Sounds.new())
	add_child(Juice.new())

func _exit_tree() -> void:
	Hand.save()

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
