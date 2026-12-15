shader_type spatial;
// Planeta procedural: océanos, continentes, hielo polar y luces de ciudades en el lado de noche.

uniform vec3 ocean_deep : source_color = vec3(0.01, 0.04, 0.14);
uniform vec3 ocean_shallow : source_color = vec3(0.03, 0.2, 0.38);
uniform vec3 land_low : source_color = vec3(0.13, 0.26, 0.09);
uniform vec3 land_mid : source_color = vec3(0.36, 0.33, 0.18);
uniform vec3 land_high : source_color = vec3(0.42, 0.36, 0.3);
uniform vec3 ice : source_color = vec3(0.72, 0.77, 0.84);      // más apagado: antes se quemaba en blanco con el glow
uniform float sea_level = 0.5;
uniform float ice_latitude = 0.78;
uniform float seed = 3.7;
uniform float noise_scale = 2.0;
uniform float city_amount = 1.0;
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform float lava = 0.0;      // 0 = normal · 1 = planeta volcánico (roca negra y ríos de lava)
uniform float cracks = 0.0;
uniform float dim = 1.0;      // Fighters: el planeta va de fondo, más oscuro que las balas    // grietas rojas que se abren mientras lo atacan

varying vec3 obj_pos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.11, 0.17, 0.13) * seed);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
	               mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
	           mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
	               mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 7; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	obj_pos = normalize(VERTEX);
}

void fragment() {
	vec3 p = obj_pos;
	float warp = fbm(p * noise_scale * 0.8);
	float h = fbm(p * noise_scale + warp * 1.2);
	float lat = abs(p.y);

	vec3 col;
	float rough;
	float land = smoothstep(sea_level - 0.005, sea_level + 0.005, h);
	vec3 water = mix(ocean_deep, ocean_shallow, smoothstep(sea_level - 0.12, sea_level, h));
	float t = smoothstep(sea_level, sea_level + 0.22, h);
	vec3 ground = mix(land_low, land_mid, smoothstep(0.0, 0.5, t));
	ground = mix(ground, land_high, smoothstep(0.5, 1.0, t));
	col = mix(water, ground, land);
	rough = mix(0.22, 0.95, land);

	float polar = smoothstep(ice_latitude, ice_latitude + 0.08, lat + (h - 0.5) * 0.35) * (1.0 - lava);   // el hielo se derrite
	col = mix(col, ice, polar);
	rough = mix(rough, 0.6, polar);

	// Volcánico: basalto negro con ríos de lava que laten
	float ridge = 1.0 - abs(fbm(p * noise_scale * 1.6 + vec3(4.0)) * 2.0 - 1.0);
	float rivers = smoothstep(0.965, 0.995, ridge);      // vetas finas, no toda la superficie
	// gris carbón: la superficie entera queda quemada, sin océanos ni polos
	vec3 basalt = mix(vec3(0.05, 0.05, 0.055), vec3(0.15, 0.145, 0.14), smoothstep(0.3, 0.75, h));
	col = mix(col, basalt, lava);
	rough = mix(rough, 0.92, lava);

	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = mix(mix(0.6, 0.2, land), 0.1, lava);

	// Luces de ciudades: solo en tierra firme y solo de noche
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float night = 1.0 - smoothstep(-0.15, 0.15, dot(wn, normalize(to_sun)));
	float cities = smoothstep(0.62, 0.75, vnoise(p * 60.0)) * smoothstep(0.55, 0.7, fbm(p * 9.0));
	cities *= land * (1.0 - polar) * city_amount * (1.0 - lava);
	EMISSION = vec3(1.0, 0.72, 0.38) * cities * night * 2.5;
	float flick = 0.75 + 0.25 * sin(TIME * 2.3 + h * 40.0);
	float hot = max(rivers * lava + smoothstep(0.9, 0.985, ridge) * lava * 0.18, rivers * cracks);
	EMISSION += vec3(1.0, 0.3, 0.04) * hot * 3.5 * flick;
	ALBEDO *= dim;
	EMISSION *= dim;
}
