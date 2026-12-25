class_name Diamond
extends CharacterBody2D

@onready var timer_set = $LifeTimer
@export var lifetime: float = 15.0  # секунд до исчезновения
@export var value: int = 1          # сколько единиц даёт при подборе
@export var red: bool = false       # красный: за него берут редкие товары
var add_time: int
var _gone: bool = false  # подобрана или исчезает: магнит больше не тянет, в сохранение не идёт

func _ready() -> void:
	add_to_group("loot")  # сохранение кладёт неподобранное в карман (manager.gd)
	add_time = randi() % 10
	timer_set.wait_time = lifetime + add_time
	timer_set.start()
	_spawn_in()

# Эффект появления
func _spawn_in() -> void:
	var original_scale := scale
	scale = Vector2.ZERO
	var tween := create_tween()
	tween.tween_property(self, "scale", original_scale, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _physics_process(delta: float) -> void:
	if not _gone and Magnet.pull(self, delta):
		return
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.x = move_toward(velocity.x, 0.0, 200.0 * delta)  # торможение

	move_and_slide()

func _on_life_timer_timeout() -> void:
	gold_out()

# Эффект исчезновения
func gold_out() -> void:
	_gone = true
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "position", position - Vector2(0, 150), 0.5)
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_property(self, "scale", Vector2(0, 0), 0.6)
	tween.chain().tween_callback(queue_free)

func _on_picup_area_body_entered(_body: Node2D) -> void:
	if _gone:
		return
	(Signals.red_changed if red else Signals.diamond_changed).emit(value)
	if _body == Signals.player:
		_body.rig.face.cheer()
	if Sounds.has("Алмаз"):
		Sounds.play("Алмаз", global_position, 0.04)
	else:
		Sounds.play("Монета", global_position, 0.04, 1.5)
	gold_out()

# Спаун группы монет из любого моба
static func spawn(parent: Node, pos: Vector2, count: int,
		min_power: float = 120.0, max_power: float = 480.0, is_red: bool = false) -> void:
	var scene: PackedScene = load("res://Collect/red_diamond.tscn" if is_red else "res://Collect/diamond.tscn")
	for i in count:
		var coin: CharacterBody2D = scene.instantiate()
		parent.add_child(coin)
		coin.global_position = pos
		var angle := randf_range(deg_to_rad(200.0), deg_to_rad(340.0))
		var power := randf_range(min_power, max_power)
		coin.velocity = Vector2(cos(angle), sin(angle)) * power
