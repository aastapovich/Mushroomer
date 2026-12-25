class_name IntroScene
extends Cutscene
## Заставка перед первым днём. Сначала изба: Лукьян дома за столом решает сходить по грибы (izba.gd).
## Потом прямо в лесу игры: Лукьян бредёт в сумерках, забредает
## в туман грибницы, за ним увязываются скелеты, и он выходит к лавке. Тексты — Story.INTRO_SCENE.
## Потом всё возвращается как было: утро первого дня, герой у лавки.

const START_X := -2950.0       # где идёт в первом кадре
const MUSHROOMS_X := -1760.0   # грибница только для заставки: настоящие вырастут со 2-го дня
const SHOP_WALK := -600.0      # откуда подходит к лавке
const STOP_X := -210.0         # где останавливается
const FOLLOWERS := [560.0, 680.0, 800.0]  # на сколько отстают скелеты
const POISON := Color(0.55, 1.0, 0.4)        # ядовито-зелёные строки на чёрном, цвет края грибницы
const POISON_GLOW := Color(0.2, 0.85, 0.25)  # их свечение
const LEAVE_LETTERS := 68                    # размер этих строк
const HAZE_PUFFS := 7                        # клубов в дымке за ними

var game: Node2D
var _hero: CharacterBody2D
var _home: Vector2
var _patch: Mycelium
var _bones: Array[Node2D] = []
var _stashed: Array[Node] = []   # спрятанные враги: вернуть и показать
var _asleep: Array[Node] = []    # дома: только разбудить, видны они станут в свой день

func _ready() -> void:
	super._ready()
	_hero = game.player
	_home = _hero.global_position
	_play()

func _play() -> void:
	_stash()
	_black.color.a = 1.0
	_patch = Mycelium.new()
	_patch.game = game
	_patch.position = Vector2(MUSHROOMS_X, Gib.GROUND)
	game.get_node("House").add_child(_patch)
	game.get_node("House").move_child(_patch, 0)
	await _at_home()
	if not skipped:
		await _shots()
	await fade(1.0, 0.8)
	_restore()
	close()

# Изба закрывает собой лес, но лежит под чёрными полосами
func _at_home() -> void:
	var izba := Izba.new()
	izba.hour = game.level_number
	add_child(izba)
	move_child(izba, 0)
	await fade(0.0, 1.2)
	await izba.play(self)
	if not skipped:
		# стемнело — и только тогда слышно, как он встал, прошёл по избе и вышел
		izba.hush(4.0)
		await fade(1.0, 1.2)
		await _leave()
	_black.color.a = 1.0
	izba.queue_free()

# За кадром: шаги, дверь со скрипом открылась, на дворе залаяла собака, дверь хлопнула, а собака лает дальше.
# На чёрном — две строки (Story.LEAVE_SCENE) в зелёной дымке: первая под шаги, вторая — как хлопнет дверь.
# Пробел — к следующему звуку
func _leave() -> void:
	var haze := _haze()
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 60.0
	box.offset_right = -60.0
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 22)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)  # поверх чёрного и дымки
	# каждая строка — в одну строку: длинные (по-английски) мельчают, обе одинаково
	var letters := LEAVE_LETTERS
	var room := get_viewport().get_visible_rect().size.x - 200.0
	for words in Story.LEAVE_SCENE:
		var wide := Wood.TEXT_FONT.get_string_size(atr(words), HORIZONTAL_ALIGNMENT_LEFT, -1, LEAVE_LETTERS).x
		letters = mini(letters, int(LEAVE_LETTERS * minf(1.0, room / wide)))
	var lines: Array[Label] = []
	for words in Story.LEAVE_SCENE:
		var line := Wood.text(box, words, letters, POISON)
		line.add_theme_font_override("font", Wood.TEXT_FONT)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # на всякий случай: за край не вылезет
		line.add_theme_color_override("font_shadow_color", Color(POISON_GLOW, 0.45))  # светится, как туман грибницы
		line.add_theme_constant_override("shadow_offset_x", 0)
		line.add_theme_constant_override("shadow_offset_y", 0)
		line.add_theme_constant_override("shadow_outline_size", 22)
		line.modulate.a = 0.0  # место занято сразу: первая строка не прыгает, когда выйдет вторая
		lines.append(line)
	# [звук, сколько ждать после него, какая строка появляется (-1 — никакая), насколько сгущается дымка]
	var parts := [
		["Шаги_изба", 1.0, 0, 0.6],         # два шага до двери
		["Дверь_открылась", 2.0, -1, -1.0],  # долгий скрип: громкий до 1,9 с
		["Собака", 0.6, -1, -1.0],           # залаяла, как только дверь открылась
		["Дверь_закрылась", 2.0, 1, 1.0],    # хлопнула, а собака ещё лает
	]
	for part in parts:
		Sounds.ui(part[0])
		if part[2] >= 0:
			create_tween().tween_property(lines[part[2]], "modulate:a", 1.0, 0.7)
		if part[3] >= 0.0:
			create_tween().tween_property(haze, "modulate:a", part[3], 1.2)
		if not await hold(part[1]):
			break
	if not skipped:
		var away := create_tween().set_parallel(true)
		away.tween_property(box, "modulate:a", 0.0, 0.6)
		away.tween_property(haze, "modulate:a", 0.0, 0.6)
		await away.finished
	box.queue_free()
	haze.queue_free()

