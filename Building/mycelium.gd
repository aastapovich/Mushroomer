class_name Mycelium
extends Node2D
## Грибница: тёмные силуэты грибов в лесу. Они дышат зелёным туманом, ночью — в полную силу и светясь, днём вполсилы:
## он то разливается, то опадает, и ядовитая зона вместе с ним — можно подгадать момент и проскочить.
## У каждой грибницы свой набор грибов: он зависит от места и от игры к игре не меняется.
## Пока герой в тумане, он отравлен: еле идёт и медленнее бьёт (Player.poison). Подкат — как обычно.
## Где и с какого дня растут — метки «Грибница» в BG/decor.tscn.

const RADIUS := 210.0          # досюда от середины достаёт туман, когда разлился
const EBB := 0.55              # какая доля этого остаётся, когда он опал
const BREATH := 11.0           # сколько секунд от разлива до разлива
const HEIGHT := 130.0
const WAKE_TIME := 4.0         # за сколько секунд туман сгущается и рассеивается
const DAY_POWER := 0.6         # сила тумана днём: он ниже, бледнее и во столько же раз уже (0 — днём безвреден)
const STICK := 1.0             # сколько секунд герой ещё слаб, когда вышел
const SIGHT := 1300.0          # дальше от героя не рисуем: за экраном
const PUFFS := 44
const GREENS := [Color(0.2, 0.85, 0.25), Color(0.35, 1.0, 0.35), Color(0.12, 0.6, 0.25), Color(0.45, 1.0, 0.4)]
const DAY_COLOR := Color(0.03, 0.13, 0.08)
const NIGHT_COLOR := Color(0.06, 0.34, 0.13)
const RIM := Color(0.55, 1.0, 0.4)
const BIG := 3                 # сколько больших грибов сзади
const SIZE := 0.82             # общий размер грибов
# Породы: купол, колокольчик, плоский зонтик, лисичка-воронка, молодой круглый
enum {DOME, BELL, PARASOL, FUNNEL, BALL}
const TOP := {DOME: 0.8, BELL: 1.5, PARASOL: 0.58, FUNNEL: 0.1, BALL: 1.0}  # высота шляпки в долях её полуширины

var game: Node2D
var power: float = 0.0         # 0 — спит, DAY_POWER — день, 1 — ночь
var _time: float = randf() * 10.0
var _caps: Array[Dictionary] = []  # от дальних к ближним
var _puffs: Array = []         # [где в облаке (-1..1, 0..1), размер, цвет, фаза]
var _fog := Node2D.new()
var _light := PointLight2D.new()

func _ready() -> void:
	_sow()
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED  # цвет задаём сами, ночь его не гасит
	material = glow
	_fog.material = glow
	_fog.z_index = 12          # туман — перед героем, грибы — позади
	_fog.draw.connect(_draw_fog)
	add_child(_fog)
	for i in PUFFS:
		var x := lerpf(-1.0, 1.0, (i + randf()) / PUFFS)
		_puffs.append([Vector2(x, randf() * randf() * (1.0 - x * x * 0.6)), randf_range(50.0, 100.0), GREENS.pick_random(), randf() * TAU])
	_light.texture = GasCloud.soft_circle()
	_light.texture_scale = RADIUS / 40.0
	_light.color = Color(0.35, 1.0, 0.3)
	_light.position.y = -50.0
	add_child(_light)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(self, "scale:y", 1.0, 2.0).from(0.05)

