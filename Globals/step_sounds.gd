class_name StepSounds
extends Node
## Шаги: звук в тот момент, когда нога в рисунке касается земли.
## Подключить: StepSounds.add(кто, рисунок, "Имя_звука")

const WALKS := ["Walk", "Run"]
const NEAR := 900.0          # дальше от героя шаги не звучат: толпа за экраном не занимает голоса

var rig: Node2D              # HeroRig или SkeletonRig: у обоих есть phase и player
var sound: Callable          # какой звук играть сейчас
var _step: int = 0

static func add(walker: Node2D, walker_rig: Node2D, what: Callable) -> void:
	var steps := StepSounds.new()
	steps.rig = walker_rig
	steps.sound = what
	walker.add_child(steps)

func _physics_process(_delta: float) -> void:
	var step := floori(rig.phase / PI)  # пол-оборота фазы = одна нога
	if step == _step:
		return
	_step = step
	var walker := get_parent() as CharacterBody2D
	if rig.player.current_animation not in WALKS or not walker.is_on_floor():
		return
	var hero = Signals.player
	if is_instance_valid(hero) and absf(hero.global_position.x - walker.global_position.x) > NEAR:
		return
	Sounds.play(sound.call(), walker.global_position, 0.1)
