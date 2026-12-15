shader_type spatial;
render_mode cull_disabled;
// Disolución con borde encendido (propio; técnica de "dissolve con borde brillante"): un ruido 3D
// en espacio del objeto decide qué trozos desaparecen primero; justo antes de irse, el borde arde
// con el color pedido. corte 0 = entero, 1 = desaparecido. Lo maneja scripts/disolver.gd.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform bool usa_tex = false;
uniform vec4 albedo : source_color = vec4(1.0);
uniform float metal = 0.0;
uniform float rugoso = 0.7;
uniform vec3 borde_color : source_color = vec3(0.4, 0.8, 1.0);
uniform float borde_ancho = 0.08;
uniform float corte = 0.0;
uniform float escala = 3.0;         // tamaño del grano (en unidades del objeto)

varying vec3 pos_obj;

float h3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float ruido3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

void vertex() {
	pos_obj = VERTEX;
}

void fragment() {
	float n = ruido3(pos_obj * escala) * 0.65 + ruido3(pos_obj * escala * 2.7) * 0.35;
	float lim = corte * (1.0 + borde_ancho) - borde_ancho;      // así corte=0 no enciende nada
	if (n < lim) {
		discard;
	}
	vec4 base = albedo;
	if (usa_tex) {
		base *= texture(albedo_tex, UV);
	}
	ALBEDO = base.rgb;
	METALLIC = metal;
	ROUGHNESS = rugoso;
	float borde = 1.0 - smoothstep(0.0, borde_ancho, n - lim);
	borde *= step(0.001, corte);
	EMISSION = borde_color * borde * 6.0;
}
