shader_type canvas_item;
render_mode unshaded;

// Сплошная заливка силуэта: враг белеет в миг удара
uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	COLOR.rgb = tint.rgb;
}
