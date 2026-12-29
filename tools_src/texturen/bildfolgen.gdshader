shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Bildfolgen und Einzelbilder für die Effekseer-Effekte. Bildfolgen: 8 x 8 Bilder, von links oben nach rechts unten.
uniform int art = 0;

float h1(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += a * noise(p); a *= 0.5; p = p * 2.03 + 7.1; } return s / 0.97; }
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }

// Flammenzunge: wächst, züngelt, reißt ab. Weißglut innen, dunkles Rot außen.
vec4 flamme(vec2 p, float t) {
	float up = (0.92 - p.y) / 0.84;
	float grown = smoothstep(0.0, 0.25, t);
	float sway = (fbm(vec2(up * 2.2 - t * 3.6, 3.0)) - 0.5) * 0.42 * up;
	float x = (p.x - 0.5 - sway) * 2.0;
	float bottom = smoothstep(0.45, 1.0, t) * 0.8;
	float tall = up / max(grown, 0.05);
	float wide = 0.5 * pow(clamp(1.0 - tall, 0.0, 1.0), 0.62) * smoothstep(-0.02 + bottom, 0.16 + bottom, up);
	float n = fbm(vec2(x * 2.4 + 9.0, up * 2.8 - t * 5.5));
	float fine = fbm(vec2(x * 6.0 + 2.0, up * 6.0 - t * 9.0));
	float body = wide - abs(x) + (n - 0.52) * 0.55 + (fine - 0.5) * 0.18;
	body -= smoothstep(0.55, 1.0, t) * 0.35 + smoothstep(0.95, 1.15, tall);
	float a = smoothstep(0.0, 0.10, body) * step(0.0, up) * smoothstep(0.0, 0.05, p.x) * smoothstep(1.0, 0.95, p.x);
	float hot = clamp(body * 2.4 + (0.35 - up) * 0.5, 0.0, 1.0);
	vec3 c = mix(vec3(0.75, 0.07, 0.01), vec3(1.0, 0.36, 0.03), smoothstep(0.0, 0.3, hot));
	c = mix(c, vec3(1.0, 0.74, 0.2), smoothstep(0.25, 0.65, hot));
	c = mix(c, vec3(1.0, 0.96, 0.7), smoothstep(0.65, 1.0, hot));
	return vec4(c, a * (1.0 - smoothstep(0.85, 1.0, t)));
}

// Rauch oder Dampf: quillt auf, bekommt Löcher. Oben links heller, damit er Körper hat.
vec4 rauch(vec2 p, float t) {
	vec2 q = p - 0.5;
	float body = 0.0; float light = 0.0;
	// Mehrere weiche Ballen, die auseinanderziehen
	for (int i = 0; i < 9; i++) {
		float f = float(i); float w = f * 2.4 + 0.7;
		vec2 at = vec2(cos(w), sin(w)) * (0.05 + 0.028 * f) * mix(0.55, 1.15, sqrt(t));
		float size = mix(0.13, 0.21, sqrt(t)) * (0.75 + 0.5 * h1(vec2(f, 3.0)));
		vec2 d = (q - at) / size; float puff = exp(-dot(d, d) * 1.5);
		body += puff; light += puff * (0.86 - d.y * 0.16 - d.x * 0.07);
	}
	light /= max(body, 0.001);
	float n = fbm(q * 5.0 + vec2(3.0, t * 1.5));
	float a = smoothstep(0.12, 1.1, body * (0.55 + n * 0.9) - t * 0.5);
	return vec4(vec3(clamp(light + (n - 0.5) * 0.3, 0.6, 1.0)), a * smoothstep(0.49, 0.34, length(q)) * (1.0 - smoothstep(0.7, 1.0, t)));
}

