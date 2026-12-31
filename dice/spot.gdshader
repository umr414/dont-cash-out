shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

#include "res://dice/boil.gdshaderinc"
uniform vec4 paint : source_color = vec4(1.0);
uniform float cel = 0.0;
varying vec3 up;
varying float number;

// Face borders, pits and edges share one of three discrete ink passes.
float scrawl(vec2 coord, float phase) {
	return sin(dot(coord,vec2(12.3,5.7))+phase)*0.005
		+ sin(dot(coord,vec2(-8.7,27.4))-phase*2.0)*0.0038
		+ sin(dot(coord,vec2(43.2,67.2))+phase)*0.0021;
}

void vertex() {
	number = UV2.x;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	VERTEX = ink_shape(VERTEX,cel);
}

void fragment() {
	vec2 pos = UV - vec2(0.5);
	float phase = cel*2.094395 + number;
	vec2 xy = pos + vec2(scrawl(UV, phase), scrawl(UV.yx, phase+1.0));
	vec2 q = abs(xy);
	float outer = max(q.x,q.y);
	float edge = smoothstep(0.455,0.467,outer);
	float face = floor(number + 0.5);
	float pit = 1.0;
	if (face == 1.0 || face == 3.0 || face == 5.0) {
		pit = length(xy) - (face == 1.0 ? 0.134 : 0.09);
	}
	if (face == 2.0 || face == 3.0) {
		pit = min(pit, min(length(xy-vec2(0.24)),length(xy+vec2(0.24)))-0.097);
	}
	if (face >= 4.0) {
		pit = min(pit,length(q-vec2(0.241))-0.091);
	}
	if (face == 6.0) {
		pit = min(pit,length(q-vec2(0.241,0.0))-0.091);
	}
	float mark = 1.0-smoothstep(-0.007,0.007,pit);
	// Printed dots instead of lighting. Their spacing stays fixed on the face.
	vec2 press = vec2(UV.x+UV.y,UV.x-UV.y)*10.1;
	float radius = up.y > 0.65 ? 0.0 : (up.z > 0.65 ? 0.127 : 0.253);
	radius += (up.y < 0.65 && outer > 0.39) ? 0.13 : 0.0;
	float dot_dist = length(fract(press)-vec2(0.5));
	float soften = min(0.20,max(0.035,fwidth(dot_dist)*0.55));
	float halftone = radius > 0.0 ? 1.0-smoothstep(radius-soften,radius+soften,dot_dist) : 0.0;
	float ink = max(max(mark,edge),halftone*smoothstep(0.018,0.058,pit));
	ALBEDO = mix(paint.rgb,vec3(0.0),ink);
}
