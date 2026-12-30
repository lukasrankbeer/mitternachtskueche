shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Alle Oberflächen und Masken des Spiels. Jede Oberfläche ist nahtlos kachelbar.
// ausgabe 0: Ton (RGB) und Höhe (A). 1: Normale (RG), Rauheit (B), Mulden (A). 2: Maske, weiß mit Alpha.
uniform int art = 0;
uniform int ausgabe = 0;

float h1(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 h2(vec2 p) { return vec2(h1(p + 3.7), h1(p + 91.3)); }
float noise(vec2 p, vec2 per) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h1(mod(i, per)), h1(mod(i + vec2(1, 0), per)), f.x), mix(h1(mod(i + vec2(0, 1), per)), h1(mod(i + vec2(1, 1), per)), f.x), f.y);
}
float fbm(vec2 uv, vec2 per, int oct) {
	float s = 0.0, a = 0.5, n = 0.0;
	for (int i = 0; i < oct; i++) { s += a * noise(uv * per + float(i) * 0.37, per); n += a; a *= 0.5; per *= 2.0; }
	return s / n;
}
// x: Abstand zum nächsten Punkt, y: Abstand zur Zellgrenze, zw: Zufall der Zelle
vec4 cells(vec2 uv, vec2 per, float jitter) {
	vec2 p = uv * per; vec2 c = floor(p); float a = 9.0, b = 9.0; vec2 id = vec2(0.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
		vec2 g = c + vec2(float(x), float(y)); vec2 r = mod(g, per);
		float d = distance(p, g + 0.5 + (h2(r) - 0.5) * jitter);
		if (d < a) { b = a; a = d; id = h2(r + 17.0); } else if (d < b) b = d;
	}
	return vec4(a, b - a, id);
}
float kante(vec2 f, float w) { vec2 d = min(f, 1.0 - f); return smoothstep(0.0, w, min(d.x, d.y)); }

struct Mat { vec3 ton; float hoch; float rau; };

