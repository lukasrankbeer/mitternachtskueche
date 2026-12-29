shader_type spatial;
render_mode unshaded, shadows_disabled;
// Birnchen der Lichterkette, jedes glimmt in seinem eigenen Takt.
varying float own;

void vertex() {
	own = float(INSTANCE_ID);
}

void fragment() {
	float beat = 0.86 + 0.14 * sin(TIME * (0.7 + fract(own * 0.37)) + own * 2.4);
	float core = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	ALBEDO = COLOR.rgb * mix(0.8, 1.7, core) * beat;
}
