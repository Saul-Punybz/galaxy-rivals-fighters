shader_type spatial;
// Fondo pintado (arte/fondos/cielo_N.jpg) en un cuadro grande bajo el campo: se desplaza hacia
// abajo, se oscurece y se desatura para que las balas se lean siempre por encima. Más una capa de
// gas propio (ruido) teñido por nivel.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D cielo : source_color, filter_linear_mipmap, repeat_enable;
uniform float desp = 0.0;            // desplazamiento acumulado (0..)
uniform float brillo = 0.38;
uniform float satura = 0.55;
uniform vec3 tinte : source_color = vec3(1.0);
uniform vec3 gas_a : source_color = vec3(0.10, 0.05, 0.22);
uniform vec3 gas_b : source_color = vec3(0.03, 0.12, 0.22);
uniform float gas = 0.5;
uniform float semilla = 0.0;
uniform float escala_u = 1.0;
uniform vec3 neb_a : source_color = vec3(0.2, 0.05, 0.3);
uniform vec3 neb_b : source_color = vec3(0.05, 0.15, 0.35);
uniform vec3 neb_c : source_color = vec3(0.4, 0.15, 0.1);
uniform float neb = 0.6;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { v += a * ruido(p); p = p * 2.03 + 1.7; a *= 0.5; } return v; }

void fragment() {
	vec2 uv = vec2(UV.x * escala_u, UV.y - desp);
	// espejo vertical para que no se note la costura
	vec2 m = vec2(uv.x, abs(fract(uv.y * 0.5) * 2.0 - 1.0));
	vec3 c = texture(cielo, m).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, satura) * tinte * brillo;
	vec2 q = vec2(UV.x * 3.0, (UV.y - desp * 1.6) * 4.0) + semilla;
	float n = fbm(q + fbm(q * 0.6) * 1.4);
	c += mix(gas_a, gas_b, smoothstep(0.35, 0.8, n)) * smoothstep(0.35, 0.85, n) * gas;
	// nebulosa en tres colores del nivel (dominio torcido, bordes con forma)
	vec2 r = vec2(UV.x * 2.2, (UV.y - desp * 1.2) * 2.6) + semilla * 1.3;
	float w = fbm(r * 0.8);
	float mm = fbm(r + w * 2.0);
	float k = fbm(r * 1.9 - w);
	vec3 nc = mix(neb_a, neb_b, smoothstep(0.35, 0.65, w));
	nc = mix(nc, neb_c, smoothstep(0.5, 0.75, k));
	c += nc * smoothstep(0.38, 0.7, mm) * neb;
	ALBEDO = c;
}