Mat holz(vec2 uv) {
	float n = floor(uv.x * 4.0); float off = h1(vec2(n, 5.0)); vec2 f = vec2(fract(uv.x * 4.0), fract(uv.y + off));
	float zufall = h1(vec2(n, 9.0));
	vec2 g = uv + vec2(fbm(uv + n * 0.21, vec2(4, 2), 3) * 0.05, 0.0);
	float ast = cells(uv + n * 0.13, vec2(4, 2), 0.7).x;
	float ring = sin((g.x * 26.0 + fbm(uv + n * 0.3, vec2(8, 1), 3) * 5.0 + exp(-ast * 5.0) * 7.0) * 6.2832);
	float faser = fbm(uv + n * 0.17, vec2(90, 5), 3);
	float k = kante(vec2(f.x, 0.5), 0.05) * smoothstep(0.0, 0.006, min(f.y, 1.0 - f.y));
	float t = 0.72 + zufall * 0.16 + ring * 0.055 + (faser - 0.5) * 0.3 - exp(-ast * 9.0) * 0.28;
	Mat m; m.ton = mix(vec3(0.94, 0.95, 1.05), vec3(1.05, 1.0, 0.92), fbm(uv, vec2(3), 3)) * t * mix(0.3, 1.0, k);
	m.hoch = k * 0.75 + ring * 0.035 + faser * 0.16; m.rau = 0.5 + faser * 0.25 + (1.0 - k) * 0.3; return m;
}
Mat fliese(vec2 uv) {
	vec2 p = uv * 4.0; vec2 id = floor(p); vec2 f = fract(p); float k = kante(f, 0.07); float fuge = smoothstep(0.02, 0.05, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	float glasur = fbm(uv, vec2(6), 4); float haar = smoothstep(0.03, 0.0, cells(uv, vec2(14), 0.9).y) * step(0.7, h1(id + 4.0));
	Mat m; m.ton = vec3(0.74 + h1(id) * 0.2 + (glasur - 0.5) * 0.18 - haar * 0.12) * mix(vec3(0.42, 0.4, 0.45), vec3(1.0), fuge);
	m.hoch = k * 0.7 + (glasur - 0.5) * 0.12 + (h1(id + 2.0) - 0.5) * (f.x - 0.5) * 0.12 - haar * 0.02; m.rau = mix(0.95, 0.16 + glasur * 0.18, fuge); return m;
}
Mat zucker(vec2 uv) {
	vec4 a = cells(uv, vec2(56), 1.0); vec4 b = cells(uv + 0.31, vec2(28), 1.0); float w = fbm(uv, vec2(5), 4);
	Mat m; m.ton = vec3(0.8 + a.z * 0.2 + (w - 0.5) * 0.2 - smoothstep(0.12, 0.0, a.y) * 0.14); m.hoch = (1.0 - a.x) * 0.3 + (1.0 - b.x) * 0.25 + w * 0.3; m.rau = 0.35 + a.w * 0.6; return m;
}
Mat keramik(vec2 uv) {
	float w = fbm(uv, vec2(4), 4); vec4 s = cells(uv, vec2(22), 1.0); float punkt = smoothstep(0.16 * s.z, 0.05 * s.z, s.x) * step(0.45, s.w);
	Mat m; m.ton = vec3(0.92 + (w - 0.5) * 0.2) * mix(1.0, 0.5, punkt); m.hoch = 0.5 + (w - 0.5) * 0.12 - punkt * 0.03; m.rau = 0.16 + w * 0.12 + punkt * 0.25; return m;
}
Mat metall(vec2 uv) {
	float b = fbm(uv, vec2(2, 260), 2); float w = fbm(uv, vec2(3), 4); float k = smoothstep(0.012, 0.0, cells(uv * vec2(1.0, 1.0), vec2(3, 5), 1.0).y) * step(0.55, noise(uv * 9.0, vec2(9)));
	Mat m; m.ton = vec3(0.82 + (b - 0.5) * 0.22 + (w - 0.5) * 0.24 + k * 0.12); m.hoch = 0.5 + (b - 0.5) * 0.1 - k * 0.06; m.rau = 0.3 + b * 0.18 + w * 0.2; return m;
}
Mat toast(vec2 uv) {
	float w = fbm(uv, vec2(4), 4); vec4 a = cells(uv + w * 0.02, vec2(16), 1.0); vec4 b = cells(uv, vec2(38), 1.0);
	float loch = smoothstep(0.42 * a.z, 0.1 * a.z, a.x) * 0.7 + smoothstep(0.35 * b.z, 0.08, b.x) * 0.4;
	Mat m; m.ton = mix(vec3(1.08, 0.98, 0.84), vec3(0.72, 0.55, 0.42), smoothstep(0.42, 0.75, w)) * (0.95 - loch * 0.42); m.hoch = 0.8 - loch * 0.55 + w * 0.1; m.rau = 0.88; return m;
}
Mat stein(vec2 uv) {
	vec4 a = cells(uv, vec2(18), 1.0); vec4 b = cells(uv + 0.17, vec2(48), 1.0); float w = fbm(uv, vec2(4), 5);
	float s = smoothstep(0.1, 0.2, a.y) * step(0.35, a.z); float s2 = smoothstep(0.1, 0.25, b.y) * step(0.6, b.z) * (1.0 - s);
	Mat m; m.ton = vec3(0.62 + (w - 0.5) * 0.3) + s * mix(vec3(-0.2, -0.18, -0.1), vec3(0.42, 0.36, 0.34), a.w) + s2 * 0.2 * (b.w - 0.3);
	m.hoch = 0.5 + s * 0.02 + (w - 0.5) * 0.04; m.rau = mix(0.42, 0.18, s) + w * 0.1; return m;
}
Mat papier(vec2 uv) {
	vec2 g = uv * 128.0; float web = sin(g.x * 6.2832) * sin(g.y * 6.2832); float w = fbm(uv, vec2(6), 4); float ab = smoothstep(0.62, 0.72, fbm(uv + 0.4, vec2(7), 5));
	Mat m; m.ton = vec3(0.84 + web * 0.07 + (w - 0.5) * 0.24) + ab * vec3(0.24, 0.2, 0.16); m.hoch = 0.5 + web * 0.1 + w * 0.12 - ab * 0.1; m.rau = 0.85; return m;
}
Mat kaese(vec2 uv) {
	vec4 a = cells(uv, vec2(5), 0.8); vec4 b = cells(uv + 0.4, vec2(13), 1.0); float w = fbm(uv, vec2(4), 4);
	float r = 0.18 + a.z * 0.2; float l = smoothstep(r, r - 0.09, a.x) * step(0.25, a.w); float l2 = smoothstep(0.24, 0.1, b.x) * step(0.72, b.z);
	float loch = max(l, l2 * 0.7);
	Mat m; m.ton = mix(vec3(1.0, 0.98, 0.9), vec3(0.72, 0.5, 0.3), loch) * (0.94 + (w - 0.5) * 0.16); m.hoch = 0.9 - loch * 0.8 + w * 0.06; m.rau = 0.4 + w * 0.15; return m;
}
Mat butter(vec2 uv) {
	float w = fbm(uv + fbm(uv, vec2(3), 3) * 0.2, vec2(2, 7), 4); float r = sin((uv.y * 9.0 + w * 2.2) * 6.2832);
	Mat m; m.ton = vec3(0.92 + r * 0.045 + (w - 0.5) * 0.18); m.hoch = 0.5 + r * 0.13 + w * 0.2; m.rau = 0.28 + w * 0.12; return m;
}
Mat wellen(vec2 uv) {
	float a = fbm(uv + fbm(uv, vec2(4), 3) * 0.13, vec2(5), 4); float c = cells(uv + fbm(uv, vec2(5), 3) * 0.09, vec2(6), 0.9).y;
	Mat m; m.ton = vec3(pow(1.0 - clamp(c, 0.0, 1.0), 9.0)); m.hoch = a; m.rau = 0.1; return m;
}
Mat eis(vec2 uv) {
	vec2 v = uv + (fbm(uv, vec2(6), 4) - 0.5) * 0.12; float r1 = smoothstep(0.045, 0.0, cells(v, vec2(4), 1.0).y); float r2 = smoothstep(0.03, 0.0, cells(v + 0.3, vec2(9), 1.0).y) * 0.6;
	float w = fbm(uv, vec2(5), 5); vec4 b = cells(uv, vec2(30), 1.0); float blase = smoothstep(0.2, 0.08, b.x) * step(0.8, b.z);
	float riss = max(r1, r2 * smoothstep(0.4, 0.6, w));
	Mat m; m.ton = vec3(0.7 + (w - 0.5) * 0.5 + riss * 0.4 + blase * 0.25); m.hoch = 0.6 - riss * 0.3 + (w - 0.5) * 0.1; m.rau = 0.08 + smoothstep(0.45, 0.75, w) * 0.4; return m;
}
Mat glut(vec2 uv) { // Verkohlte Schollen. In den Fugen (geringe Höhe) glimmt es, das Leuchten macht der Shader.
	vec2 v = uv + (fbm(uv, vec2(6), 4) - 0.5) * 0.09; vec4 a = cells(v, vec2(5), 0.95); vec4 b = cells(v + 0.3, vec2(13), 1.0); float w = fbm(uv, vec2(9), 5);
	float r1 = smoothstep(0.13, 0.0, a.y); float r2 = smoothstep(0.1, 0.0, b.y) * smoothstep(0.35, 0.6, fbm(uv + 0.5, vec2(4), 3)) * 0.7; float riss = max(r1, r2);
	float asche = smoothstep(0.58, 0.72, fbm(uv + 0.2, vec2(8), 5));
	Mat m; m.ton = vec3(0.5 + a.z * 0.22 + (w - 0.5) * 0.4 + asche * 0.3) * mix(1.0, 0.35, riss); m.hoch = 0.85 - riss * 0.8 + (w - 0.5) * 0.14; m.rau = 0.7 + w * 0.25; return m;
}
Mat reif(vec2 uv) { // Eisblumen: Federn aus vielen Richtungen, dazwischen klares Eis
	float hell = 0.0; float w = fbm(uv, vec2(5), 5);
	for (int i = 0; i < 3; i++) {
		vec4 z = cells(uv + float(i) * 0.29 + (w - 0.5) * 0.05, vec2(3.0 + float(i) * 2.0), 0.9); float winkel = z.z * 6.2832; vec2 d = vec2(cos(winkel), sin(winkel));
		vec2 k = vec2(floor(d.x * 5.0 + 0.5), floor(d.y * 5.0 + 0.5)); float laengs = dot(uv, k) ; float quer = dot(uv, vec2(-k.y, k.x));
		float stiel = abs(fract(quer * 2.0) - 0.5); float fieder = abs(fract((laengs + stiel * 0.6) * 9.0) - 0.5);
		hell += (smoothstep(0.05, 0.0, stiel) + smoothstep(0.17, 0.04, fieder) * smoothstep(0.5, 0.1, stiel)) * smoothstep(0.0, 0.22, z.y) * (0.7 - 0.18 * float(i));
	}
	hell = clamp(hell * smoothstep(0.32, 0.62, w), 0.0, 1.0);
	Mat m; m.ton = vec3(0.68 + (w - 0.5) * 0.3 + hell * 0.5); m.hoch = 0.45 + hell * 0.4 + (w - 0.5) * 0.12; m.rau = 0.12 + hell * 0.6; return m;
}
Mat kohle(vec2 uv) { // Angekohlte Bretter: Maserung, darüber das rissige Schuppenmuster von verbranntem Holz
	Mat h = holz(uv); float w = fbm(uv + 0.1, vec2(4), 5); float brand = smoothstep(0.42, 0.62, w);
	vec4 z = cells(uv + (fbm(uv, vec2(9), 3) - 0.5) * 0.03, vec2(28, 11), 0.55); float fuge = smoothstep(0.16, 0.02, z.y);
	Mat m; m.ton = mix(h.ton, vec3(0.42 + z.z * 0.14) * mix(1.0, 0.45, fuge) * mix(1.0, h.ton.r, 0.4), brand * 0.85);
	m.hoch = h.hoch - brand * fuge * 0.28; m.rau = mix(h.rau, 0.55 + z.w * 0.3, brand); return m;
}
Mat leinen(vec2 uv) { // Gewebe: Fäden über und unter
	vec2 g = uv * 72.0; vec2 id = floor(g); vec2 f = fract(g) - 0.5; float oben = mod(id.x + id.y, 2.0); float w = fbm(uv, vec2(5), 4);
	float faden = oben > 0.5 ? cos(f.x * 3.1416) * (0.7 + 0.3 * cos(f.y * 3.1416)) : cos(f.y * 3.1416) * (0.7 + 0.3 * cos(f.x * 3.1416)); float dick = h1(vec2(oben > 0.5 ? id.x : id.y, 7.0 + oben));
	Mat m; m.ton = vec3((0.62 + faden * 0.35) * (0.88 + dick * 0.16) + (w - 0.5) * 0.2); m.hoch = faden * 0.8; m.rau = 0.9; return m;
}
Mat fell(vec2 uv) { // Getigertes Fell: feine Haare in Strähnen, darüber dunkle, ausgefranste Streifen. Höhe: Haarlänge
	vec2 v = uv + vec2(0.0, (fbm(uv, vec2(6), 4) - 0.5) * 0.10); float haar = fbm(v + vec2((fbm(uv, vec2(5, 9), 3) - 0.5) * 0.05, 0.0), vec2(110, 9), 3); float straehne = fbm(uv, vec2(26, 5), 3);
	float s = sin((v.y * 4.0 + (haar - 0.5) * 0.16 + (fbm(uv + 0.3, vec2(3), 3) - 0.5) * 0.7) * 6.2832); float streif = smoothstep(0.25, 0.75, s) * smoothstep(0.32, 0.5, fbm(uv + 0.6, vec2(5, 4), 3));
	Mat m; m.ton = mix(vec3(1.0, 0.94, 0.86), vec3(0.34, 0.27, 0.25), streif) * (0.62 + haar * 0.5 + (straehne - 0.5) * 0.35); m.hoch = clamp(haar * 0.75 + straehne * 0.4, 0.0, 1.0); m.rau = 0.88; return m;
}
Mat mat(vec2 uv) {
	switch (art) {
		case 0: return holz(uv); case 1: return fliese(uv); case 2: return zucker(uv); case 3: return keramik(uv); case 4: return metall(uv); case 5: return toast(uv);
		case 6: return stein(uv); case 7: return papier(uv); case 8: return kaese(uv); case 9: return butter(uv); case 10: return wellen(uv);
		case 12: return glut(uv); case 13: return reif(uv); case 14: return kohle(uv); case 15: return leinen(uv); case 16: return fell(uv);
	}
	return eis(uv);
}

float strecke(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
vec4 maske(vec2 uv) {
	vec2 p = uv * 2.0 - 1.0; float r = length(p); float w = atan(p.y, p.x); float n = fbm(uv, vec2(7), 5); float rand_ = smoothstep(1.0, 0.8, max(abs(p.x), abs(p.y)));
	float ring_w = noise(vec2(w * 1.6 + 10.0, 1.0), vec2(99)); float a = 0.0; vec3 c = vec3(1.0);
	if (art == 0) { // Kaffeerand
		float d = r + (n - 0.5) * 0.05; a = smoothstep(0.1, 0.0, abs(d - 0.74)) * (0.35 + 0.65 * ring_w) + smoothstep(0.03, 0.0, abs(d - 0.79)) * 0.6 + smoothstep(0.75, 0.6, d) * 0.12 * n;
		for (int i = 0; i < 5; i++) { vec2 q = h2(vec2(float(i), 3.0)) * 1.6 - 0.8; a = max(a, smoothstep(0.05, 0.03, distance(p, q)) * 0.5); }
	} else if (art == 1) { // Spritzer
		float d = r * (1.0 + 0.5 * (noise(vec2(w * 3.0 + 20.0, 3.0), vec2(99)) - 0.5)) + (n - 0.5) * 0.35; a = smoothstep(0.55, 0.5, d) * (0.65 + 0.35 * smoothstep(0.35, 0.5, d));
		vec4 z = cells(uv, vec2(9), 1.0); a = max(a, smoothstep(0.3 * z.z, 0.22 * z.z, z.x) * step(0.45, z.w) * smoothstep(0.95, 0.6, r) * 0.8);
	} else if (art == 2) { // Krümel
		vec4 z = cells(uv, vec2(14), 1.0); vec4 y = cells(uv + 0.3, vec2(30), 1.0); float dichte = smoothstep(0.95, 0.15, r + (n - 0.5) * 0.7);
		a = max(smoothstep(0.38 * z.z, 0.3 * z.z, z.x + (n - 0.5) * 0.15) * step(1.0 - dichte * 0.7, z.w), smoothstep(0.36 * y.z, 0.26 * y.z, y.x) * step(1.0 - dichte * 0.8, y.w)); c = vec3(0.7 + 0.5 * (z.w - 0.3));
	} else if (art == 3) { // Mehl
		float d = fbm(uv + (fbm(uv, vec2(4), 4) - 0.5) * 0.25, vec2(5), 6); a = smoothstep(0.35, 0.8, d + 0.32 - r * 0.45) * smoothstep(1.0, 0.6, r); a *= 0.6 + 0.4 * noise(uv * 160.0, vec2(160));
	} else if (art == 4) { // Risse
		vec2 v = uv + (fbm(uv, vec2(8), 4) - 0.5) * 0.12; float d = cells(v, vec2(4), 1.0).y; float e = cells(v + 0.2, vec2(9), 1.0).y; a = max(smoothstep(0.045, 0.01, d), smoothstep(0.03, 0.005, e) * smoothstep(0.6, 0.2, r)) * smoothstep(0.95, 0.35, r + (n - 0.5) * 0.6);
	} else if (art == 5) { // Wölkchen
		float d = fbm(uv + 0.2, vec2(4), 6); a = smoothstep(0.95, 0.1, r + (d - 0.5) * 0.9) * smoothstep(1.0, 0.75, r) * (0.55 + d * 0.6); c = vec3(0.75 + d * 0.35);
	} else if (art == 6) { // Glitzerstern
		float s = 0.012 / (abs(p.x) * 1.0 + 0.012) * smoothstep(1.0, 0.0, abs(p.y)) + 0.012 / (abs(p.y) + 0.012) * smoothstep(1.0, 0.0, abs(p.x)); a = clamp(s * 0.8 * smoothstep(1.0, 0.2, r) + exp(-r * 9.0), 0.0, 1.0);
	} else if (art == 7) { a = pow(clamp(1.0 - r, 0.0, 1.0), 2.0); // Weicher Punkt
	} else if (art == 8) { // Basilikumblatt, Stiel unten
		vec2 q = vec2(p.x, (1.0 - uv.y)); float breit = 0.78 * pow(sin(3.1416 * pow(clamp((q.y - 0.08) / 0.92, 0.0, 1.0), 0.75)), 0.8); float zack = 0.025 * sin(q.y * 70.0);
		a = max(smoothstep(0.0, 0.02, breit + zack - abs(q.x)) * step(0.08, q.y), smoothstep(0.035, 0.02, abs(q.x)) * step(q.y, 0.3));
		float ader = smoothstep(0.03, 0.01, abs(q.x)); float neben = smoothstep(0.1, 0.02, abs(fract((q.y - abs(q.x) * 0.45) * 7.0) - 0.5)) * 0.6; c = mix(vec3(0.62, 0.72, 0.55) + n * 0.35, vec3(1.0, 1.0, 0.8), max(ader, neben) * 0.6);
	} else if (art == 9) { // Spitze, kachelt waagerecht, Bogenrand unten
		float bogen = 0.9 + 0.09 * abs(sin(uv.x * 6.2832 * 4.0)); vec2 g = vec2(fract(uv.x * 8.0), fract(uv.y * 8.0)) - 0.5; float gr = length(g); float gw = atan(g.y, g.x);
		float bluete = smoothstep(0.03, 0.0, abs(gr - 0.22 - 0.1 * cos(gw * 6.0)) - 0.025); float netz = smoothstep(0.045, 0.02, min(abs(fract((uv.x + uv.y) * 32.0) - 0.5), abs(fract((uv.x - uv.y) * 32.0) - 0.5)));
		a = max(max(bluete, netz * 0.75), smoothstep(0.03, 0.02, abs(uv.y - bogen + 0.03))); a = max(a, smoothstep(0.02, 0.01, abs(fract(uv.y * 2.0) - 0.5) - 0.02)); a *= step(uv.y, bogen);
	} else if (art == 10) { // Fensterlicht mit Blätterschatten (Lichtmaske, deshalb Schwarz statt Alpha)
		vec2 q = abs(p); float rahmen = smoothstep(0.78, 0.7, max(q.x, q.y)) * smoothstep(0.03, 0.06, min(q.x, q.y)) * smoothstep(0.02, 0.05, abs(q.y - 0.4)); float blatt = 1.0;
		for (int i = 0; i < 16; i++) { vec2 o = h2(vec2(float(i), 8.0)) * vec2(1.1, 0.9) + vec2(-0.95, -0.85); float t = h1(vec2(float(i), 2.0)) * 6.28; vec2 l = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * (p - o); blatt = min(blatt, smoothstep(0.0, 0.07, length(l * vec2(1.0, 2.4)) - 0.2)); }
		a = 1.0; c = vec3(rahmen * (0.25 + 0.75 * blatt));
	} else if (art == 11) { // Spinnennetz in der Ecke oben links
		vec2 q = uv; float rr = length(q); float ww = atan(q.y, q.x) / 1.5708; float faden = smoothstep(0.012 / max(rr, 0.05), 0.0, abs(fract(ww * 6.0 + 0.5) - 0.5) / 6.0 * 1.57 ); float bauch = rr * (1.0 + 0.12 * abs(sin(ww * 6.0 * 3.1416)));
		float kreis = smoothstep(0.05, 0.02, abs(fract(bauch * 9.0) - 0.5)); a = max(faden * step(rr, 0.95), kreis * step(bauch, 0.92) * step(0.08, rr)) * (0.5 + 0.5 * n);
	} else if (art == 12) { // Ring
		a = smoothstep(0.16, 0.0, abs(r - 0.8 + (n - 0.5) * 0.08)) ;
	} else if (art == 13) { // Nasser Tapser
		a = smoothstep(0.75, 0.6, length(p * vec2(1.25, 0.95)) + (n - 0.5) * 0.35);
	} else if (art == 15) { // Schneeflocke
		float t = abs(mod(w + 0.5236, 1.0472) - 0.5236); vec2 q = r * vec2(cos(t), sin(t)); a = smoothstep(0.045, 0.02, q.y) * step(q.x, 0.86);
		for (int i = 0; i < 3; i++) { float s = 0.32 + 0.2 * float(i); vec2 d = q - vec2(s, 0.0); float l = 0.27 - 0.06 * float(i); a = max(a, smoothstep(0.035, 0.012, strecke(d, vec2(0.0), vec2(0.5, 0.866) * l))); }
	} else if (art == 16) { // Flammenkamm, kachelt waagerecht, unten voll
		float x = uv.x * 5.0; float hoehe = 0.0;
		for (int i = -1; i <= 1; i++) { float z = floor(x) + float(i); float zr = h1(vec2(mod(z, 5.0), 4.0)); float d = x - z - 0.5 - (zr - 0.5) * 0.4 - (uv.y - 0.5) * 0.35 * sin(zr * 20.0); hoehe = max(hoehe, (0.5 + zr * 0.45) * pow(max(1.0 - abs(d) * 1.15, 0.0), 0.8)); }
		float d = hoehe - (1.0 - uv.y) + (fbm(uv, vec2(10), 3) - 0.5) * 0.12; return vec4(vec3(clamp(d * 2.2, 0.0, 1.0)), smoothstep(0.0, 0.03, d));
	} else if (art == 17) { // Eiszapfen, kachelt waagerecht, hängen von oben
		float x = uv.x * 8.0; float tief = 0.1;
		for (int i = -1; i <= 1; i++) { float z = floor(x) + float(i); float zr = h1(vec2(mod(z, 8.0), 6.0)); float d = abs(x - z - 0.5 - (zr - 0.5) * 0.3); tief = max(tief, (0.3 + zr * 0.65) * pow(max(1.0 - d * 1.7, 0.0), 0.75)); }
		float d = tief - uv.y; return vec4(vec3(clamp(0.55 + 0.45 * sin(d * 9.0) + n * 0.2, 0.0, 1.0)), smoothstep(0.0, 0.02, d));
	} else { // Rauschen, kachelt: R grob, G fein, B Flecken, A Kratzer
		return vec4(fbm(uv, vec2(4), 5), fbm(uv + 0.3, vec2(24), 4), smoothstep(0.5, 0.68, fbm(uv + (fbm(uv, vec2(5), 3) - 0.5) * 0.2, vec2(5), 5)), smoothstep(0.02, 0.0, cells(uv + (noise(uv * 3.0, vec2(3)) - 0.5) * 0.1, vec2(5, 7), 1.0).y) * smoothstep(0.45, 0.6, fbm(uv + 0.6, vec2(6), 3)));
	}
	return vec4(clamp(c, 0.0, 1.0), clamp(a * (art == 10 || art == 9 || art == 11 ? 1.0 : rand_), 0.0, 1.0));
}

uniform float relief = 1.0;
void fragment() {
	if (ausgabe == 2) { COLOR = maske(UV); }
	else {
		Mat m = mat(UV);
		if (ausgabe == 0) COLOR = vec4(clamp(m.ton * 0.8, 0.0, 1.0), clamp(m.hoch, 0.0, 1.0));
		else {
			float e = 1.0 / 1024.0; float l = mat(UV - vec2(e, 0)).hoch, r = mat(UV + vec2(e, 0)).hoch, o = mat(UV - vec2(0, e)).hoch, u = mat(UV + vec2(0, e)).hoch;
			vec3 n = normalize(vec3((l - r) * relief, (u - o) * relief, 1.0)); // Grün zeigt nach oben im Bild
			float weit = 6.0 * e; float mulde = clamp(1.0 - 2.5 * max((mat(UV + vec2(weit, 0)).hoch + mat(UV - vec2(weit, 0)).hoch + mat(UV + vec2(0, weit)).hoch + mat(UV - vec2(0, weit)).hoch) * 0.25 - m.hoch, 0.0), 0.0, 1.0);
			COLOR = vec4(n.xy * 0.5 + 0.5, clamp(m.rau, 0.0, 1.0), mulde);
		}
	}
}
