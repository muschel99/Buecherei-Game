// Kreidekörnung (Werkzeug make_chalk, seit der Design-Runde): Kreidestriche decken nie ganz – feine Lücken und Körner wie
// Kreide auf rauem Stein, die Ränder sind ausgefranst.
shader_type canvas_item;

float chalk_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float chalk_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(chalk_hash(i), chalk_hash(i + vec2(1.0, 0.0)), u.x), mix(chalk_hash(i + vec2(0.0, 1.0)), chalk_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec4 c = COLOR;
	float grain = chalk_noise(FRAGCOORD.xy * 0.3) * 0.55 + chalk_noise(FRAGCOORD.xy * 1.1 + 13.0) * 0.45;
	float speck = step(0.2, chalk_hash(floor(FRAGCOORD.xy / 2.0)));
	c.a *= smoothstep(0.22, 0.62, grain) * mix(0.55, 1.0, speck);
	COLOR = c;
}
