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
	"Палка_круговой": -5.0,       # круговой: клинок шуршит в воздухе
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
	"Герой_ого": -2.0,             # лавка встала на курьи ножки (голос автора)
	"Герой_вздох_1": -1.0,         # вдохнул зелёный дым: «оох», «уфф»
	"Герой_вздох_2": -1.0,
	"Герой_вздох_3": -1.0,
	"Герой_вздох_4": -1.0,
	"Герой_вздох_5": -1.0,
	"Герой_вздох_6": -1.0,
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
	"Лавка_скрип": -4.0,           # лавка привстаёт на курьи ножки
	"Лавка_шаг": -3.0,             # и ступает
	"Печь_треск": -9.0,            # заставка «Изба»: играет по кругу
	"Муха": -6.0,                  # там же, вьётся справа над кувшином
	"Шмыг_носом": -5.0,
	"Рукав": -6.0,                 # вытер нос
	"Палец_стук": -6.0,            # барабанит пальцами по столу
	"Гриб_подмигнул": -8.0,        # конец первого уровня
	"Дунул": -6.0,                 # сдувает муху с носа
	"Кикимора_плеск": -4.0,        # выныривает и ныряет обратно
	"Ворона_1": -6.0,              # каркает перед тем, как кинуться за шляпой
	"Ворона_2": -6.0,
	"Ворона_ранена": -5.0,
	"Яга_смех": -4.0,
	"Яга_склянка": -5.0,           # склянка разбилась
	"Яга_свист": -4.0,             # свистит избушке
	"Свисток": -5.0,               # костяной свисток Лукьяна
	"Кукушка": -6.0,               # часы в избе: столько раз, какой уровень
	"Часы_тик": -10.0,
	"Шаги_изба": -6.0,             # пошёл к двери
	"Собака": -7.0,                # лает на дворе
	"Дверь_открылась": -9.0,       # долгий скрип петель
	"Дверь_закрылась": -6.0,
	"Петух": -6.0,                 # двор Лукьяна: кукарекает на рассвете
	"Петух_взлетел": -5.0,         # испугался облачка пыли
	"Стройка": -4.0,               # дом меняется в клубах пыли
	"Молоточки": -6.0,             # облачко бежит вдоль забора
	"Лазер": -2.0,                 # взрыв, когда шар ударил в землю
	"Молния": 0.0,                 # треск молнии героя (W), у каждой из четырёх чуть свой тон
	"Лазер_заряд": -0.5,          # шар растёт на конце палки
	"Алмаз": -6.0,                # нет файла — звучит «Монета», только выше
	"Сердечко": -6.0,
	"Новая_жизнь": -6.0,
	"Покупка": -7.0,
	"Отказ": -8.0,
	"Кнопка_нажата": -15.0,
	"Кнопка_выбор": -12.0,
	"Ночной_лес": 12.0,
	"Болото_лягушки": -7.0,        # хор на болоте: ночью громче, днём вполголоса
	"Болото_бульк_1": -6.0,        # пузыри в трясине
	"Болото_бульк_2": -6.0,
	"Болото_бульк_3": -6.0,
	"Болото_бульк_4": -6.0,
	"Лес_шум": -12.0,              # сценки без музыки: ветер в листве (forest_voices.gd)
	"Птица_1": -6.0,               # там же трели: две зяблика, три дрозда
	"Птица_2": -6.0,
	"Птица_3": -6.0,
	"Птица_4": -6.0,
	"Птица_5": -6.0,
	"Филин_1": -3.0,               # ухает ночью в лесу и в ночных сценках: «у-гу»
	"Филин_2": -3.0,
	"Филин_3": -4.0,               # другой: «ху-хуу… ху»
	"Гуси": -8.0,                  # летят клином над домом Лукьяна
	"Сова_1": -3.0,                # изредка отзывается филину
	"Сова_2": -3.0,
	"Сова_3": -5.0,                # другая, кричит «кивик»
	"Гром_1": 0.0,                 # гроза на болоте: молния ударила рядом
	"Гром_2": 0.0,
	"Гром_дальний_1": 2.0,         # зарница за лесом
	"Гром_дальний_2": 2.0,
	"Дождь": 7.0,                  # всю грозу по кругу, вместо сверчков
	"Папоротник_расцвёл": -3.0,    # слышно отовсюду: где-то в лесу раскрылся цветок
	"Папоротник_погас": -3.0,
	"Клад": -1.0,                  # горшок выходит из-под земли
	"Музыка_день": -8.0,
	"Музыка_ночная_осада": -10.0,
	"Музыка_Король": -15.0,
	"Музыка_болото": -8.0,         # второй уровень: спокойное время
	"Музыка_болото_осада": -8.0,   # там же ночная волна
	"Музыка_Яга": -10.0,           # бой с Бабой-ягой
}
# Какой ползунок в настройках чем управляет. Остальные короткие звуки — «Звуки» (бой)
const EFFECTS := ["Монета", "Алмаз", "Магический_шар", "Лазер", "Лазер_заряд", "Сердечко", "Новая_жизнь",
	"Покупка", "Отказ", "Кнопка_нажата", "Кнопка_выбор"]
