shader_type spatial;
// Capa del escudo: una lente lisa que sigue el contorno de la nave (una por carga). Aditiva y
// tenue: el borde (fresnel) dibuja un contorno luminoso suave separado del casco y el centro casi
// no suma, así el casco se ve intacto. Dentro del borde, un material fino según la raza:
//  raza 0 · cristal imperial: facetas triangulares de aristas finas y un destello que las recorre
//  raza 1 · hueso marchito: placas en hileras con juntas violetas
//  raza 2 · savia de los brotes: membrana con nervaduras que fluyen
// capa_k: intensidad · grieta 0..1: se rompe (grietas claras, se apaga) · forma 0..1: se rehace
// por placas · brillo: al ganar la carga.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.78, 0.42, 1.0);
uniform vec4 color2 : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform int raza = 0;
instance uniform float capa_k = 1.0;
instance uniform float grieta = 0.0;
instance uniform float forma = 1.0;
instance uniform float brillo = 0.0;
instance uniform float semilla = 0.0;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

// línea fina con antialias: d = distancia a la línea en unidades de celda
float linea(float d, float w) {
	float f = fwidth(d) * 1.2 + 0.0001;
	return 1.0 - smoothstep(w, w + f, abs(d));
}

void fragment() {
	float nv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float borde = pow(1.0 - nv, 3.0);
	float halo = pow(1.0 - nv, 1.4);
	vec2 uv = UV;
	float u = uv.x;
	float v = uv.y;
	vec2 celda;
	float patron = 0.0;
	if (raza == 0) {
		// facetas: rejilla triangular sobre la lente
		vec2 q = vec2(u * 36.0, v * 10.0);
		float l2 = linea(fract(q.y) - 0.5, 0.03);
		float l3 = linea(fract(q.x + q.y) - 0.5, 0.03);
		patron = max(max(l2, l3), linea(fract(q.x - q.y) - 0.5, 0.03));
		celda = floor(vec2(q.x + q.y, q.y));
		float barre = exp(-pow((fract(TIME * 0.35 + semilla) - u) * 9.0, 2.0));
		patron += barre * 0.6 * patron;
	} else if (raza == 1) {
		// placas en hileras desfasadas, juntas finas
		vec2 q = vec2(u * 26.0, v * 8.0);
		q.x += step(1.0, mod(floor(q.y), 2.0)) * 0.5;
		celda = floor(q);
		vec2 f = fract(q) - 0.5;
		patron = max(linea(f.x, 0.05), linea(f.y, 0.06));
	} else {
		// membrana con nervaduras que fluyen
		vec2 q = vec2(u * 18.0 + sin(v * 9.0 + TIME * 1.3 + semilla * 6.0) * 0.35, v * 6.0 - TIME * 0.2);
		celda = floor(q);
		patron = linea(fract(q.x) - 0.5, 0.04) * (0.6 + 0.4 * sin(v * 20.0 - TIME * 3.0));
	}
	// el patrón solo dentro del borde: el centro de la lente queda casi limpio
	float zona = smoothstep(0.08, 0.55, halo);
	vec3 c = color.rgb * borde * 0.95 + color.rgb * halo * 0.06 + color2.rgb * patron * zona * 0.22;
	c *= capa_k * (1.0 + 1.2 * brillo);
	// se rehace por placas: cada celda aparece cuando le toca; mientras, la lente es más tenue
	if (forma < 0.999) {
		float toca = step(h21(celda + semilla * 7.0), forma);
		c = (color.rgb * borde * 0.35 + color2.rgb * patron * zona * 0.45) * toca * capa_k;
	}
	// se rompe: grietas claras que se abren desde un punto, la lente se apaga y se expande
	if (grieta > 0.0) {
		float a = u * 6.2832;
		float rama = 0.0;
		for (int i = 0; i < 5; i++) {
			float fi = float(i);
			float ang = fi * 1.2566 + semilla * 3.0;
			float d = sin(a - ang + sin(v * 23.0 + fi * 2.0) * 0.1 + step(0.5, fract(v * 5.0 + fi * 0.3)) * 0.06);
			rama = max(rama, linea(d, 0.03));
		}
		float anillos = linea(fract(v * 4.0 + semilla) - 0.5, 0.02) * 0.6;
		float g = max(rama, anillos) * smoothstep(0.25, 0.75, halo);
		// el contorno se parte en trozos claros que se separan y se apagan
		float seg = fract(u * 11.0 + semilla + sin(v * 9.0) * 0.05);
		float trozo = step(abs(seg - 0.5) * 2.0, 1.0 - grieta * 0.7);
		float vive = 1.0 - smoothstep(0.55, 1.0, grieta);
		vec3 claro = mix(color.rgb, vec3(1.0), 0.4);
		c = (color.rgb * borde * 1.5 + claro * borde * 0.9) * trozo * vive * capa_k + claro * g * vive * 1.4;
	}
	ALBEDO = c;
}
