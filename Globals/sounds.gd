class_name Sounds
extends Node
## Все звуки и музыка игры. Файлы лежат в Assets/Sound, имя файла = имя звука.
## Заменить звук: положи свой файл с тем же именем (wav, ogg или mp3), старый удали.
## Сделать тише или громче: число в децибелах ниже (минус — тише, -6 — примерно вдвое).
## Сыграть из любого места: Sounds.play("Монета", global_position)

# Громкость каждого звука, дБ. Файла нет — просто тишина, игра не сломается.
# Каких файлов не хватает, игра пишет при запуске в «Вывод» редактора
const VOLUME := {
	"Палка_взмах_1": -8.0,        # первый удар серии
	"Палка_взмах_2": -5.0,        # второй
	"Палка_взмах_3": -6.0,        # третий
	"Палка_попадание": -4.0,       # деревянный стук
	"Гул_удара": -5.0,             # низкий «бум» под сильные удары, гибель и взрывы
	"Газ": -9.0,                   # Король топнул, из-под земли шипит газ
	"Из_могилы": -5.0,            # скелеты лезут из-под земли
	"Корзина": -4.0,              # удар пришёлся в корзину: хруст и скрип прутьев
	"Корзина_замах": -5.0,        # размахнулся корзиной, чтобы бросить шар
	"Корзина_бросок": -4.0,
	"Скольжение": -6.0,
	"Скелет_гибель": -5.0,
	"Монета": -7.0,
	"Магический_шар": 14.0,
	"Удар_по_лавке": -16.0,
	"Глухой_удар": -2.5,           # низкий «бум» лавки под деревянным стуком
	"Палка_достаёт": -7.0,        # первый удар после затишья
	"Шаг_трава": -11.0,
	"Шаг_земля": -11.0,           # у лавки, где вытоптано
	"Шаг_скелет": -14.0,
	"Шаг_Король": -10.0,
	"Скелет_ранен": -3.0,
	"Герой_ранен": -6.0,
	"Герой_гибель": -4.0,
	"Король_рёв": -3.0,           # вышел на бой или впал в ярость
	"Король_чих": -5.0,
	"Король_удар": -7.0,
	"Король_гибель": -3.0,
	"Гриб_атака": -5.0,
	"Гриб_ранен": -5.0,
	"Гриб_прыжок": -6.0,          # «пух»: исчез и появился у героя за спиной
	"Гриб_гибель": -4.0,
	"Паук_шорох": -12.0,
	"Паук_укус": -6.0,
	"Паук_гибель": -7.0,
	"Бомба_выстрел": -4.0,
	"Бомба_взрыв": -3.0,
	"Дом_ранен": -4.0,
	"Дом_рушится": -3.0,
	"Лавка_разрушена": -3.0,
	"Лазер": -5.0,
	"Алмаз": -6.0,                # нет файла — звучит «Монета», только выше
	"Сердечко": -6.0,
	"Новая_жизнь": -6.0,
	"Покупка": -7.0,
	"Отказ": -8.0,
	"Кнопка_нажата": -15.0,
	"Кнопка_выбор": -12.0,
	"Ночной_лес": 12.0,
	"Музыка_день": -8.0,
	"Музыка_ночная_осада": -10.0,
	"Музыка_Король": -15.0,
}
# Боевые звуки, для которых в «Звуках» ещё нет файла: пока звучит этот вариант со склада.
# Положишь в «Звуки» свой выбор — заиграет он, а строчка отсюда станет не нужна
const UNTIL_CHOSEN := {
	"Скелет_ранен": "Кости/Скелет_ранен_вар3",
	"Герой_ранен": "Герой/Герой_ранен_вар5",
	"Герой_гибель": "Герой/Герой_гибель_вар4",
	"Король_рёв": "Король/Король_рёв_вар2",
	"Король_чих": "Король/Король_чих_вар1",
	"Король_удар": "Король/Король_удар_вар4",
	"Король_гибель": "Король/Король_гибель_вар4",
	"Гриб_атака": "Гриб/Гриб_атака_вар3",
	"Гриб_ранен": "Гриб/Гриб_ранен_вар3",
	"Гриб_гибель": "Гриб/Гриб_гибель_вар2",
	"Паук_шорох": "Пауки/Паук_шорох_вар1",
	"Паук_укус": "Пауки/Паук_укус_вар4",
	"Паук_гибель": "Пауки/Паук_гибель_вар6",
	"Бомба_выстрел": "Бомбы/Бомба_выстрел_вар3",
	"Бомба_взрыв": "Бомбы/Бомба_взрыв_вар1",
	"Дом_ранен": "Дом монстров/Дом_ранен_вар5",
	"Дом_рушится": "Дом монстров/Дом_рушится_вар4",
	"Лазер": "Лазер/Лазер_вар1",
}
const STORE := "res://Assets/Sound/"
# Какой ползунок в настройках чем управляет. Остальные короткие звуки — «Звуки» (бой)
const EFFECTS := ["Монета", "Алмаз", "Магический_шар", "Лазер", "Сердечко", "Новая_жизнь",
	"Покупка", "Отказ", "Кнопка_нажата", "Кнопка_выбор"]
