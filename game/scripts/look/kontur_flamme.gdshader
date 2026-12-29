shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, ambient_light_disabled;
// Kontur um Funke. Bewegt sich genau wie flame.gdshader, sonst klafft sie auf.
uniform float strength = 1.0;
uniform vec3 wind = vec3(0.0);
uniform float pixels = 3.5;

void vertex() {
	float height = clamp(VERTEX.y / 1.15, 0.0, 1.0);
	float sway = height * height;
	vec3 normal = NORMAL;
	VERTEX.x += sin(TIME * 7.0 + VERTEX.y * 5.0) * 0.09 * sway * strength;
	VERTEX.z += cos(TIME * 5.3 + VERTEX.y * 4.0) * 0.06 * sway * strength;
	VERTEX.xz += wind.xz * sway * 0.9;
	VERTEX.y += (wind.y * -0.8 - dot(wind.xz, wind.xz) * 0.35) * sway;
	VERTEX += normal * sin(VERTEX.y * 13.0 - TIME * 9.0 + atan(VERTEX.x, VERTEX.z) * 2.0) * 0.016 * smoothstep(0.15, 0.6, height) * strength;
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	clip.xy += normalize((MODELVIEW_NORMAL_MATRIX * normal).xy + 0.0001) * pixels / 540.0 * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = vec3(0.34, 0.025, 0.008);
}
