shader_type canvas_item;
render_mode unshaded;
uniform sampler2D holes : filter_linear, repeat_disable;

void fragment() {
	// Modulation is already included in COLOR. Keep the foil clipped at the corners.
	vec2 dist = abs((UV - .5) * vec2(226.0,112.0)) - vec2(107.5,50.5);
	float edge = 1.0 - smoothstep(5.0,5.65, length(max(dist,vec2(0.0))));
	COLOR.a *= edge * texture(holes,UV).r;
}
