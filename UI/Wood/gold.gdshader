shader_type canvas_item;
render_mode unshaded;
// Золотой перелив букв: сверху светлее, снизу темнее.
// Переливаются только тёплые цвета. Белое и серое (доски, значки) не меняется.

uniform float cap = 20.0;   // высота заглавной буквы

const vec3 TOP = vec3(1.0, 1.2, 1.9);
const vec3 BOTTOM = vec3(0.86, 0.64, 0.45);

varying float up;
varying float warm;

void vertex() {
	up = -VERTEX.y / cap;
	warm = 1.0 - smoothstep(0.6, 0.72, COLOR.b / max(COLOR.r, 0.001));
}

void fragment() {
	float t = clamp(up, 0.0, 1.0) * 2.0;
	vec3 gain = t < 1.0 ? mix(BOTTOM, vec3(1.0), t) : mix(vec3(1.0), TOP, t - 1.0);
	COLOR.rgb *= mix(vec3(1.0), gain, warm);
}
