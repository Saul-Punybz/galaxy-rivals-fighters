shader_type spatial;
// Proyectiles del jugador (y fichas de puntos): cabeza con cuerpo y núcleo, funda animada y estela
// que fluye, recortada por erosión (bordes definidos, no óvalos borrosos). Aditivos y por debajo
// de las balas enemigas. UV.y = 1 en la cabeza (avance), 0 al final de la estela.
// INSTANCE_CUSTOM = (forma, edad, nivel de ARMA 0..4, semilla).
//   1 grano  · Imperio: rombo facetado dorado y cinta de plasma
//   5 lanza  · Imperio: lanza larga con flujo interior
//   4 globo  · Marchitos: orbe que tiembla con cola que serpentea y gotea
//   3 espina · Brotes: espina afilada con estela que late en pulsos de savia
//   2 rombo  · fichas de puntos
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/vfx_comun.gdshaderinc"

varying vec4 cus;
varying vec4 col;

void vertex() {
	cus = INSTANCE_CUSTOM;
	col = COLOR;
}

void fragment() {
	int f = int(cus.x + 0.5);
	float edad = cus.y;
	float nv = cus.z;
	float sem = cus.w * 17.0;
	vec2 p = UV * 2.0 - 1.0;
	float y = UV.y;                       // 0 cola .. 1 cabeza
	vec3 blanco = vec3(1.0, 0.97, 0.9);
	vec3 c = vec3(0.0);
	if (f == 2 || f == 0) {
		float d = (f == 2) ? abs(p.x) + abs(p.y) : length(p);
		c = col.rgb * exp(-d * d * 3.5) * 0.8 + blanco * exp(-d * d * 18.0) * 0.5;
		c *= smoothstep(1.0, 0.85, d);
		ALBEDO = c * col.a;
	} else if (f == 7) {
		// Marchitos: vértebra de serpiente. Funda de gas violeta con punta adelante, cresta de hueso
		// en el centro y una cola corta de gas. Sin núcleo blanco: en fila forman un cuerpo.
		float hc = 0.6;
		float hl = 0.36;
		float hy = (y - hc) / hl;
		float t = TIME * 8.0 + sem;
		float w = mix(0.75, 0.42, smoothstep(-1.0, 1.0, hy));
		float n = vruido(vec2(p.x * 3.0 + sem, y * 6.0 - t * 0.5));
		float cf = 1.0 - max(abs(p.x) / w, abs(hy)) + (n - 0.5) * 0.35;
		float cuerpo = smoothstep(0.0, 0.14, cf);
		float cresta = smoothstep(0.3, 0.75, cf) * (0.65 + 0.35 * cos(hy * 7.0));
		vec3 hueso = vec3(0.92, 0.86, 0.72);
		vec3 cab = col.rgb * (0.5 + 0.25 * n) * cuerpo + hueso * 0.32 * cresta;
		float ty = clamp((hc - hl * 0.7 - y) / 0.45, 0.0, 1.0);
		float ancho = mix(0.4, 0.75, ty);
		float cinta = (1.0 - abs(p.x) / ancho) + (n - 0.5) * 1.0 - ty * 0.9;
		float est = smoothstep(0.0, 0.2, cinta) * step(y, hc) * (1.0 - ty);
		c = cab + col.rgb * 0.4 * est * (1.0 - cuerpo);
		c *= smoothstep(1.0, 0.9, abs(p.x)) * smoothstep(0.0, 0.05, y) * smoothstep(1.0, 0.985, y);
		ALBEDO = c * col.a * min(1.0, edad * 30.0 + 0.4);
	} else if (f == 6) {
		// Marchitos: misil orgánico de hueso. Cabeza de hueso en anillos (vértebras) con punta roma,
		// respiradero violeta atrás y estela de gas violeta que se abre y se deshilacha.
		float hc = 0.84;
		float hl = 0.15;
		float hy = (y - hc) / hl;
		float w = mix(0.66, 0.2, smoothstep(-1.0, 1.0, hy)) * (0.86 + 0.14 * cos(hy * 9.5));
		float cabeza = 1.0 - max(abs(p.x) / w, abs(hy));
		float cuerpo = smoothstep(0.0, 0.1, cabeza);
		float surco = 0.72 + 0.28 * smoothstep(0.2, 0.9, cos(hy * 9.5));
		vec3 hueso = vec3(0.92, 0.86, 0.72);
		float sombra = 0.55 + 0.45 * smoothstep(-0.6, 0.6, -p.x / max(w, 0.01));   // un lado más oscuro
		vec3 cab = hueso * surco * sombra * 0.62;
		float resp = smoothstep(0.5, 0.0, length(vec2(p.x * 2.4, hy + 0.85))) ;      // respiradero
		cab += col.rgb * resp * 1.2;
		float t = TIME * 9.0 + sem;
		float largo = 0.72;
		float ty = clamp((hc - hl * 0.8 - y) / largo, 0.0, 1.0);
		float ancho = mix(0.3, 0.8, ty);
		float n = vruido(vec2(p.x * 3.0 + sem, y * 7.0 - t * 0.6)) * 0.6 + vruido(vec2(p.x * 6.0, y * 13.0 - t)) * 0.4;
		float cinta = (1.0 - abs(p.x) / ancho) + (n - 0.5) * 1.1 - ty * 0.9;
		float est = smoothstep(0.0, 0.2, cinta) * step(y, hc) * (1.0 - ty);
		vec3 gasc = mix(col.rgb * 0.35, col.rgb * 0.85, smoothstep(0.15, 0.7, cinta) * (1.0 - ty));
		c = cab * cuerpo + gasc * est * (1.0 - cuerpo);
		c *= smoothstep(1.0, 0.9, abs(p.x)) * smoothstep(0.0, 0.05, y) * smoothstep(1.0, 0.985, y);
		ALBEDO = c * col.a * min(1.0, edad * 30.0 + 0.4);
	} else {
		// cabeza: el 35 % delantero · estela: el resto
		float hc = 0.82;                  // centro de la cabeza
		float hl = (f == 5) ? 0.3 : 0.17; // medio largo de la cabeza
		float x = p.x;
		float t = TIME * 14.0 + sem;
		if (f == 4) {
			// Marchitos: la cola serpentea
			x += sin(y * 9.0 - TIME * 10.0 + sem) * 0.2 * (1.0 - y) * (1.0 - y);
		}
		float hy = (y - hc) / hl;          // -1..1 dentro de la cabeza
		float cabeza;
		if (f == 1) {
			cabeza = 1.0 - (abs(x) / 0.62 + abs(hy));            // rombo facetado
		} else if (f == 3) {
			float w = mix(0.75, 0.05, clamp(hy * 0.5 + 0.5, 0.0, 1.0));
			cabeza = 1.0 - max(abs(x) / w, abs(hy));             // espina
		} else if (f == 5) {
			float w = mix(0.7, 0.08, clamp(hy * 0.5 + 0.5, 0.0, 1.0));
			cabeza = 1.0 - max(abs(x) / w, abs(hy));             // lanza
		} else {
			// gota con punta hacia donde va: se lee como un cuerpo con dirección aunque serpentee
			float tiembla = vruido(vec2(atan(x, hy) * 2.0 + TIME * 6.0, sem)) * 0.14;
			float wg = mix(0.8, 0.1, smoothstep(-0.7, 1.0, hy));
			cabeza = 1.0 - length(vec2(x / wg, hy)) - tiembla;
		}
		float cuerpo = smoothstep(0.0, 0.08, cabeza);
		float nucleo = smoothstep(0.35, 0.7, cabeza);
		// funda animada: vetas que corren hacia atrás por la cabeza
		float vetas = 0.75 + 0.25 * sin(hy * 9.0 + t + x * 4.0);
		vec3 cab = mix(col.rgb * 1.1 * vetas, blanco * 1.5, nucleo);
		if (f == 1) {
			// facetas: dos tonos según el lado
			cab *= (x * hy > 0.0) ? 1.0 : 0.78;
		}
		// estela: cinta que se adelgaza; la erosión la deshilacha hacia el final
		float largo = 0.55 + 0.1 * nv;     // más nivel, estela más larga
		float ty = clamp((hc - y) / largo, 0.0, 1.0);    // 0 junto a la cabeza .. 1 final
		float ancho = mix(0.55, 0.06, ty);
		if (f == 3) ancho *= 0.7 + 0.3 * sin(y * 30.0 - TIME * 24.0);   // pulsos de savia
		float n = vruido(vec2(x * 3.0 + sem, y * 8.0 - t * 0.5)) * 0.6 + vruido(vec2(x * 7.0, y * 16.0 - t)) * 0.4;
		float cinta = (1.0 - abs(x) / ancho) + (n - 0.5) * 0.9 - ty * 0.7;
		float est = smoothstep(0.0, 0.1, cinta) * step(y, hc) * (1.0 - ty);
		vec3 cola = mix(col.rgb * 0.5, col.rgb * 1.1, smoothstep(0.1, 0.6, cinta)) + blanco * smoothstep(0.65, 0.95, cinta) * 0.6;
		c = cab * cuerpo + cola * est * (0.75 + 0.1 * nv) * (1.0 - cuerpo);
		// nivel 3+: filamentos a los lados de la estela; nivel 4: chispeo alrededor de la cabeza
		if (nv >= 2.5 && f != 3) {       // las espinas van muchas juntas: sin filamentos, no son una nube
			for (int s = -1; s <= 1; s += 2) {
				float fx = p.x - float(s) * (0.55 + 0.1 * sin(y * 12.0 - TIME * 16.0 + sem));
				float fil = smoothstep(0.12, 0.0, abs(fx)) * smoothstep(0.25, 0.75, y) * step(y, 0.95);
				c += col.rgb * fil * 0.55;
			}
		}
		if (nv >= 3.5 && f != 3) {
			float r = length(vec2(p.x, hy * hl * 2.0));
			float ch = smoothstep(0.62, 0.7, vruido(vec2(atan(p.x, hy) * 3.0, TIME * 8.0 + sem))) * smoothstep(1.0, 0.4, r) * (1.0 - cuerpo);
			c += mix(col.rgb, blanco, 0.5) * ch * 0.9;
		}
		c *= smoothstep(1.0, 0.92, abs(p.x)) * smoothstep(0.0, 0.03, y) * smoothstep(1.0, 0.985, y);
		ALBEDO = c * col.a * min(1.0, edad * 30.0 + 0.4);
	}
}
