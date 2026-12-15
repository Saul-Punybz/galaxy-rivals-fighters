shader_type spatial;
// Cáscara del escudo: la misma nave inflada un poco a lo largo de sus normales, aditiva y tenue.
// El borde (fresnel) dibuja la silueta; el centro casi no suma, así no tapa la nave ni las balas.
//  raza 0 · cristal imperial: facetas con aristas doradas y un brillo que las recorre
//  raza 1 · hueso marchito: placas con nervaduras y violeta en las juntas
//  raza 2 · savia de los brotes: líquido rojo que fluye por la cáscara
// fuerza: más marcada con más cargas · grieta: se resquebraja al perder una · forma: se rehace
// (0 = nada, 1 = entera) · brillo: al ganar una carga.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled, world_vertex_coords;
// cada píxel se pinta una sola vez (las capas internas del modelo no se suman)
stencil_mode read, write, compare_not_equal, 7;
#include "res://shaders/vfx_comun.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0, 0.78, 0.42, 1.0);
uniform vec4 color2 : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform int raza = 0;
uniform float fuerza = 0.6;
uniform float grosor = 0.35;
uniform float grieta = 0.0;
uniform float forma = 1.0;
uniform float brillo = 0.0;
uniform vec3 centro = vec3(0.0);
uniform float tam = 7.0;

varying vec3 lp;

void vertex() {
	VERTEX += normalize(NORMAL) * grosor;
	lp = (VERTEX - centro) / max(tam, 0.001);
}

void fragment() {
	float nv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float borde = pow(1.0 - nv, 3.6);
	vec2 q = lp.xz;
	vec3 c = vec3(0.0);
	if (raza == 0) {
		// cristal: facetas (voronoi) con aristas finas, y un destello que barre de cola a proa
		float ce = vceldas(q * 7.0);
		float arista = smoothstep(0.52, 0.66, ce);
		float barre = exp(-pow((q.y + 0.9 - mod(TIME * 0.45, 1.8)) * 6.0, 2.0));
		c = color.rgb * (borde * 0.8 + arista * 0.035 + barre * 0.05 * arista);
		c += color2.rgb * borde * arista * 0.25;
	} else if (raza == 1) {
		// hueso: placas con nervaduras, junturas violetas que laten
		float v = vfbm(q * 5.0 + 3.1);
		float nervio = smoothstep(0.06, 0.0, abs(v - 0.5));
		float junta = smoothstep(0.55, 0.7, vceldas(q * 5.0 + 7.0));
		float late = 0.6 + 0.4 * sin(TIME * 2.2 + v * 9.0);
		c = color.rgb * (borde * 0.75 + nervio * 0.04);
		c += color2.rgb * junta * late * 0.05;
	} else {
		// savia: líquido que corre de proa a cola, más espeso en los bordes
		float f = vfbm(q * 4.0 + vec2(0.0, TIME * 0.7));
		float vena = smoothstep(0.08, 0.0, abs(f - 0.52));
		float gota = smoothstep(0.62, 0.8, vfbm(q * 7.0 - vec2(0.0, TIME * 1.1)));
		c = color.rgb * (borde * 0.8 + vena * 0.045);
		c += color2.rgb * gota * 0.04;
	}
	c *= fuerza * (1.0 + brillo * 1.4);
	// grietas al perder una carga: líneas claras que se abren y se apagan
	if (grieta > 0.0) {
		float g = smoothstep(0.5, 0.6, vceldas(q * 11.0 + 2.0)) * step(vruido(q * 4.0) , grieta + 0.1);
		c += mix(color.rgb, color2.rgb, 0.5) * g * grieta * 0.6;
		c *= 1.0 - grieta * 0.3 * (1.0 - g);
	}
	// se rehace: aparece por manchas, con un filo más claro en el frente que avanza
	if (forma < 0.999) {
		float n = vruido(q * 5.0) * 0.75 + 0.25 * clamp(0.5 - q.y, 0.0, 1.0);
		float dentro = smoothstep(forma, forma - 0.06, n);
		float filo = smoothstep(forma - 0.1, forma, n) * step(n, forma + 0.02);
		c = c * dentro + color.rgb * filo * 0.35 * fuerza;
		c *= step(0.001, forma);
	}
	ALBEDO = c;
}
