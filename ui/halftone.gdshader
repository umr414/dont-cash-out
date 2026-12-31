shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Screen the finished page once. Each ink has its own angle, but every
// object, including the 3D die and dialogs, shares the same paper coordinates.
uniform sampler2D page : hint_screen_texture, repeat_disable, filter_nearest;
uniform bool poster = false;

float screen_dot(vec2 grid, float amount, float aa) {
	// Above half coverage the visible spots are the gaps between ink dots.
	float inverse = step(0.5, amount);
	float area = min(amount, 1.0 - amount);
	float radius = sqrt(area * 0.31830989);
	vec2 p = fract(grid + 0.5 * inverse) - 0.5;
	float dot_mask = 1.0 - smoothstep(radius - aa, radius + aa, length(p));
	dot_mask *= smoothstep(0.0, 0.018, area);
	return mix(dot_mask, 1.0 - dot_mask, inverse);
}

vec3 overprint(vec4 inks) {
	vec3 paper = vec3(1.0) - inks.x * vec3(0.96, 0.23, 0.05);
	paper *= vec3(1.0) - inks.y * vec3(0.04, 0.94, 0.43);
	paper *= vec3(1.0) - inks.z * vec3(0.01, 0.08, 0.98);
	return paper * (1.0 - 0.96 * inks.w);
}

void fragment() {
	vec3 base = texture(page, SCREEN_UV).rgb;
	float light = max(base.r, max(base.g, base.b));
	float low = min(base.r, min(base.g, base.b));
	float chroma = smoothstep(0.05, 0.32, light - low);
	// Use more black ink in neutral areas to keep gray foil neutral.
	float key = (1.0 - light) * mix(0.79, 0.54, chroma);
	vec4 tints = clamp(vec4(1.0 - base / (1.0 - key), key), 0.0, 1.0);
	// The last two panels have a heavier black impression on the red.
	// Keep the same registration, angles and dot pitch as the rest of the book.
	float red = poster ? smoothstep(0.22, 0.58, base.r - max(base.g, base.b)) : 0.0;
	// 72 screen cells across the short axis at every zoom and orientation.
	float pitch = max(4.0, 1.0 / (72.0 * max(SCREEN_PIXEL_SIZE.x, SCREEN_PIXEL_SIZE.y)));
	vec2 pos = SCREEN_UV / (SCREEN_PIXEL_SIZE * pitch);
	float aa = 0.57 / pitch;
	vec2 plate = vec2(pos.x + pos.y, pos.y - pos.x) * 0.707107;
	if (poster) {
		// Vary ink load by printed cell. The grain stays still across frames.
		vec2 cell = fract(floor(plate) * vec2(0.1031, 0.0973));
		cell += dot(cell, cell.yx + 33.33);
		float load = fract((cell.x + cell.y) * cell.x);
		tints.w = mix(tints.w, 0.048 + 0.137 * load, red);
	}
	vec4 dots = vec4(
		screen_dot(mat2(vec2(0.965926, -0.258819), vec2(0.258819, 0.965926)) * pos, tints.x, aa),
		screen_dot(mat2(vec2(0.258819, -0.965926), vec2(0.965926, 0.258819)) * pos, tints.y, aa),
		screen_dot(pos, tints.z, aa),
		screen_dot(plate, tints.w, aa)
	);
	// Center the print around the original palette. Keep type solid black,
	// and use a lighter impression on the ivory stock than on colored fills.
	float stock = smoothstep(0.79, 0.865, low);
	float strength = mix(mix(0.18, 0.34, chroma), 0.115, stock) * smoothstep(0.26, 0.77, light);
	// Slate paper sits just above the black cutoff. Give it a readable
	// impression on the same CMYK plates, tapering to zero on solid ink.
	float dark_stock = smoothstep(0.035, 0.125, low) * (1.0 - smoothstep(0.30, 0.60, light));
	strength = max(strength, 0.14 * dark_stock);
	vec3 print_delta = overprint(dots) - overprint(tints);
	vec3 color = base + strength * print_delta;
	if (poster) {
		vec3 scarlet = base + vec3(0.105, 0.051, 0.055) + 0.15 * print_delta;
		color = mix(color, scarlet * (1.0 - 0.79 * dots.w), red);
	}
	COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
}