// Wasserkrone von der Seite: Wand steigt, zerfällt in Tropfen.
vec4 platsch(vec2 p, float t) {
	float a = 0.0; float shine = 0.0;
	vec2 q = vec2(p.x - 0.5, 0.94 - p.y);
	float high = sin(min(t * 1.35, 1.0) * 3.1416) * 0.42;
	float wide = mix(0.1, 0.36, sqrt(t));
	float edge = high * (0.55 + 0.45 * abs(sin(q.x * 34.0 + 0.6))) * (0.65 + 0.5 * noise(vec2(q.x * 13.0, t * 3.0)));
	float wall = smoothstep(0.012, -0.012, abs(q.x) - wide - q.y * 0.25) * smoothstep(0.012, -0.012, q.y - edge) * step(0.0, q.y);
	wall *= 1.0 - smoothstep(0.35, 0.62, t) * smoothstep(0.3, 0.6, noise(q * 26.0) + t * 0.3);
	a = wall * mix(0.25, 0.75, clamp(q.y / max(edge, 0.01), 0.0, 1.0)) * smoothstep(0.0, 0.10, q.y); shine = smoothstep(0.05, 0.0, abs(q.y - edge)) * wall;
	for (int i = 0; i < 22; i++) {
		float f = float(i); float x0 = (h1(vec2(f, 1.0)) - 0.5) * 0.3; float vx = (h1(vec2(f, 2.0)) - 0.5) * 0.75 + x0; float vy = 0.7 + h1(vec2(f, 3.0)) * 1.0;
		vec2 at = vec2(x0 + vx * t, 0.02 + vy * t - 1.55 * t * t);
		float size = mix(0.024, 0.008, t) * (0.6 + h1(vec2(f, 4.0)));
		float d = length((q - at) * vec2(1.0, 0.8)) - size;
		float drop = smoothstep(0.006, -0.004, d) * step(0.0, q.y);
		a = max(a, drop); shine = max(shine, drop * smoothstep(size * 0.6, 0.0, length(q - at - vec2(-size, size) * 0.3)));
	}
	return vec4(mix(vec3(0.42, 0.76, 0.98), vec3(1.0), clamp(shine, 0.0, 1.0)), clamp(a, 0.0, 1.0) * (1.0 - smoothstep(0.88, 1.0, t)));
}

