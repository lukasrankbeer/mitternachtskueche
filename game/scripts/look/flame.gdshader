shader_type spatial;
// Flamme: Verlauf von unten nach oben, Spitze flackert.
uniform float strength = 1.0;
uniform float dim = 0.0;
varying float height;

void vertex() {
	height = clamp(VERTEX.y / 1.15, 0.0, 1.0);
	float sway = height * height;
	VERTEX.x += sin(TIME * 7.0 + VERTEX.y * 5.0) * 0.09 * sway * strength;
	VERTEX.z += cos(TIME * 5.3 + VERTEX.y * 4.0) * 0.06 * sway * strength;
}

void fragment() {
	vec3 low = vec3(1.0, 0.62, 0.12);
	vec3 mid = vec3(1.0, 0.33, 0.02);
	vec3 high = vec3(0.89, 0.085, 0.011);
	vec3 c = mix(low, mid, smoothstep(0.02, 0.42, height));
	c = mix(c, high, smoothstep(0.5, 1.0, height));
	c = mix(c, vec3(0.3, 0.12, 0.09), dim * 0.75);
	ALBEDO = c * 0.35;
	EMISSION = c * mix(0.95, 0.12, dim);
	ROUGHNESS = 0.8;
}