const AMBIENT := ["Ночной_лес", "Печь_треск", "Муха", "Болото_лягушки", "Болото_бульк_1", "Болото_бульк_2",
	"Болото_бульк_3", "Болото_бульк_4", "Сова_1", "Сова_2", "Сова_3",
	"Филин_1", "Филин_2", "Филин_3", "Гром_дальний_1", "Гром_дальний_2", "Дождь", "Гуси", "Лес_шум", "Птица_1", "Птица_2", "Птица_3", "Птица_4", "Птица_5"]
const BUSES := ["Общий", "Музыка", "Звуки", "Эффекты", "Окружение"]
const MAX_LEVEL := 10
const DEFAULT_LEVEL := 8         # общий уровень сначала 10
const FOLDERS := ["res://Assets/Sound/Звуки/", "res://Assets/Sound/Музыка/"]
const TYPES := [".wav", ".ogg", ".mp3"]
# Что можно выбрать в админской панели: «Монета_вар3.wav»
const VARIANTS := "res://Assets/Sound/Варианты/"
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
static var _variants := {}       # имя -> {номер: файл}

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
		_streams[sound] = _stream(sound, chosen(sound))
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
	return null

## Варианты звука для админской панели: {номер: файл}
static func variants(sound: String) -> Dictionary:
	if _variants.is_empty() and DirAccess.dir_exists_absolute(VARIANTS):
		var pattern := RegEx.create_from_string("^([^.].*)_вар(\\d+)\\.(wav|ogg|mp3)$")
		for file in ResourceLoader.list_directory(VARIANTS):  # в сборке самих файлов нет, а список верный
			var found := pattern.search(file)
			if found and found.get_string(2).to_int() > 0 and ResourceLoader.exists(VARIANTS + file):
				_variants.get_or_add(found.get_string(1), {})[found.get_string(2).to_int()] = VARIANTS + file
	return _variants.get(sound, {})

## Какой вариант утверждён. 0 — звук самой игры
static func chosen(sound: String) -> int:
	return Tuning.edits.get("pick." + sound, 0)

func _stream(sound: String, number: int) -> AudioStream:
	return load(variants(sound)[number]) if variants(sound).has(number) else _find(sound)

## Громкость звука: из VOLUME или та, что автор вписал в админской панели
static func db(sound: String) -> float:
	return Tuning.edits.get("sound." + sound, VOLUME[sound])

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
	free.volume_db = db(sound)
	free.pitch_scale = pitch * randf_range(1.0 - spread, 1.0 + spread)
	free.play()

