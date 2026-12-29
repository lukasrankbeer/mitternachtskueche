shader_type spatial;
// Eiswürfels Körper: klarer Rand, milchiger Kern, Risse und Luftbläschen, die unter der Oberfläche liegen.
uniform float strength = 0.45; // Leuchten, steigt mit der Kraft
uniform vec3 color : source_color = vec3(0.56, 0.89, 1.0);
uniform sampler2D rauschen : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
varying vec3 at;
varying vec3 seen;
varying vec3 out_way;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }

void vertex() {
	at = VERTEX;
	out_way = NORMAL;
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	seen = normalize(VERTEX - eye);
}

void fragment() {
	vec3 w = abs(out_way);
	vec3 deep = at + seen * 0.16;
	vec2 p = w.y > max(w.x, w.z) ? deep.xz : w.x > w.z ? deep.zy : deep.xy;
	vec2 skin = w.y > max(w.x, w.z) ? at.xz : w.x > w.z ? at.zy : at.xy;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.2);
	float crack = 1.0 - smoothstep(0.0, 0.022, abs(texture(rauschen, p * 0.55 + 0.13).g - 0.5));
	float veil = texture(rauschen, p * 0.9).r;
	vec2 cell = floor(p * 9.0);
	float pick = hash(cell);
	vec2 spot = fract(p * 9.0) - 0.5 - (vec2(pick, hash(cell + 5.0)) - 0.5) * 0.5;
	float air = step(0.72, pick) * smoothstep(0.05, 0.0, abs(length(spot) - 0.09 - pick * 0.08));
	float high = clamp(at.y / 0.66 + 0.5, 0.0, 1.0);
	vec3 c = mix(vec3(0.10, 0.44, 0.70), color, clamp(high * 0.75 + veil * 0.35, 0.0, 1.0));
	c = mix(c, vec3(0.92, 0.99, 1.0), clamp(crack * 0.45 + air * 0.55 + smoothstep(0.8, 1.0, high) * 0.45, 0.0, 1.0));
	NORMAL_MAP = texture(relief, skin * 0.6).rgb;
	NORMAL_MAP_DEPTH = 0.35;
	ALBEDO = c * 0.85;
	EMISSION = c * strength * (0.55 + 0.45 * high) + vec3(0.7, 0.95, 1.0) * rim * (0.35 + strength * 0.6);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	CLEARCOAT = 0.8;
	CLEARCOAT_ROUGHNESS = 0.05;
}
