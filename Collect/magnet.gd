class_name Magnet
extends RefCounted
## Автосбор: пока у героя работает магнит, монетки и алмазы сами летят к нему.
## Сам приз — сердечко вида MAGNET (heart.gd), время действия — у героя (player.gd).

const RADIUS := 1000.0   # откуда притягивает: чуть дальше края экрана
const SPEED := 750.0

## Тянет находку к герою. false — магнит не работает, пусть падает как обычно
static func pull(item: CharacterBody2D, delta: float) -> bool:
	var hero = Signals.player
	if not is_instance_valid(hero) or not hero.alive or hero.magnet_left <= 0.0:
		return false
	var way: Vector2 = hero.global_position - item.global_position
	if way.length() > RADIUS:
		return false
	var fly := way.normalized() * SPEED
	# Сначала выпавшая монетка подскакивает и плавно сворачивает, вблизи летит прямо
	item.velocity = fly if way.length() < 80.0 else item.velocity.lerp(fly, minf(delta * 5.0, 1.0))
	item.global_position += (item.velocity * delta).limit_length(way.length())
	return true
