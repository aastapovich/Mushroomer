class_name Snag
extends Node2D
## Коряга в воде: на ней сидит ворона. Удар по коряге достаётся ей. Ноль — где ствол уходит в воду. Рисунок — tools/crow/crow_generator.py

const ART := preload("res://Assets/Enemy/Crow/snag.png")
const SIZE := 0.31
const WATER := 634.0           # у самых брёвен
const BANK := 648.0            # отсюда уже тропа
const CORNER := Vector2(-250, -120)   # левый верхний угол рисунка; ветка, где сидят, — в нуле
const DEEP := 271.0            # на столько ветка выше воды
const TRUNK := 118.0           # где ствол
const RIPPLE := "shader_type canvas_item;
void fragment() {
	float shift = sin(UV.y * 60.0 - TIME * 1.6) + sin(UV.y * 27.0 + TIME * 1.1);
	COLOR = texture(TEXTURE, UV + vec2(shift * 1.6 * TEXTURE_PIXEL_SIZE.x, 0.0)) * vec4(0.42, 0.5, 0.5, 0.5);
}"

var side: float = 1.0          # -1 — зеркально
var bird: Node = null
var _time: float = randf() * 10.0
var _hurt_shape := CollisionShape2D.new()

func _ready() -> void:
	position.y = WATER
	z_index = -5
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var dry := (DEEP - CORNER.y) * CrowRig.DENSITY
	var wet := (BANK - WATER) / SIZE * CrowRig.DENSITY
	var ripple := ShaderMaterial.new()
	ripple.shader = Shader.new()
	ripple.shader.code = RIPPLE
	_build_hurt_box()
	for mirror in [true, false]:
		var part := Sprite2D.new()
		part.texture = ART
		part.centered = false
		part.region_enabled = true
		part.region_rect = Rect2(0, dry - wet if mirror else 0.0, ART.get_width(), wet if mirror else dry)
		part.scale = Vector2(side, 1.0) * SIZE / CrowRig.DENSITY
		part.position = Vector2((CORNER.x - TRUNK) * SIZE * side, 0.0 if mirror else (CORNER.y - DEEP) * SIZE)
		part.flip_v = mirror
		if mirror:
			part.material = ripple
		else:
			part.modulate = Color(0.82, 0.86, 0.84)
		add_child(part)

## Где сидит ворона, на карте
func perch() -> Vector2:
	return to_global(Vector2(-TRUNK * SIZE * side, -DEEP * SIZE + 1.0))

# Палка и шар ищут цель тремя уровнями выше HurtBox — как у паучка
func _build_hurt_box() -> void:
	var attack := Node2D.new()
	var damage_box := Node2D.new()
	var hurt := Area2D.new()
	hurt.collision_layer = 64
	hurt.collision_mask = 0
	_hurt_shape.shape = CapsuleShape2D.new()
	_hurt_shape.shape.radius = 30.0
	_hurt_shape.shape.height = 110.0
	_hurt_shape.position = Vector2(0, -40)
	_hurt_shape.disabled = true
	hurt.add_child(_hurt_shape)
	damage_box.add_child(hurt)
	attack.add_child(damage_box)
	add_child(attack)

func take_damage(amount: int) -> void:
	if _taken():
		Juice.spray(global_position + Vector2(0, -20), Spray.WOOD, 6, Vector2.UP, Color(0.42, 0.31, 0.22))
		bird.take_damage(amount)

func _taken() -> bool:
	return is_instance_valid(bird) and bird.step in [Crow.Step.SIT, Crow.Step.WARN]

## Качнулась от удара
func shake(dir: float) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	rotation = dir * 0.13
	tween.tween_property(self, "rotation", 0.0, 0.7)

func _process(delta: float) -> void:
	_time += delta
	if _hurt_shape.disabled == _taken():   # пустую корягу удары не замечают
		_hurt_shape.disabled = not _taken()
	queue_redraw()

func _draw() -> void:
	for i in 2:
		var k := fposmod(_time * 0.22 + i * 0.5, 1.0)
		var points := PackedVector2Array()
		for j in 33:
			points.append(Vector2.from_angle(j / 32.0 * TAU) * Vector2(1.0, 0.13) * (14.0 + k * 34.0))
		draw_polyline(points, Color(0.6, 0.8, 0.72, 0.35 * (1.0 - k) * minf(k * 6.0, 1.0)), 1.2, true)