# Мягкая зелёная дымка за строками: клубы медленно плывут и дышат. Сначала не видна
func _haze() -> Control:
	var haze := Control.new()
	haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	haze.modulate.a = 0.0
	add_child(haze)
	for i in HAZE_PUFFS:
		var puff := TextureRect.new()
		puff.texture = GasCloud.soft_circle()
		puff.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		puff.stretch_mode = TextureRect.STRETCH_SCALE
		puff.mouse_filter = Control.MOUSE_FILTER_IGNORE
		puff.modulate = Color(Mycelium.GREENS[i % Mycelium.GREENS.size()], randf_range(0.16, 0.28))
		var half := Vector2(randf_range(220.0, 360.0), randf_range(110.0, 170.0))
		var at := Vector2(lerpf(-420.0, 420.0, i / float(HAZE_PUFFS - 1)) + randf_range(-60.0, 60.0), randf_range(-70.0, 70.0))
		puff.set_anchors_preset(Control.PRESET_CENTER)  # от середины экрана: на широком экране дымка тоже посередине
		puff.offset_left = at.x - half.x
		puff.offset_right = at.x + half.x
		puff.offset_top = at.y - half.y
		puff.offset_bottom = at.y + half.y
		haze.add_child(puff)
		var drift := Vector2(randf_range(-70.0, 70.0), randf_range(-30.0, 30.0))
		var time := randf_range(3.0, 5.0)
		var swim := haze.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		swim.tween_property(puff, "position", drift, time).as_relative()
		swim.tween_property(puff, "position", -drift, time).as_relative()
	return haze

func _shots() -> void:
	var text: Array = Story.INTRO_SCENE
	# 1. Сумерки, Лукьян бредёт с пустой корзиной
	game.set_night(false, 0.0)
	_cut(START_X)
	_hero.puppet_walk = 1.0
	await fade(0.0, 1.0)
	game.set_night(true, 9.0)
	say(text[0])
	if not await hold(6.5):
		return
	# 2. Ночь. Впереди светятся грибы
	await fade(1.0)
	game.set_night(true, 0.0)
	_cut(MUSHROOMS_X - 520.0)
	await fade(0.0)
	say(text[1])
	if not await hold(5.0):
		return
	# 3. Туман: герой зеленеет и еле идёт
	say(text[2])
	if not await hold(5.0):
		return
	# 4. Сзади загораются красные глаза
	for gap in FOLLOWERS:
		_bones.append(_follower(_hero.global_position.x - gap))
	say(text[3])
	if not await hold(1.2):
		return
	_hero.puppet_walk = 0.0
	_hero.anim.flip_h = true  # оглянулся
	if not await hold(1.6):
		return
	_hero.puppet_walk = 1.0
	if not await hold(3.5):
		return
	# 5. Лавка, лавочник в окне. Скелеты подходят следом
	await fade(1.0)
	_cut(SHOP_WALK)
	for i in _bones.size():
		_bones[i].global_position.x = SHOP_WALK - 300.0 - i * 100.0  # горят глазами у края экрана
	await fade(0.0)
	say(text[4])
	var walk := create_tween()
	walk.tween_interval((STOP_X - SHOP_WALK) / _hero.speed)
	walk.tween_callback(func(): _hero.puppet_walk = 0.0)
	await hold(7.0)

# Переход к новому кадру: герой здесь, камера сразу на нём
func _cut(x: float) -> void:
	_hero.global_position.x = x
	_hero.velocity = Vector2.ZERO
	_hero.poison_left = 0.0
	_hero.get_node("Camera2D").reset_smoothing()

func _follower(x: float) -> Node2D:
	var sk: Node2D = game.skeleton_scene.instantiate()
	sk.speed = 45
	sk.position = Vector2(x, game.floor_y)
	game.get_node("Mobs").add_child(sk)
	sk.get_node("Light").modulate.a = 1.0
	Global.sceleton_count += 1
	return sk

# Скелеты и грибы, что ждут у лавки в первый день, в заставку не попадают
func _stash() -> void:
	for mob in game.get_node("Mobs").get_children():
		if mob is CharacterBody2D and mob.visible:
			mob.visible = false
			mob.process_mode = Node.PROCESS_MODE_DISABLED
			_stashed.append(mob)
	for house in ["House/MonsterHouse", "House/MonsterHouse2"]:  # чтобы не выпустили скелета
		if game.has_node(house) and game.get_node(house).process_mode != Node.PROCESS_MODE_DISABLED:
			game.get_node(house).process_mode = Node.PROCESS_MODE_DISABLED
			_asleep.append(game.get_node(house))

func _restore() -> void:
	for sk in _bones:
		if is_instance_valid(sk):
			Global.sceleton_count -= 1
			sk.queue_free()
	_bones.clear()
	if is_instance_valid(_patch):
		_patch.queue_free()
	for mob in _stashed:
		if is_instance_valid(mob):
			mob.visible = true
			mob.process_mode = Node.PROCESS_MODE_INHERIT
	for house in _asleep:
		if is_instance_valid(house):
			house.process_mode = Node.PROCESS_MODE_INHERIT
	game.set_night(false, 0.0)
	_hero.puppet_walk = 0.0
	_hero.anim.flip_h = false
	_hero.global_position = _home
	_hero.velocity = Vector2.ZERO
	_hero.poison_left = 0.0
	_hero.health = _hero.max_health  # если скелет всё-таки догнал
	_hero.rig.modulate = Color.WHITE
	_hero.get_node("Camera2D").reset_smoothing()
