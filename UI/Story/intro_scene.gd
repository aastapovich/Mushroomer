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

# За кадром: шаги, собака на дворе, дверь открылась, закрылась. Пробел обрывает
func _leave() -> void:
	for part in [["Шаги_изба", 1.65], ["Собака", 1.6], ["Дверь_открылась", 0.9], ["Дверь_закрылась", 0.9]]:
		Sounds.ui(part[0])
		if not await hold(part[1]):
			return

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
