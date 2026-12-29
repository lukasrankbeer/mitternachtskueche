shader_type canvas_item;
// Tafeln und Knöpfe aus Kohle mit Glutrand, aus Eis mit Reif, oder beides nebeneinander.
// Gemalt wird nur, wo die Fläche schwarz ist. Schrift auf Knöpfen bleibt, wie sie ist.
uniform vec2 size = vec2(400.0, 80.0);
uniform float cold = 2.0; // 0 Feuer, 1 Eis, 2 links Feuer und rechts Eis
uniform float heat = 0.35; // wie stark der Rand brennt
uniform float opacity = 0.92;
uniform float round = 18.0;
uniform float tooth = 14.0; // Höhe der Flammen und Zapfen am Rand
uniform sampler2D rauschen : repeat_enable, filter_linear_mipmap;
uniform sampler2D kohle : repeat_enable, filter_linear_mipmap;
uniform sampler2D reif : repeat_enable, filter_linear_mipmap;
uniform sampler2D flammen : repeat_enable, filter_linear_mipmap;
uniform sampler2D zapfen : repeat_enable, filter_linear_mipmap;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

float box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	if (max(COLOR.r, max(COLOR.g, COLOR.b)) < 0.02) {
		float n = texture(rauschen, at / 190.0).r;
		float moving = texture(rauschen, at / 150.0 + vec2(0.0, TIME * 0.16)).r;
		float side = cold > 1.5 ? smoothstep(-0.07, 0.07, at.x / size.x - 0.5 + (n - 0.5) * 0.22) : cold;
		float d = box(at - size * 0.5, size * 0.5, round) + (n - 0.5) * 5.0;
		float inside = smoothstep(1.0, -1.0, d);
		// Füllung
		vec3 coal = vec3(0.115, 0.042, 0.032) * (0.55 + texture(kohle, at / 260.0).r * 1.1);
		float fern = smoothstep(0.5, 0.95, texture(reif, at / 230.0).r);
		vec3 ice = vec3(0.028, 0.115, 0.20) * (0.8 + n * 0.5);
		ice += vec3(0.30, 0.50, 0.60) * fern * smoothstep(-46.0, -2.0, d) * 0.75;
		coal += vec3(0.55, 0.09, 0.012) * smoothstep(-34.0, 0.0, d) * (0.25 + moving) * (0.25 + heat * 0.8);
		vec3 c = mix(coal, ice, side) * (1.0 + heat * 0.7);
		// Rand
		float line = smoothstep(4.2, 0.6, abs(d + 3.0));
		vec3 glow = mix(vec3(0.72, 0.11, 0.015), vec3(1.0, 0.66, 0.16), smoothstep(0.35, 0.7, moving) * (0.35 + heat));
		vec3 rime = mix(vec3(0.25, 0.60, 0.83), vec3(0.92, 0.99, 1.0), smoothstep(0.4, 0.65, n) * (0.4 + heat));
		c = mix(c, mix(glow, rime, side), line * (0.45 + 0.55 * min(heat * 2.0, 1.0)));
		float a = inside * mix(opacity, 1.0, line);
		// Oben züngeln Flammen heraus, unten hängen Zapfen
		float over = -at.y / tooth;
		float mid = smoothstep(round * 0.4, round * 1.6, at.x) * smoothstep(round * 0.4, round * 1.6, size.x - at.x);
		if (over > -0.15) {
			float tall = clamp((over + 0.15) / 1.1, 0.0, 1.0);
			float t = texture(flammen, vec2(at.x / (tooth * 9.0) + TIME * 0.05, 1.0 - tall * (1.05 - 0.4 * moving))).a;
			t *= smoothstep(1.0, 0.75, tall) * (1.0 - side) * mid * step(d, tooth + 8.0) * smoothstep(0.0, 0.3, heat);
			vec3 f = mix(vec3(1.0, 0.62, 0.14), vec3(0.85, 0.13, 0.02), tall);
			c = mix(f, c, a * 0.6);
			a = max(a, t);
		}
		float under = (at.y - size.y) / tooth;
		if (under > -0.15) {
			float deep = clamp((under + 0.15) / 1.1, 0.0, 1.0);
			float t = texture(zapfen, vec2(at.x / (tooth * 8.0), deep)).a * side * mid * smoothstep(1.0, 0.85, deep) * smoothstep(0.0, 0.3, heat);
			c = mix(mix(vec3(0.85, 0.97, 1.0), vec3(0.38, 0.75, 0.95), deep), c, a * 0.6);
			a = max(a, t * 0.92);
		}
		COLOR = vec4(c, a * COLOR.a);
	}
}
