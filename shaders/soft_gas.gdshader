shader_type spatial;
// Gas opaco y suave (no brilla): mismo cono que soft_plume pero mezcla normal con transparencia.
// Se aplica a un cono abierto: UV.y = 0 en el extremo lejano, 1 en el origen.
// Bordes suaves por ángulo de visión, se desvanece a lo largo, y vetas de ruido que fluyen.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.6, 0.8, 1.0, 1.0);
uniform vec4 tint_far : source_color = vec4(0.3, 0.5, 1.0, 1.0);
uniform float intensity = 1.0;
uniform float edge_power = 1.6;      // más alto = bordes más suaves
uniform float fade_power = 1.4;      // cómo se apaga hacia el extremo
uniform float streaks = 6.0;         // cantidad de vetas alrededor
uniform float flow = 0.35;           // velocidad del flujo
uniform float noise_amount = 0.6;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void fragment() {
	float along = 1.0 - UV.y;                       // 0 en el origen, 1 al final
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge = pow(facing, edge_power);           // centro denso, bordes que se pierden
	float fade = pow(1.0 - along, fade_power) * smoothstep(0.0, 0.06, along + 0.02);
	vec2 q = vec2(UV.x * streaks, along * 3.0 - TIME * flow);
	float n = fbm(q + vec2(0.0, fbm(q * 0.7 + TIME * 0.05) * 1.5));
	float body = mix(1.0, n * 1.6, noise_amount);
	vec3 col = mix(tint.rgb, tint_far.rgb, along);
	ALBEDO = col;
	ALPHA = clamp(edge * fade * body * intensity, 0.0, 1.0);
}