# Три больших гриба, четыре средних, россыпь мелких и пучок тонких из одного корня
func _sow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(int(position.x))
	var kinds := [DOME, BELL, PARASOL, FUNNEL, BALL]
	for i in range(kinds.size() - 1, 0, -1):  # перемешиваем своим случаем, а не общим
		var k := rng.randi_range(0, i)
		var kind: int = kinds[i]
		kinds[i] = kinds[k]
		kinds[k] = kind
	for i in BIG:
		_plant(rng, kinds[i], lerpf(-115.0, 115.0, i / (BIG - 1.0)) + rng.randf_range(-22.0, 22.0), rng.randf_range(115.0, 190.0))
	for i in 4:
		_plant(rng, kinds[(i + 2) % 5], lerpf(-165.0, 165.0, i / 3.0) + rng.randf_range(-20.0, 20.0), rng.randf_range(60.0, 100.0))
	var root := rng.randf_range(-120.0, 120.0)
	for i in 5:
		_plant(rng, BELL if kinds[0] != BELL else DOME, root + (i - 2) * 5.0, rng.randf_range(48.0, 78.0), (i - 2) * 11.0, 0.5)
	for i in 6:
		_plant(rng, kinds[rng.randi_range(0, 4)], lerpf(-185.0, 185.0, i / 5.0) + rng.randf_range(-18.0, 18.0), rng.randf_range(24.0, 46.0))

func _plant(rng: RandomNumberGenerator, kind: int, x: float, height: float, lean: float = NAN, width: float = 1.0) -> void:
	var wide: float = {DOME: 0.62, BELL: 0.42, PARASOL: 0.8, FUNNEL: 0.6, BALL: 0.5}[kind]
	_caps.append({"kind": kind, "x": x * SIZE, "height": height * SIZE, "half": height * wide * width * rng.randf_range(0.42, 0.56) * SIZE,
		"lean": (rng.randf_range(-13.0, 13.0) if is_nan(lean) else lean) * SIZE, "bend": rng.randf_range(-7.0, 7.0) * SIZE * height / 120.0,
		"skirt": kind in [DOME, PARASOL] and height > 60.0 and rng.randf() < 0.6})

## Насколько туман сейчас разлился: 0 — опал, 1 — в полную силу
func surge() -> float:
	return smoothstep(0.1, 0.9, 0.5 + 0.5 * sin(_time * TAU / BREATH))

## Досюда от середины сейчас ядовито
func reach() -> float:
	return RADIUS * lerpf(EBB, 1.0, surge()) * power

## Ядовита ли сейчас: когда туман уже сгустился
func is_active() -> bool:
	return power > 0.5

func _physics_process(_delta: float) -> void:
	var hero = game.player
	if not is_active() or not hero.alive or absf(hero.global_position.x - global_position.x) > reach():
		return
	if hero.poison_left <= 0.0:
		hero.poison(STICK)  # только что вошёл: вспышка и подсказка
		Sounds.play("Газ", hero.global_position)
	else:
		hero.poison_left = maxf(hero.poison_left, STICK)

func _process(delta: float) -> void:
	_time += delta
	power = move_toward(power, 1.0 if game.is_night() else DAY_POWER, delta / WAKE_TIME)
	visible = absf(game.player.global_position.x - global_position.x) < SIGHT
	_light.enabled = visible and power > 0.0
	if visible:
		_light.energy = power * lerpf(0.45, 0.95, surge())
		queue_redraw()
		_fog.queue_redraw()

func _draw() -> void:
	for i in _caps.size():
		if i == BIG:
			_draw_puffs(self, 0, 0.28)  # туман стелется между большими грибами и ближними
		var breath := 1.0 + power * (0.02 * sin(_time * 1.8 + i * 1.7) + 0.05 * surge())  # перед разливом шляпки надуваются
		var near := float(i) / _caps.size()  # ближние темнее дальних
		_draw_mushroom(_caps[i], breath, DAY_COLOR.lerp(NIGHT_COLOR, power).darkened(near * 0.45))

