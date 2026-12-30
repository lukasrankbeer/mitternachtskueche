shader_type spatial;
render_mode unshaded, shadows_disabled, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;
// Umriss einer Figur, der nur dort leuchtet, wo etwas vor ihr steht. Steht nichts davor, ist er unsichtbar.
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
uniform vec3 color : source_color = vec3(1.0, 0.5, 0.15);
uniform bool cube = false;
uniform float strength = 1.0;
// So viel näher muss das Hindernis sein. Hut und Hände der Figur selbst zählen nicht.
const float BEHIND = 0.75;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	float raw = texture(depth_map, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	raw = raw * 2.0 - 1.0;
#endif
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float front = seen.z / seen.w - VERTEX.z;
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float shape;
	if (cube) {
		shape = box(p, vec2(0.6), 0.18);
	} else {
		// Tropfen mit wehender Spitze
		p.x += sin(TIME * 5.0 + p.y * 3.0) * 0.06 * smoothstep(0.0, 1.0, p.y);
		float wide = 0.62 * sqrt(max(1.0 - pow(max(-(p.y + 0.15) / 0.62, 0.0), 2.0), 0.0)) * (1.0 - smoothstep(-0.15, 0.95, p.y));
		shape = (abs(p.x) - wide) * 0.8 + max(-(p.y + 0.74), 0.0) + max(p.y - 0.9, 0.0);
	}
	float edge = 1.0 - smoothstep(0.03, 0.09, abs(shape + 0.06));
	float fill = 1.0 - smoothstep(-0.02, 0.02, shape);
	vec2 eye = vec2(abs(p.x) - 0.2, (p.y + 0.12) * 0.75);
	float eyes = 1.0 - smoothstep(0.075, 0.1, length(eye));
	float glow = (1.0 - smoothstep(0.0, 0.3, shape)) * 0.25;
	ALBEDO = mix(color, vec3(1.0), max(eyes, edge * 0.35)) * 1.25;
	ALPHA = max(max(fill * 0.42, edge * 0.95), max(eyes * fill, glow)) * smoothstep(BEHIND, BEHIND + 0.35, front) * strength;
}
