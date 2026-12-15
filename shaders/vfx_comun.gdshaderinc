// Ruido común de los efectos estilizados (sin texturas): valor 2D/3D, fbm y voronoi barato.
float vh21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(vh21(i), vh21(i + vec2(1, 0)), f.x), mix(vh21(i + vec2(0, 1)), vh21(i + vec2(1, 1)), f.x), f.y);
}
float vfbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * vruido(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return v;
}
// ruido que se repite en x cada `per` (para mallas cerradas: conos y cilindros, UV.x da la vuelta)
float vruido_per(vec2 p, float per) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float i1 = mod(i.x + 1.0, per);
	float i0 = mod(i.x, per);
	return mix(mix(vh21(vec2(i0, i.y)), vh21(vec2(i1, i.y)), f.x), mix(vh21(vec2(i0, i.y + 1.0)), vh21(vec2(i1, i.y + 1.0)), f.x), f.y);
}
float vfbm_per(vec2 p, float per) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 3; i++) { v += a * vruido_per(p, per); p = p * 2.0 + vec2(0.0, 3.1); per *= 2.0; a *= 0.5; }
	return v;
}
// celdas (voronoi): distancia al punto más cercano, para escamas, grietas y cristales
float vceldas(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float d = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(vh21(i + g), vh21(i + g + 17.3));
		d = min(d, length(g + o - f));
	}
	return d;
}
