// Fußmatte vor einer Haustür (Doorsteps, seit der Design-Runde „22 Verbesserungen“): Kokosfasern mit dunklerem Rand und
// einem eingewebten Motiv (motif: 0 Rand, 1 Herz, 2 Streifen, 3 Raute, 4 Sonne). Die Lage auf der Matte (0–1) kommt aus der
// Modell-Lage der Box (x quer, z zum Betrachter vor der Tür; die UVs einer BoxMesh sind ein Atlas und taugen dafür nicht).
// Feine Fasern blenden in der Ferne aus (sonst flimmert es).
shader_type spatial;

uniform vec3 coir : source_color = vec3(0.62, 0.45, 0.27);
uniform vec3 ink : source_color = vec3(0.3, 0.19, 0.12);
uniform int motif = 0;
uniform vec2 size_m = vec2(0.75, 0.45);

varying vec2 mat_uv;

float mat_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float heart(vec2 p) {
	p.y -= 0.25 * sqrt(abs(p.x));
	return length(p) - 0.32;
}

void vertex() {
	mat_uv = VERTEX.xz / size_m + 0.5;
}

void fragment() {
	vec2 uv = clamp(mat_uv, 0.0, 1.0);
	vec2 p = uv * size_m;
	// Fasern: kleine Büschel in Reihen, jedes etwas anders hell
	vec2 tuft = floor(p / 0.008);
	float dist = -VERTEX.z;
	float fine = 1.0 - smoothstep(1.5, 5.0, dist);
	vec3 col = coir * (0.85 + 0.3 * mat_hash(tuft) * fine + 0.06 * sin(p.x * 400.0) * fine);
	// Rand
	vec2 e = min(uv, 1.0 - uv) * size_m;
	float border = 1.0 - smoothstep(0.035, 0.04, min(e.x, e.y));
	float inner = smoothstep(0.055, 0.06, min(e.x, e.y)) * (1.0 - smoothstep(0.065, 0.07, min(e.x, e.y)));
	float m = max(border, inner * 0.8);
	vec2 c = (uv - 0.5) * vec2(size_m.x / size_m.y, 1.0) * 2.0;
	if (motif == 1) {
		m = max(m, 1.0 - smoothstep(-0.02, 0.02, heart(c * vec2(1.0, -1.0) * 1.4)));
	} else if (motif == 2) {
		m = max(m, step(abs(c.y), 0.35) * step(0.5, fract(c.x * 2.5)));
	} else if (motif == 3) {
		m = max(m, 1.0 - smoothstep(0.45, 0.5, abs(c.x) + abs(c.y) * 1.2));
	} else if (motif == 4) {
		float r = length(c);
		float rays = step(0.5, fract(atan(c.y, c.x) / 6.2832 * 12.0)) * step(r, 0.62) * step(0.42, r);
		m = max(m, max(1.0 - smoothstep(0.3, 0.34, r), rays));
	}
	col = mix(col, ink * (0.9 + 0.2 * mat_hash(tuft + 7.0) * fine), m);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
