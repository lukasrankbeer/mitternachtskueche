shader_type spatial;
render_mode depth_draw_always;
// Oberfläche der Dinge. Heiß flimmert, kalt glitzert, damit die Farbe nie der einzige Hinweis ist.
uniform vec3 color : source_color;
uniform int look = 0; // 0 schlicht, 1 Wasser, 2 Eis, 3 heiß, 4 abgekühlt
uniform float alpha = 1.0;
uniform float cracks = 0.0;
varying vec3 world;
varying vec3 face;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }

float cells(vec2 p) {
	vec2 cell = floor(p);
	float a = 9.0;
	float b = 9.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
		vec2 at = cell + vec2(float(x), float(y));
		float d = distance(p, at + vec2(hash(at), hash(at + 7.0)));
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	}
	return b - a;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = NORMAL;
}

void fragment() {
	vec3 c = color;
	vec3 glow = vec3(0.0);
	float shine = 0.6;
	if (look == 1) {
		vec2 drift = world.xz * 0.8 + vec2(sin(TIME * 0.7 + world.z), cos(TIME * 0.6 + world.x)) * 0.25;
		float caustic = 1.0 - smoothstep(0.0, 0.16, cells(drift));
		c = mix(c * 0.8, vec3(0.45, 0.75, 0.95), caustic * 0.35);
		shine = 0.15;
	} else if (look == 2) {
		float crack = 1.0 - smoothstep(0.02, 0.06, cells(world.xz * 0.9));
		c = mix(c, vec3(1.0), 0.35);
		c = mix(c, color * 0.45, crack * mix(0.25, 1.0, cracks));
		float spark = hash(floor(world.xz * 9.0));
		glow = vec3(0.7, 0.95, 1.0) * step(0.985, spark) * pow(max(sin(TIME * 2.5 + spark * 900.0), 0.0), 8.0) * 2.0;
		glow += color * 0.12;
		shine = 0.12;
	} else if (look == 3) {
		float shimmer = sin(world.z * 9.0 + sin(world.x * 4.0 + TIME * 3.0) * 0.6 - TIME * 2.0);
		float coil = smoothstep(-0.3, 0.6, sin(world.z * 6.2832 + sin(world.x * 1.2) * 0.8));
		glow = mix(vec3(0.1, 0.01, 0.008), color, coil) * (0.95 + 0.2 * shimmer);
		c = vec3(0.02);
	} else if (look == 4) {
		float coil = smoothstep(-0.3, 0.6, sin(world.z * 6.2832 + sin(world.x * 1.2) * 0.8));
		c = mix(c * 0.6, c * 1.3, coil);
		glow = vec3(1.0, 0.2, 0.01) * coil * cracks * 0.6;
	}
	ALBEDO = c;
	EMISSION = glow;
	ROUGHNESS = shine;
	ALPHA = alpha;
}
