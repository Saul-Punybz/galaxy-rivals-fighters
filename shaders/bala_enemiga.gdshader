shader_type spatial;
// Bala enemiga. Lo peligroso (el cuerpo) es inconfundible: núcleo casi blanco, funda del color de
// la facción y borde oscuro nítido. Alrededor, el adorno propio de cada raza, siempre más tenue
// que el cuerpo, y una estela corta detrás que nunca parece parte de la bala.
// INSTANCE_CUSTOM = (forma, edad, raza, -). Formas: 0 orbe · 1 grano · 2 rombo · 3 espina ·
// 4 globo · 5 lanza. Razas: 0 Imperio (facetas doradas) · 1 Marchitos (estela difusa que
// serpentea) · 2 Brotes (espina con puntas rosas) · 3 Custodios (jade) · 4 Cristal (azul).
// El cuadro es 1.6 veces más largo que la bala: la cabeza ocupa la parte delantera.
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/vfx_comun.gdshaderinc"

varying vec4 cus;
varying vec4 col;

void vertex() {
	cus = INSTANCE_CUSTOM;
	col = COLOR;
}

void fragment() {
	int f = int(cus.x + 0.5);
	int raza = int(cus.z + 0.5);
	float edad = cus.y;
	float hc = 0.6875;
	float hl = 0.3125;
	vec2 q = vec2(UV.x * 2.0 - 1.0, (UV.y - hc) / hl);     // cabeza: -1..1
	float d;
	if (f == 2) {
		d = abs(q.x) + abs(q.y);
	} else if (f == 3 || f == 5) {
		float w = mix(1.0, 0.08, q.y * 0.5 + 0.5);
		d = max(abs(q.x) / max(w, 0.05), abs(q.y));
	} else if (raza == 1) {
		// Marchitos: gota/orbe alargado con la punta hacia donde va (se lee en una imagen fija)
		float wg = mix(1.0, 0.28, smoothstep(-0.2, 1.0, q.y));
		d = length(vec2(q.x / wg, q.y * 0.95));
	} else {
		d = length(q);
	}
	float halo_d = d;
	d = d / 0.7;
	float aa = max(fwidth(d), 0.02);
	float nucleo = 1.0 - smoothstep(0.30, 0.52, d);
	vec3 c = mix(col.rgb * 1.4, vec3(1.6, 1.57, 1.5), nucleo);
	float borde = smoothstep(0.76, 0.8, d);
	c = mix(c, col.rgb * 0.25, borde);
	float a = (1.0 - smoothstep(1.0 - aa * 1.5, 1.0, d)) * step(-1.05, q.y);
	// adorno de la raza (fuera del cuerpo, tenue)
	float orn = 0.0;
	float ang = atan(q.x, q.y);
	if (raza == 0) {
		// facetas: hexágono fino que gira despacio
		float hx = cos(floor((ang + TIME * 0.8) / 1.0472 + 0.5) * 1.0472 - ang - TIME * 0.8) * length(q);
		orn = smoothstep(0.08, 0.0, abs(hx - 0.9)) * 0.55;
	} else if (raza == 2) {
		// puntas de espina rosas alrededor
		orn = pow(max(0.0, cos(ang * 5.0 + TIME * 3.0)), 12.0) * smoothstep(1.0, 0.85, length(q)) * smoothstep(0.7, 0.82, length(q)) * 0.6;
	} else if (raza == 3) {
		float sq = max(abs(q.x), abs(q.y));
		orn = smoothstep(0.07, 0.0, abs(sq - 0.88)) * 0.45;
	} else if (raza == 4) {
		float cr = abs(q.x) * 0.6 + abs(q.y) * 0.9;
		orn = smoothstep(0.08, 0.0, abs(cr - 0.8)) * 0.5;
	} else {
		orn = exp(-pow(length(q) - 1.0, 2.0) * 18.0) * 0.25;
	}
	// estela detrás de la cabeza (UV.y < hc - hl): tenue y deshilachada
	float ty = clamp(((hc - hl) - UV.y) / (hc - hl), 0.0, 1.0);
	float x = UV.x * 2.0 - 1.0;
	if (raza == 1) x += sin(UV.y * 14.0 - TIME * 9.0) * 0.06 * ty;     // estela casi recta
	float n = vruido(vec2(x * 3.0, UV.y * 9.0 - TIME * 6.0));
	float cinta = (1.0 - abs(x) / mix(0.5, 0.08, ty)) + (n - 0.5) * 0.8 - ty * 0.6;
	float est = smoothstep(0.0, 0.15, cinta) * step(UV.y, hc - hl) * (raza == 1 ? 0.42 : 0.26);
	float h = (1.0 - smoothstep(0.7, 1.0, halo_d)) * 0.5 * (1.0 - a);
	float extra = max(max(h, orn), est) * (1.0 - a);
	vec3 adorno = col.rgb * 1.2;
	ALBEDO = mix(adorno, c, a);
	ALPHA = max(a, extra) * col.a;
}
