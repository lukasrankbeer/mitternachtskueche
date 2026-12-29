shader_type canvas_item;
// Schrift aus Feuer und Eis. cold: 0 Flamme, 1 Eis, 2 links Feuer und rechts Eis.
// Helles ist die Schrift selbst, Dunkles ihr Umriss.
uniform vec2 size = vec2(400.0, 80.0);
uniform float cold = 2.0;
uniform float lively = 1.0;
uniform sampler2D rauschen : repeat_enable, filter_linear_mipmap;
uniform sampler2D risse : repeat_enable, filter_linear_mipmap;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

vec3 fire(float up, float n) {
	// Unten weißglühend, nach oben orange bis rot
	float hot = 1.0 - up * 0.95 + (n - 0.5) * 0.85;
	vec3 c = mix(vec3(1.0, 0.27, 0.05), vec3(1.0, 0.47, 0.06), smoothstep(0.05, 0.4, hot));
	c = mix(c, vec3(1.0, 0.79, 0.24), smoothstep(0.35, 0.72, hot));
	return mix(c, vec3(1.0, 0.97, 0.80), smoothstep(0.7, 1.05, hot));
}

vec3 frost(float up, float n, float crack) {
	// Oben liegt Reif, darunter klares Eis mit Rissen
	float clear = 1.0 - up + (n - 0.5) * 0.5;
	vec3 c = mix(vec3(0.95, 0.99, 1.0), vec3(0.56, 0.88, 1.0), smoothstep(0.2, 0.55, clear));
	c = mix(c, vec3(0.20, 0.60, 0.93), smoothstep(0.55, 1.05, clear));
	return mix(c, vec3(0.97, 1.0, 1.0), crack * 0.85);
}

void fragment() {
	float n = texture(rauschen, at / 210.0 + vec2(0.0, TIME * 0.22 * lively)).r;
	float still = texture(rauschen, at / 170.0).r;
	float up = clamp(1.0 - (at.y / size.y - 0.18) / 0.64, 0.0, 1.0);
	float side = cold > 1.5 ? smoothstep(-0.09, 0.09, at.x / size.x - 0.5 + (still - 0.5) * 0.25) : cold;
	if (max(COLOR.r, max(COLOR.g, COLOR.b)) > 0.5) {
		float crack = smoothstep(0.5, 0.95, texture(risse, at / 220.0 + 0.37).r);
		vec3 c = mix(fire(up, n), frost(up, still, crack), side);
		float shine = smoothstep(26.0, 0.0, abs(at.x + at.y * 0.5 - mod(TIME * 380.0, 2600.0)));
		COLOR.rgb = c + shine * 0.3 * side;
	} else {
		COLOR.rgb = mix(vec3(0.17, 0.02, 0.012), vec3(0.012, 0.085, 0.18), side);
	}
}
