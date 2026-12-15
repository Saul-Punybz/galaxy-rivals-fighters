shader_type spatial;
// Nebulosa: nube de gas en capas horizontales que se arremolina. Aditiva, sin luz.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 color_a : source_color = vec3(0.8, 0.2, 0.1);
uniform vec3 color_b : source_color = vec3(1.0, 0.6, 0.2);
uniform float seed = 0.0;
uniform float strength = 0.6;
uniform float flashes = 0.0;        // 1 = destellos eléctricos (iónica)
uniform float spin = 0.03;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.07 + vec2(1.7, 9.2); a *= 0.5; }
	return v;
}

void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0;
	float ang = TIME * spin;
	mat2 rot = mat2(vec2(cos(ang), -sin(ang)), vec2(sin(ang), cos(ang)));
	vec2 q = rot * c * 4.0 + seed;
	float warp = fbm(q * 0.8 + TIME * 0.02);
	float n = fbm(q + warp * 1.6);
	float edge = smoothstep(1.0, 0.45, r + (n - 0.5) * 0.5);
	float body = smoothstep(0.3, 0.8, n) * edge;
	vec3 col = mix(color_a, color_b, smoothstep(0.4, 0.9, n));
	// destellos: una zona de la nube se ilumina de golpe y se apaga
	float fl = 0.0;
	if (flashes > 0.5) {
		float slot = floor(TIME * 1.7 + seed);
		vec2 spot = vec2(hash(vec2(slot, seed)), hash(vec2(seed, slot))) - 0.5;
		float k = 1.0 - fract(TIME * 1.7 + seed);
		fl = smoothstep(0.25, 0.0, length(c - spot * 0.7)) * k * k * step(0.45, hash(vec2(slot, 3.1)));
	}
	ALBEDO = col * body * strength + vec3(0.9, 0.85, 1.0) * fl * 1.6 * edge;
}
