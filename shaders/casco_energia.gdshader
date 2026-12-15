shader_type spatial;
// Capa encima del casco (material_overlay), aditiva: nunca borra la textura.
//  · contraluz del color de la raza en el borde (se lee contra el fondo)
//  · destello de daño: pulso breve y tenue, teñido (el tope lo pone el código)
//  · energía que late y recorre el casco en vetas (Titanes, naves mejoradas)
//  · grietas con energía que se abren con el daño (0..1)
//  · barrido: banda de energía que recorre el casco de cola a proa al subir de nivel
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
#include "res://shaders/vfx_comun.gdshaderinc"

uniform vec4 contra : source_color = vec4(1.0, 0.7, 0.2, 1.0);
uniform float contra_k = 0.6;
uniform vec4 destello : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform float flash = 0.0;
uniform float energia = 0.0;
uniform float grietas = 0.0;
uniform float barrido = -1.0;
uniform vec3 centro = vec3(0.0);
uniform float tam = 1.0;
uniform float semilla = 0.0;

varying vec3 lp;

void vertex() {
	lp = ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - centro) / max(tam, 0.001);
}

void fragment() {
	float nv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float borde = pow(1.0 - nv, 3.0);
	vec3 c = contra.rgb * borde * contra_k;
	c += destello.rgb * flash;
	if (energia > 0.0) {
		float v = vfbm(lp.xz * 7.0 + semilla + vec2(0.0, TIME * 0.35));
		float veta = smoothstep(0.035, 0.0, abs(v - 0.5)) ;
		float late = 0.55 + 0.45 * sin(TIME * 3.0 - lp.z * 9.0);
		c += contra.rgb * veta * late * energia * 1.6;
	}
	if (grietas > 0.0) {
		float ce = vceldas(lp.xz * 9.0 + semilla * 3.0);
		float abre = smoothstep(1.0 - grietas, 1.0 - grietas + 0.25, vruido(lp.xz * 3.0 + semilla));
		float g = smoothstep(0.46, 0.62, ce) * abre;
		float hierve = 0.7 + 0.3 * sin(TIME * 7.0 + lp.x * 20.0);
		c += mix(contra.rgb, vec3(1.0, 0.95, 0.85), 0.35) * g * hierve * 1.8;
	}
	if (barrido >= 0.0) {
		float z = mix(0.6, -0.6, barrido);
		float banda = exp(-pow((lp.z - z) * 9.0, 2.0));
		c += mix(contra.rgb, vec3(1.0), 0.3) * banda * 2.0;
	}
	ALBEDO = c;
}
