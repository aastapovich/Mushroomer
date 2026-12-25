shader_type canvas_item;
// Плетёный бок корзины, который можно крутить (wicker_basket.gd). Узор — развёртка в 12 градусов, повторяется по кругу.
uniform float turn = 0.0;       // поворот корзины, радианы
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
const float RX = 262.0;
const float RY = 58.0;
const float STEP = 0.20943951;  // 12 градусов
varying vec2 at;                // от середины края корзины

float wide(float low) {
	return mix(RX, 164.0, pow(clamp(low / 340.0, 0.0, 1.0), 1.25));
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float low = at.y - RY;
	float side = 0.0;
	for (int i = 0; i < 6; i++) {   // какая точка бока видна здесь
		side = clamp(at.x / wide(low), -0.999, 0.999);
		low = at.y - RY * sqrt(1.0 - side * side) * mix(1.0, 0.8, clamp(low / 340.0, 0.0, 1.0));
	}
	vec4 straw = texture(weave, vec2((asin(side) - turn) / STEP, low / 345.0));
	float light = clamp(0.62 + 0.42 * side - 0.22 * pow(side, 8.0) - 0.3 * clamp(low / 345.0, 0.0, 1.0), 0.0, 1.0);
	COLOR.rgb = straw.rgb * mix(vec3(0.416, 0.33, 0.275), vec3(1.0), light) * COLOR.rgb;
	COLOR.a = 1.0;
}