## Есть ли файл этого звука
static func stream(sound: String) -> AudioStream:
	return _self._streams.get(sound) if _self else null

static func has(sound: String) -> bool:
	return _self != null and _self._streams.get(sound) != null

## Звук по кругу, пока жив тот, кому он нужен (parent). Возвращает проигрыватель: им можно плавно убавить
static func loop(sound: String, parent: Node) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = "Окружение"
	parent.add_child(player)
	if _self:
		_self._start_loop(player, sound)
		player.volume_db = db(sound)
	return player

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
			player.volume_db = db(sound)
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
	if sound in AMBIENT:
		return "Окружение"
	if sound.begins_with("Музыка_"):
		return "Музыка"
	return "Эффекты" if sound in EFFECTS else "Звуки"

## Проба для настроек: слышно сразу, даже на паузе и в главном меню
static func sample(sound: String) -> void:
	if _self and not (sound == _self._ambient_name and _self._ambient.playing):  # лес и так слышно
		_self._play_sample(sound, _self._streams.get(sound), db(sound), 2.5)

## Проба для админской панели: ещё не утверждённые громкость и вариант. Что и так играет, меняется на ходу
static func try_out(sound: String, volume: float, number: int = 0) -> void:
	if _self == null:
		return
	var stream := _self._stream(sound, number)
	_self._stop_sample()
	if stream and not _self._set_playing(sound, stream, volume):
		var longest := 15.0 if sound.begins_with("Музыка_") else 6.0
		_self._play_sample(sound, stream, volume, clampf(stream.get_length(), 0.5, longest))

## После «Утвердить»: выбранные варианты, а музыка и лес, что играют сейчас, — с новой громкостью
static func refresh() -> void:
	if _self:
		_self._refresh()

func _refresh() -> void:
	_stop_sample()
	for sound in VOLUME:
		_streams[sound] = _stream(sound, chosen(sound))
	for pair in [[_music, _music_name], [_ambient, _ambient_name]]:
		var stream: AudioStream = _streams.get(pair[1])
		if stream and pair[0].playing and not _set_playing(pair[1], stream, db(pair[1])):
			_start_loop(pair[0], pair[1])
			_set_playing(pair[1], stream, db(pair[1]))

func _set_playing(sound: String, stream: AudioStream, volume: float) -> bool:
	if sound == _music_name and _music.playing and _music.stream == stream:
		if _music_tween:
			_music_tween.kill()
		_old_music.stop()
		_music.volume_db = volume
		return true
	if sound == _ambient_name and _ambient.playing and _ambient.stream == stream:
		if _ambient_tween:
			_ambient_tween.kill()
		_ambient.volume_db = volume
		return true
	return false

func _play_sample(sound: String, stream: AudioStream, volume: float, length: float) -> void:
	if _sample.playing and _sample.stream == stream and _sample.bus == "Окружение":
		_sample_tween.kill()  # ползунок ведут дальше: лес не начинается заново
	else:
		_stop_sample()
		_pause_music(sound.begins_with("Музыка_"))  # две музыки сразу — каша
		_ambient.stream_paused = sound == _ambient_name
		_sample.stream = stream
		_sample.bus = _bus_of(sound)
		_sample.play()
	_sample.volume_db = volume
	_sample_tween = create_tween()
	_sample_tween.tween_interval(length)
	_sample_tween.tween_property(_sample, "volume_db", SILENT, 0.5)
	_sample_tween.tween_callback(_stop_sample)

func _stop_sample() -> void:
	if _sample_tween:
		_sample_tween.kill()
	_sample.stop()
	_pause_music(false)
	_ambient.stream_paused = false

func _pause_music(paused: bool) -> void:
	_music.stream_paused = paused
	_old_music.stream_paused = paused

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
		_music_tween.tween_property(_music, "volume_db", db(sound), FADE * 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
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
		_ambient_tween.tween_property(_ambient, "volume_db", db(sound), FADE * 2.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)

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
