class_name FarewellScene
extends Cutscene
## Финал «Проводить лавку»: рассвет, лавка встаёт на курьи ножки и уходит в лес,
## роняя монеты, а Лукьян остаётся один. Потом «Конец» и главное меню. Тексты — Story.FAREWELL_SCENE.

const MENU := "res://UI/MainMenu/main.tscn"
const HERO_GAP := 260.0        # где герой стоит слева от лавки
const PACE := 90.0             # как быстро уходит лавка
const COIN_EVERY := Vector2(0.5, 1.3)  # раз в сколько секунд роняет монету
const BOB := 10.0              # на сколько лавка качается на ходу

var game: Node2D
var _hero: CharacterBody2D
var _shop: Node2D
var _walking: bool = false
var _time: float = 0.0
var _coin_left: float = 1.0

func _ready() -> void:
	super._ready()
	_hero = game.player
	_shop = Signals.shop
	_play()

func _play() -> void:
	await fade(1.0, 0.8)
	_clear_stage()
	var text: Array = Story.FAREWELL_SCENE
	_hero.global_position.x = _shop.global_position.x - HERO_GAP
	_hero.velocity = Vector2.ZERO
	_hero.anim.flip_h = false
	_hero.get_node("Camera2D").reset_smoothing()
	game.set_night(false, 5.0)
	await fade(0.0, 1.2)
	# 1. Рассвет, тишина
	say(text[0])
	if await hold(4.0):
		# 2. «Ну вот и всё…» — лавка скрипит
		say(text[1])
		Sounds.play("Лавка_скрип", _shop.global_position, 0.05)
		if await hold(3.5):
			# 3. Лавка встаёт на курьи ножки
			say(text[2])
			await _shop.stand_up()
			if await hold(3.0):
				# 4. И уходит, роняя монеты
				_go()
				say(text[3])
				if await hold(4.5):
					_hero.puppet_walk = 1.0  # пару шагов вдогонку
					await hold(1.4)
					_hero.puppet_walk = 0.0
					# 5. Гриб подмигнул
					if await hold(1.5):
						say(text[4])
						await hold(5.0)
	skipped = false  # «Конец» показываем и после Esc
	await fade(1.0, 1.0)
	clear_caption()
	_hint.hide()
	var title := Wood.text(_black, Story.THE_END, 72, Wood.GOLD)
	title.add_theme_font_override("font", Wood.TITLE_FONT)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(title, "modulate:a", 1.0, 1.0)
	tween.tween_interval(2.5)
	await tween.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU)

# В кадре только герой и лавка: мобы, монеты и дома замирают и прячутся
func _clear_stage() -> void:
	for node in game.get_node("Mobs").get_children():
		if node is CanvasItem:
			node.visible = false
		node.process_mode = Node.PROCESS_MODE_DISABLED
	for house in ["House/MonsterHouse", "House/MonsterHouse2"]:
		if game.has_node(house):
			game.get_node(house).process_mode = Node.PROCESS_MODE_DISABLED
	_shop.get_node("Progress").hide()
	_hero.poison_left = 0.0
	_hero.rig.modulate = Color.WHITE

func _go() -> void:
	var legs: ChickenLegs = _shop.legs
	legs.facing = 1.0
	legs.walking = true
	legs.stomped.connect(_on_stomp)
	_walking = true

func _process(delta: float) -> void:
	if not _walking:
		return
	_time += delta
	_shop.global_position.x += PACE * delta
	_shop.legs.lift = ChickenLegs.STAND + sin(_time * TAU / (ChickenLegs.STEP_TIME * 2.0)) * BOB
	_coin_left -= delta
	if _coin_left <= 0.0:
		_coin_left = randf_range(COIN_EVERY.x, COIN_EVERY.y)
		Gold.spawn(game.get_node("Mobs"), _shop.global_position + Vector2(-60.0, -40.0), 1, 60.0, 180.0)

func _on_stomp(at: Vector2) -> void:
	Sounds.play("Лавка_шаг", at, 0.08)
	Juice.spray(at, Spray.DUST, 6, Vector2.UP)
	Juice.shake_at(at, 0.06)