vec4 einzelbild(vec2 uv) {
	vec2 p = uv * 2.0 - 1.0; float r = length(p); float w = atan(p.y, p.x); vec3 c = vec3(1.0); float a = 0.0;
	if (art == 3) { // Schneeflocke
		float s = 3.1416 / 3.0; float v = abs(mod(w + s * 0.5, s) - s * 0.5); vec2 q = vec2(cos(v), sin(v)) * r;
		a = smoothstep(0.035, 0.015, seg(q, vec2(0.0), vec2(0.88, 0.0)));
		for (int i = 0; i < 4; i++) { float f = 0.28 + float(i) * 0.17; a = max(a, smoothstep(0.03, 0.012, seg(q, vec2(f, 0.0), vec2(f + 0.15 - float(i) * 0.015, 0.21 - float(i) * 0.04)))); }
		a = max(a, smoothstep(0.03, 0.01, abs(q.x * 0.98 + q.y * 0.3 - 0.2))); a = max(a, exp(-r * 4.0) * 0.45);
	} else if (art == 4) { // Eissplitter
		vec2 q = p * mat2(vec2(1.0, 0.12), vec2(-0.12, 1.0)); float side = q.x > 0.0 ? 0.42 : 0.28;
		float d = abs(q.x) / side + abs(q.y + 0.1) / (q.y > -0.1 ? 0.95 : 0.8) - 1.0;
		a = smoothstep(0.03, -0.02, d); c = mix(vec3(0.5, 0.83, 1.0), vec3(1.0), q.x > 0.0 ? 0.25 : 0.75); c += smoothstep(0.05, 0.0, abs(q.x)) * 0.4; a *= 0.92;
	} else if (art == 5) { // Tropfen
		float up = -p.y; float wide = up < -0.2 ? sqrt(max(0.36 - pow(up + 0.2, 2.0), 0.0)) : 0.6 * pow(max(1.0 - (up + 0.2) / 1.1, 0.0), 1.4);
		a = smoothstep(0.03, -0.03, abs(p.x) - wide) * smoothstep(0.0, 0.08, wide); c = mix(vec3(0.35, 0.7, 0.95), vec3(0.75, 0.93, 1.0), smoothstep(0.1, 0.7, wide - abs(p.x) + p.y * 0.3)); c = mix(c, vec3(1.0), smoothstep(0.16, 0.08, length((p - vec2(-0.2, 0.15)) * vec2(1.4, 0.8))));
	} else if (art == 6) { // Herz
		vec2 q = vec2(abs(p.x) * 1.1, -p.y * 1.1 + 0.05); float d = q.x * q.x + pow(q.y - pow(q.x, 0.66) * 0.75, 2.0) - 0.42;
		a = smoothstep(0.05, -0.03, d); c = mix(vec3(0.82), vec3(1.0), smoothstep(0.0, -0.3, d));
	} else if (art == 7) { // Funkenstrich, senkrecht
		a = pow(clamp(1.0 - abs(p.x) * 6.0 / (1.0 - abs(p.y) * 0.8), 0.0, 1.0), 1.4) * pow(clamp(1.0 - abs(p.y), 0.0, 1.0), 0.7);
	} else if (art == 8) { // Popcorn
		float d = 1.0; for (int i = 0; i < 6; i++) { float f = float(i) * 1.047; d = min(d, length(p - vec2(cos(f), sin(f)) * 0.4 * (0.8 + 0.3 * h1(vec2(float(i), 8.0)))) - 0.3); } d = min(d, r - 0.4);
		a = smoothstep(0.03, -0.03, d); c = mix(vec3(0.98, 0.84, 0.55), vec3(1.0, 0.98, 0.9), smoothstep(0.0, -0.22, d + noise(p * 6.0) * 0.12)); c = mix(c, vec3(0.8, 0.5, 0.18), smoothstep(0.2, 0.08, r));
	} else if (art == 9) { // Blase
		a = smoothstep(0.9, 0.86, r) * mix(0.12, 0.85, smoothstep(0.6, 0.88, r)); float g = smoothstep(0.24, 0.1, length(p - vec2(-0.35, -0.4))); a = max(a, g); c = mix(vec3(0.7, 0.92, 1.0), vec3(1.0), g);
	} else if (art == 10) { // Papierschnipsel
		a = smoothstep(0.02, -0.02, max(abs(p.x) - 0.42, abs(p.y + sin(p.x * 4.0) * 0.12) - 0.7)); c = vec3(0.82 + 0.18 * step(0.0, sin(p.x * 4.0 + p.y)));
	} else if (art == 11) { // Schockwelle, für den Ring: außen hell, innen auslaufend
		a = smoothstep(0.0, 0.12, uv.y) * pow(1.0 - uv.y, 1.6) * (0.75 + 0.25 * noise(vec2(uv.x * 24.0, uv.y * 5.0)));
	} else if (art == 12) { // Lichtstrahlen
		float n = noise(vec2(w * 5.0 + 20.0, 1.0)) * noise(vec2(w * 11.0 + 50.0, 4.0)); a = smoothstep(0.1, 0.55, n) * pow(clamp(1.0 - r, 0.0, 1.0), 1.3) + pow(clamp(1.0 - r * 2.2, 0.0, 1.0), 2.0);
	} else if (art == 13) { // Musiknote
		float d = length((p - vec2(-0.25, 0.55)) * mat2(vec2(0.95, 0.3), vec2(-0.3, 1.25))) - 0.3; d = min(d, seg(p, vec2(0.02, 0.5), vec2(0.02, -0.75)) - 0.06); d = min(d, seg(p, vec2(0.02, -0.75), vec2(0.5, -0.35)) - 0.09); a = smoothstep(0.03, -0.02, d);
	}
	return vec4(clamp(c, 0.0, 1.0), clamp(a, 0.0, 1.0));
}

void fragment() {
	if (art > 2) { COLOR = einzelbild(UV); }
	else {
		vec2 cell = floor(UV * 8.0); vec2 p = fract(UV * 8.0); float t = (cell.x + cell.y * 8.0) / 63.0;
		COLOR = art == 0 ? flamme(p, t) : art == 1 ? rauch(p, t) : platsch(p, t);
	}
}
