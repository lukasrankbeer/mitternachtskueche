shader_type canvas_item;
// Obere Zeile brennt, untere Zeile ist gefroren. Reines Weiß wird Feuer, reines Türkis wird Eis, alles andere bleibt.
// Jeder Buchstabe hat sein eigenes Feld: y = 0 ist die Grundlinie.
uniform sampler2D rauschen : repeat_enable, filter_linear_mipmap;
uniform sampler2D risse : repeat_enable, filter_linear_mipmap;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	bool ice = COLOR.r < 0.005 && min(COLOR.g, COLOR.b) > 0.995;
	if (COLOR.b <= 0.0 && COLOR.a < 0.995) {
		// Lodernde Zungen hinter den Buchstaben: unten blenden sie aus, damit keine Kante bleibt.
		float tip = smoothstep(-70.0, -125.0, at.y);
		bool front = COLOR.g > 0.0;
		COLOR.rgb = front ? mix(vec3(1.0, 0.70, 0.16), vec3(1.0, 0.36, 0.04), tip) : mix(vec3(0.95, 0.30, 0.03), vec3(0.72, 0.07, 0.01), tip);
		COLOR.a *= smoothstep(-34.0, -74.0, at.y);
	} else if (ice || min(COLOR.r, min(COLOR.g, COLOR.b)) > 0.995) {
		vec2 spot = at;
		if (!ice) {
			float n = texture(rauschen, spot / 230.0 + vec2(0.0, TIME * 0.28)).r;
			float hot = smoothstep(-92.0, 4.0, at.y) * 0.95 + (n - 0.5) * 0.9 + 0.05;
			vec3 c = mix(vec3(0.98, 0.22, 0.04), vec3(1.0, 0.45, 0.05), smoothstep(0.05, 0.4, hot));
			c = mix(c, vec3(1.0, 0.79, 0.24), smoothstep(0.35, 0.72, hot));
			COLOR.rgb = mix(c, vec3(1.0, 0.97, 0.80), smoothstep(0.7, 1.05, hot));
		} else {
			float n = texture(rauschen, spot / 190.0).r;
			float clear = smoothstep(-125.0, 4.0, at.y) + (n - 0.5) * 0.5;
			vec3 c = mix(vec3(0.96, 1.0, 1.0), vec3(0.60, 0.90, 1.0), smoothstep(0.15, 0.5, clear));
			c = mix(c, vec3(0.22, 0.62, 0.94), smoothstep(0.5, 1.05, clear));
			float crack = smoothstep(0.5, 0.95, texture(risse, spot / 260.0 + 0.37).r);
			float shine = smoothstep(40.0, 0.0, abs(at.x + at.y * 0.5 - mod(TIME * 420.0, 3200.0)));
			COLOR.rgb = mix(c, vec3(1.0), crack * 0.8) + shine * 0.35;
		}
	}
}
