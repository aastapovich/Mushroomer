class_name ForestVoices
extends Node
## Лес в сценках, где нет музыки: лёгкий шум ветра и изредка птичья трель. Записи режет tools/sound/forest_birds.py,
## громкость — в Globals/sounds.gd. Живёт вместе со сценкой: ForestVoices.new() и add_child.

signal sang                    # запела птица: герой может поднять голову

const BIRDS := ["Птица_1", "Птица_3", "Птица_2", "Птица_4", "Птица_5"]   # по очереди, начиная со случайной
const EVERY := Vector2(3.0, 6.0)       # тишина между трелями
const FAR := 6.0               # птица поодаль: на столько децибел тише самой близкой

var birds: bool = true         # поют ли птицы
var next_in: float = 1.6       # когда запоёт следующая
var trills: int = 0            # сколько уже спели

var _noise: AudioStreamPlayer
var _bird := AudioStreamPlayer.new()
var _loud: float = 0.0         # сейчас, 0..1
var _to: float = 1.0
var _speed: float = 0.8
var _turn: int = randi() % 5

func _init(sing: bool = true) -> void:
	birds = sing

func _ready() -> void:
	_noise = Sounds.loop("Лес_шум", self)
	_noise.volume_db = Sounds.SILENT
	_bird.bus = "Окружение"
	add_child(_bird)

## Сделать тише или громче за столько секунд: 0 — тишина, 1 — как обычно
func hush(to: float, time: float = 1.0) -> void:
	_to = to
	_speed = absf(to - _loud) / maxf(time, 0.05)

func _process(delta: float) -> void:
	_loud = move_toward(_loud, _to, _speed * delta)
	_noise.volume_db = Sounds.db("Лес_шум") + linear_to_db(maxf(_loud, 0.001))
	if _to <= 0.0 and _bird.playing:
		_bird.volume_db -= 40.0 * delta
	if not birds or _bird.playing or _to <= 0.0:
		return
	next_in -= delta
	if next_in > 0.0:
		return
	next_in = randf_range(EVERY.x, EVERY.y)
	var song: String = BIRDS[_turn % BIRDS.size()]
	_turn += 1
	if not Sounds.has(song):
		return
	_bird.stream = Sounds.stream(song)
	_bird.volume_db = Sounds.db(song) - randf() * FAR
	_bird.pitch_scale = randf_range(0.96, 1.04)
	_bird.play()
	trills += 1
	sang.emit()
