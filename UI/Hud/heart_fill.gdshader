shader_type canvas_item;
render_mode unshaded;
// Сердечко наполняется снизу вверх, как стакан. level: 0 — пустое, 1 — полное

uniform float level : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float height = 1.0 - UV.y;
	float moving = step(0.005, level) * step(level, 0.995);      // у пустого и полного волн нет
	float surface = mix(-0.05, 1.05, level) + sin(UV.x * 9.0 + TIME * 3.0) * 0.025 * moving;
	float filled = 1.0 - smoothstep(surface - 0.02, surface + 0.02, height);
	float foam = moving * (1.0 - smoothstep(0.0, 0.06, abs(height - surface)));
	vec3 empty = vec3(0.34, 0.06, 0.10);
	vec3 full = mix(vec3(0.78, 0.02, 0.14), vec3(1.0, 0.36, 0.30), height);  // тон светлеет кверху
	vec3 color = mix(empty, full, filled) * mix(0.05, 1.2, tex.r);  // чёрное в картинке — обводка
	COLOR = vec4(color + foam * tex.r * vec3(0.45, 0.35, 0.3), tex.a);
}
