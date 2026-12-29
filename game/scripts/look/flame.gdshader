shader_type spatial;
// Funkes Körper: weißgelbe Glut unten, darüber Zungen, die nach oben wandern. Die Spitze flackert.
uniform float strength = 1.0;
uniform float dim = 0.0;
uniform vec3 wind = vec3(0.0); // wohin die Spitze weht, y: gestreckt oder gestaucht
uniform sampler2D rauschen : repeat_enable, filter_linear_mipmap;
varying float height;
varying vec3 at;

void vertex() {
	height = clamp(VERTEX.y / 1.15, 0.0, 1.0);
	at = VERTEX;
	float sway = height * height;
	VERTEX.x += sin(TIME * 7.0 + VERTEX.y * 5.0) * 0.09 * sway * strength;
	VERTEX.z += cos(TIME * 5.3 + VERTEX.y * 4.0) * 0.06 * sway * strength;
	VERTEX.xz += wind.xz * sway * 0.9;
	VERTEX.y += (wind.y * -0.8 - dot(wind.xz, wind.xz) * 0.35) * sway;
	// Beulen, die am Körper hochlaufen
	VERTEX += NORMAL * sin(VERTEX.y * 13.0 - TIME * 9.0 + atan(VERTEX.x, VERTEX.z) * 2.0) * 0.016 * smoothstep(0.15, 0.6, height) * strength;
}

void fragment() {
	float around = atan(at.x, at.z) / 6.2832;
	float n = texture(rauschen, vec2(around * 2.0, at.y * 0.55 - TIME * 0.42)).r;
	float fine = texture(rauschen, vec2(around * 4.0 + 0.3, at.y * 1.1 - TIME * 0.8)).g;
	float lick = clamp(height + (n - 0.5) * 0.62 + (fine - 0.5) * 0.26, 0.0, 1.0);
	vec3 core = vec3(1.0, 0.72, 0.24);
	vec3 low = vec3(1.0, 0.5, 0.07);
	vec3 mid = vec3(1.0, 0.27, 0.015);
	vec3 high = vec3(0.8, 0.05, 0.008);
	vec3 c = mix(core, low, smoothstep(0.0, 0.2, lick));
	c = mix(c, mid, smoothstep(0.18, 0.5, lick));
	c = mix(c, high, smoothstep(0.52, 0.95, lick));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	c = mix(c, vec3(1.0, 0.32, 0.03), rim * 0.55);
	c = mix(c, vec3(0.3, 0.12, 0.09) * (0.7 + n * 0.6), dim * 0.8);
	ALBEDO = c * 0.3;
	EMISSION = c * mix(1.0 + 0.12 * sin(TIME * 11.0) * sin(TIME * 7.3), 0.12, dim);
	ROUGHNESS = 0.8;
}
