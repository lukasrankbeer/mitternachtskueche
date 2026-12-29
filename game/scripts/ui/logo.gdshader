shader_type canvas_item;
// Alles Weiße bekommt einen Verlauf von Mondgelb nach Butter und einen Glanz, der ab und zu darüberläuft.
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	if (min(COLOR.r, min(COLOR.g, COLOR.b)) > 0.995) {
		float row = at.y < 160.0 ? smoothstep(30.0, 125.0, at.y) : smoothstep(180.0, 312.0, at.y);
		vec3 c = mix(vec3(1.0, 0.985, 0.88), vec3(1.0, 0.79, 0.38), row);
		float shine = smoothstep(40.0, 0.0, abs(at.x + at.y * 0.5 - mod(TIME * 420.0, 3200.0)));
		COLOR.rgb = c + shine * 0.35;
	}
}
