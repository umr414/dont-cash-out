shader_type canvas_item;
render_mode unshaded;
#include "res://dice/boil.gdshaderinc"
#include "res://dice/print_face.gdshaderinc"

uniform float cel = 0.0;
uniform vec2 center;
uniform float unit_size;
uniform mat3 turn;
uniform mat3 view_turn;
varying vec3 up;
varying float number;
varying float projected_y;
varying float ink_frame;

void vertex() {
	vec3 point = CUSTOM0.xyz;
	number = CUSTOM0.w;
	ink_frame = cel;
	up = turn * CUSTOM1.xyz;
	vec3 shape = ink_shape(point, cel);
	if (number < 0.0) {
		shape += 0.025 * normalize(point - clamp(point, vec3(-0.4), vec3(0.4)));
	}
	vec3 projected = view_turn * shape;
	VERTEX = center + projected.xy * vec2(unit_size, -unit_size);
	projected_y = VERTEX.y;
}

void fragment() {
	// A convex die only needs its front-facing triangles. The signed UV
	// area reverses on the back, accounting for the viewport's Y direction.
	vec2 dx = dFdx(UV * 256.0);
	vec2 dy = dFdy(UV * 256.0);
	float winding = (dx.x * dy.y - dx.y * dy.x) * dFdy(projected_y);
	if (winding <= 0.0) {
		discard;
	}
	vec3 fill = vec3(0.0);
	if (number > 0.0) {
		fill = vec3(printed_face(UV, ink_frame, number, up));
	}
	COLOR = vec4(fill, 1.0);
}