func _draw_mushroom(cap: Dictionary, breath: float, color: Color) -> void:
	var half: float = cap.half * breath
	var top := Vector2(cap.x + cap.lean, -cap.height + half * TOP[cap.kind])  # середина низа шляпки
	var foot := Vector2(cap.x, 6.0)
	var thick: float = maxf(cap.half * (0.34 if cap.kind in [FUNNEL, BALL] else 0.2), 1.6)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 9:  # ножка: книзу толще, чуть изогнута
		var t := i / 8.0
		var middle := foot.lerp(top, t) + Vector2(sin(t * PI) * cap.bend, 0.0)
		var wide := thick * (lerpf(1.5, 0.8, t) + (0.5 * maxf(0.0, 1.0 - t * 5.0)))
		left.append(middle - Vector2(wide, 0.0))
		right.append(middle + Vector2(wide, 0.0))
	if cap.skirt:  # юбочка, как у мухомора
		var at := foot.lerp(top, 0.72) + Vector2(sin(0.72 * PI) * cap.bend, 0.0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-thick, -thick), at + Vector2(thick, -thick), at + Vector2(thick * 2.3, thick), at + Vector2(-thick * 2.3, thick)]), color)
	right.reverse()
	left.append_array(right)
	draw_colored_polygon(left, color)
	var rim := PackedVector2Array()
	var under := PackedVector2Array()
	for i in 25:
		var u := -cos(PI * i / 24.0)  # к краям точки гуще: там изгиб круче
		rim.append(top + Vector2(u, _cap_top(cap.kind, u)) * half)
		if i > 0 and i < 24:
			under.append(top + Vector2(-u, _cap_under(cap.kind, u)) * half)
	var shape := rim.duplicate()
	shape.append_array(under)
	draw_colored_polygon(shape, color)
	if power > 0.0:
		draw_polyline(rim, Color(RIM, 0.55 * power), 1.0 + minf(half * 0.03, 1.0), true)  # светящийся край

# Верх и низ шляпки в долях полуширины; u — от левого края (-1) до правого (1), минус — вверх
func _cap_top(kind: int, u: float) -> float:
	var round_ := sqrt(maxf(1.0 - u * u, 0.0))
	match kind:
		BELL: return -1.5 * pow(cos(u * PI / 2.0), 1.25) if absf(u) < 1.0 else 0.0
		PARASOL: return -0.42 * round_ - 0.16 * exp(-u * u * 28.0)
		FUNNEL: return 0.22 * (1.0 - u * u) - 0.1 + 0.05 * sin(u * 8.0) * round_
		BALL: return -round_
	return -0.8 * round_ + 0.16 * absf(u)

func _cap_under(kind: int, u: float) -> float:
	var round_ := sqrt(maxf(1.0 - u * u, 0.0))
	match kind:
		BELL: return 0.02 - 0.12 * round_
		PARASOL: return 0.05 - 0.1 * round_
		FUNNEL: return 0.95 * (1.0 - pow(absf(u), 0.6)) + 0.06
		BALL: return 0.45 * round_
	return 0.16 - 0.14 * round_

func _draw_fog() -> void:
	if power <= 0.0:
		return
	_draw_puffs(_fog, 1, 0.09)  # перед героем — лёгкая дымка: он и враги должны быть видны
	for i in 16:  # споры всплывают
		var rise := fmod(_time * 0.16 + i * 0.37, 1.0)
		var x := sin(i * 12.9) * reach() * 0.85 + sin(_time * 1.5 + i) * 12.0
		_fog.draw_circle(Vector2(x, -rise * HEIGHT * 1.7), 1.6 + fmod(i * 0.7, 1.6), Color(0.8, 1.0, 0.5, sin(rise * PI) * lerpf(0.35, 0.9, surge()) * power))

# Каждый второй клуб — в своём слое: нечётные перед героем, чётные позади
func _draw_puffs(layer: Node2D, first: int, alpha: float) -> void:
	if power <= 0.0:
		return
	var tide := surge()
	var wide := reach()
	for i in range(first, PUFFS, 2):
		var puff: Array = _puffs[i]
		var swirl := Vector2(sin(_time * 0.6 + puff[3]) * 22.0, cos(_time * 0.8 + puff[3]) * 9.0)
		var at := Vector2(puff[0].x * wide * 0.9, -puff[0].y * HEIGHT * lerpf(0.45, 1.0, tide) * (0.5 + 0.5 * power) - 10.0) + swirl
		var size: float = puff[1] * lerpf(0.7, 1.05, tide) * (0.6 + 0.4 * power) * (1.0 + 0.12 * sin(_time * 1.1 + puff[3]))
		layer.draw_texture_rect(GasCloud.soft_circle(), Rect2(at - Vector2(size, size * 0.7), Vector2(size * 2.0, size * 1.4)), false, Color(puff[2], alpha * lerpf(0.6, 1.0, tide) * power))
