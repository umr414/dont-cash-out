shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

#include "res://dice/boil.gdshaderinc"
#include "res://dice/print_face.gdshaderinc"
uniform float cel = 0.0;
varying vec3 up;
varying float number;

void vertex() {
	number = UV2.x;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	VERTEX = ink_shape(VERTEX,cel);
}

void fragment() {
	ALBEDO = vec3(printed_face(UV, cel, number, up));
}
