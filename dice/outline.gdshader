shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
#include "res://dice/boil.gdshaderinc"

uniform float cel = 0.0;

void vertex() {
	vec3 bevel = normalize(VERTEX - clamp(VERTEX,vec3(-.4),vec3(.4)));
	VERTEX = ink_shape(VERTEX,cel) + .025 * bevel;
}

void fragment() {
	ALBEDO = vec3(0.0);
}
