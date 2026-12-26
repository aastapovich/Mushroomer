class_name SwordSounds
extends Node
## Звуки движений героя: у каждого удара серии свой взмах, у броска шара — скрип корзины, у подката — скольжение.

# Анимация: на какой секунде началось движение и какой звук играть
const SWINGS := {
	"Atack": [0.26, "Палка_взмах_1"],
	"Atack1": [0.06, "Палка_взмах_2"],
	"Atack2": [0.16, "Палка_взмах_3"],
	"Round": [0.0, "Палка_круговой"],
	"Atack3": [0.1, "Корзина_замах"],
	"Slide": [0.0, "Скольжение"],
}

const CALM := 8.0  # сколько секунд без ударов, чтобы палку снова «доставали»

var animation: AnimationPlayer
var _since_swing: float = CALM
var _name: String = ""
var _position: float = 0.0
var _sounded: bool = false

func _physics_process(delta: float) -> void:
	var now: String = animation.current_animation if animation.is_playing() else ""
	var at: float = animation.current_animation_position if now != "" else 0.0
	if now != _name or at < _position:
		_sounded = false  # начался новый удар
		if now == "Atack" and _since_swing >= CALM:
			Sounds.play("Палка_достаёт", (get_parent() as Node2D).global_position)
	_since_swing = 0.0 if now.begins_with("Atack") or now == "Round" else _since_swing + delta
	_name = now
	_position = at
	if not _sounded and SWINGS.has(now) and at >= SWINGS[now][0]:
		_sounded = true
		if now == "Atack3" and not get_parent().rig.throwing:
			return  # лазер: та же анимация, но без корзины
		Sounds.play(SWINGS[now][1], (get_parent() as Node2D).global_position)