const BUSES := ["Общий", "Музыка", "Звуки", "Эффекты", "Окружение"]
const MAX_LEVEL := 10
const DEFAULT_LEVEL := 8         # общий уровень сначала 10
const FOLDERS := ["res://Assets/Sound/Звуки/", "res://Assets/Sound/Музыка/"]
const TYPES := [".wav", ".ogg", ".mp3"]
const UI_PLAYERS := 4            # звуков без места на карте (кнопки, торговля, рёв) сразу
const PLAYERS := 20              # сколько звуков может звучать сразу
const SAME_MAX := 4              # из них одинаковых: толпа скелетов не превращается в кашу
const SAME_GAP := 0.05           # одинаковые звуки не чаще (сек)
const HEARING := 2200.0          # дальше этого расстояния не слышно (лавку у края экрана — слышно)
const FADE := 2.0                # за сколько секунд музыка сменяется
const SILENT := -60.0
const SETTINGS := "user://settings.cfg"
const OWN_SOUND := "own_sound"   # метка кнопки, у которой свой звук вместо «Кнопка_нажата»
const FOCUS_KEYS := ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next", "ui_focus_prev"]

static var _self: Sounds

var _streams := {}
var _pool: Array[AudioStreamPlayer2D] = []
var _ui_pool: Array[AudioStreamPlayer] = []
var _last := {}                  # имя -> когда играли в последний раз
var _music: AudioStreamPlayer
var _old_music: AudioStreamPlayer
var _ambient: AudioStreamPlayer
var _sample: AudioStreamPlayer   # проба звука в настройках
var _sample_tween: Tween
var _levels := {}                # ползунок -> 0..10
var _music_name: String = ""
var _ambient_name: String = ""
var _music_tween: Tween
var _ambient_tween: Tween

func _enter_tree() -> void:
	_self = self
	process_mode = Node.PROCESS_MODE_ALWAYS  # музыка играет и на паузе
	for bus in BUSES.slice(1):
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var missing: Array[String] = []
	for sound in VOLUME:
		_streams[sound] = _find(sound)
		if _streams[sound] == null:
			missing.append(sound)
	if OS.is_debug_build() and not missing.is_empty():
		print("Звуки без файла (молчат): ", ", ".join(missing))
	get_tree().node_added.connect(_on_node_added)
	for i in PLAYERS:
		var player := AudioStreamPlayer2D.new()
		player.bus = "Звуки"
		player.max_distance = HEARING
		player.attenuation = 1.0
		player.panning_strength = 0.8
		add_child(player)
		_pool.append(player)
	for i in UI_PLAYERS:
		_ui_pool.append(_add_player("Звуки"))
	_music = _add_player("Музыка")
	_old_music = _add_player("Музыка")
	_ambient = _add_player("Окружение")
	_sample = _add_player("Звуки")
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	for bus in BUSES:
		_apply_level(bus, int(cfg.get_value("volume", bus, MAX_LEVEL if bus == "Общий" else DEFAULT_LEVEL)))

func _exit_tree() -> void:
	for player in get_children():
		player.stop()

func _add_player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player

func _find(sound: String) -> AudioStream:
	for folder in FOLDERS:
		for type in TYPES:
			if ResourceLoader.exists(folder + sound + type):
				return load(folder + sound + type)
	if UNTIL_CHOSEN.has(sound):
		for type in TYPES:
			if ResourceLoader.exists(STORE + UNTIL_CHOSEN[sound] + type):
				return load(STORE + UNTIL_CHOSEN[sound] + type)
	return null

# ─── Короткие звуки ──────────────────────────────────────────────────────────

## at — где прозвучал. spread — насколько случайно меняется высота, чтобы повторы не надоедали
static func play(sound: String, at: Vector2, spread: float = 0.06, pitch: float = 1.0) -> void:
	if _self:
		_self._play(sound, at, spread, pitch)

func _play(sound: String, at: Vector2, spread: float, pitch: float) -> void:
	var stream: AudioStream = _streams.get(sound)
	var now := Time.get_ticks_msec() / 1000.0
	if stream == null or now - _last.get(sound, -1.0) < SAME_GAP:
		return
	var free: AudioStreamPlayer2D = null
	var same := 0
	for player in _pool:
		if not player.playing:
			free = player
		elif player.stream == stream:
			same += 1
	if free == null or same >= SAME_MAX:
		return
	_last[sound] = now
	free.stream = stream
	free.bus = _bus_of(sound)
	free.global_position = at
	free.volume_db = VOLUME[sound]
	free.pitch_scale = pitch * randf_range(1.0 - spread, 1.0 + spread)
	free.play()

## Есть ли файл этого звука
static func has(sound: String) -> bool:
	return _self != null and _self._streams.get(sound) != null

## Звук без места на карте: слышно одинаково откуда угодно, в том числе на паузе
static func ui(sound: String) -> void:
	if _self:
		_self._play_ui(sound)

func _play_ui(sound: String) -> void:
	var stream: AudioStream = _streams.get(sound)
	if stream == null:
		return
	for player in _ui_pool:
		if not player.playing:
			player.stream = stream
			player.bus = _bus_of(sound)
			player.volume_db = VOLUME[sound]
			player.play()
			return

# ─── Кнопки: озвучиваются сами, даже созданные на ходу ───────────────────────

func _on_node_added(node: Node) -> void:
	if not node is BaseButton or node.pressed.is_connected(_on_button_pressed):
		return
	node.pressed.connect(_on_button_pressed.bind(node))
	node.focus_entered.connect(_on_button_focused)
	node.mouse_entered.connect(ui.bind("Кнопка_выбор"))

func _on_button_pressed(button: BaseButton) -> void:
	if not button.has_meta(OWN_SOUND):
		ui("Кнопка_нажата")

# Фокус ставит и сама игра, когда открывает меню, — это не выбор игрока
func _on_button_focused() -> void:
	if FOCUS_KEYS.any(func(key): return Input.is_action_pressed(key)):
		ui("Кнопка_выбор")

func _bus_of(sound: String) -> String:
	if sound == "Ночной_лес":
		return "Окружение"
	return "Эффекты" if sound in EFFECTS else "Звуки"

## Проба для настроек: слышно сразу, даже на паузе и в главном меню
static func sample(sound: String) -> void:
	if _self:
		_self._play_sample(sound)

func _play_sample(sound: String) -> void:
	if sound == _ambient_name and _ambient.playing:
		return  # лес и так слышно
	if _sample_tween:
		_sample_tween.kill()
	if not (_sample.playing and _sample.stream == _streams.get(sound) and _sample.bus == "Окружение"):
		_sample.stream = _streams.get(sound)
		_sample.bus = _bus_of(sound)
		_sample.play()
	_sample.volume_db = VOLUME[sound]
	_sample_tween = create_tween()
	_sample_tween.tween_interval(2.5)
	_sample_tween.tween_property(_sample, "volume_db", SILENT, 0.5)
	_sample_tween.tween_callback(_sample.stop)

# ─── Музыка и шум леса ───────────────────────────────────────────────────────

## Плавно сменить музыку. Пустая строка — тишина
static func music(sound: String) -> void:
	if _self and _self._music_name != sound:
		_self._change_music(sound)

func _change_music(sound: String) -> void:
	_music_name = sound
	var swap := _old_music
	_old_music = _music
	_music = swap
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(_old_music, "volume_db", SILENT, FADE).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	_start_loop(_music, sound)
	if _music.playing:
		_music_tween.tween_property(_music, "volume_db", VOLUME[sound], FADE * 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_music_tween.chain().tween_callback(_old_music.stop)

## Шум леса под музыкой
static func ambient(sound: String) -> void:
	if _self and _self._ambient_name != sound:
		_self._change_ambient(sound)

func _change_ambient(sound: String) -> void:
	_ambient_name = sound
	if _ambient_tween:
		_ambient_tween.kill()
	_ambient_tween = create_tween()
	if _ambient.playing:
		_ambient_tween.tween_property(_ambient, "volume_db", SILENT, FADE * 2.0)
	_ambient_tween.tween_callback(_start_loop.bind(_ambient, sound))
	if sound != "":
		_ambient_tween.tween_property(_ambient, "volume_db", VOLUME[sound], FADE * 2.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)

func _start_loop(player: AudioStreamPlayer, sound: String) -> void:
	player.stop()
	var stream: AudioStream = _streams.get(sound)
	if stream == null:
		return
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	elif "loop" in stream:
		stream.loop = true
	player.stream = stream
	player.volume_db = SILENT
	player.play()

# ─── Громкость (Настройки → Звук), уровни 0..10 ──────────────────────────────

static func get_level(bus: String) -> int:
	return _self._levels[bus]

static func set_level(bus: String, level: int) -> void:
	_self._apply_level(bus, level)
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("volume", bus, _self._levels[bus])
	cfg.save(SETTINGS)

func _apply_level(bus: String, level: int) -> void:
	level = clampi(level, 0, MAX_LEVEL)
	_levels[bus] = level
	var index := 0 if bus == "Общий" else AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, level == 0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxi(level, 1) / float(MAX_LEVEL)))
