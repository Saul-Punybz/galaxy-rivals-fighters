shader_type spatial;
// Partículas estilizadas en MultiMesh (un solo dibujo para cientos). COLOR = tono de la raza o
// del arma. INSTANCE_CUSTOM = (tipo, edad 0..1, semilla, intensidad).
//   0 gas: bocanada con borde definido por erosión que se come la forma al envejecer
//   1 chispa: trazo alargado en su dirección (la matriz ya lo estira), núcleo blanco
//   2 carga: luz que converge en la boca de un arma (anticipación), late y se cierra
//   3 ascua: quemadura con celdas encendidas (punto de contacto de un rayo)
//   4 savia/espora: gota con borde nítido y centro hueco que late
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/vfx_comun.gdshaderinc"

varying vec4 cus;
varying vec4 col;

void vertex() {
	cus = INSTANCE_CUSTOM;
	col = COLOR;
	if (int(cus.x + 0.5) != 1) {
		// de frente a la cámara, con la escala de la instancia
		float s = length(MODEL_MATRIX[0].xyz);
		mat4 mv = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		mv = mv * mat4(vec4(s, 0, 0, 0), vec4(0, s, 0, 0), vec4(0, 0, s, 0), vec4(0, 0, 0, 1));
		MODELVIEW_MATRIX = mv;
		// los cuadros FACE_Y se ponen de frente: girar el plano XZ a XY
		VERTEX = vec3(VERTEX.x, -VERTEX.z, 0.0);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	int tipo = int(cus.x + 0.5);
	float edad = cus.y;
	float sem = cus.z * 37.0;
	float k = cus.w;
	vec3 c = vec3(0.0);
	if (tipo == 0) {
		float n = vfbm(p * 1.8 + sem + vec2(0.0, -edad * 1.2)) * 0.7 + vruido(p * 5.0 - sem) * 0.3;
		float r = length(p);
		float forma = (1.0 - r) + (n - 0.5) * 0.8 - edad * 0.85;
		float m = smoothstep(0.0, 0.07, forma);
		float calor = smoothstep(0.1, 0.6, forma) * (1.0 - edad);
		c = mix(col.rgb * 0.55, col.rgb, smoothstep(0.0, 0.25, forma));
		c = mix(c, mix(col.rgb, vec3(1.0, 0.97, 0.9), 0.6) * 1.5, calor);
		c *= m;
	} else if (tipo == 1) {
		float x = abs(p.x);
		float cola = UV.y;                              // 1 = cabeza
		float w = mix(0.15, 1.0, cola);
		float m = smoothstep(1.0, 0.6, x / w) * smoothstep(0.0, 0.5, cola) * smoothstep(1.0, 0.9, cola);
		c = mix(col.rgb, vec3(1.0, 0.98, 0.92), smoothstep(0.4, 1.0, cola) * (1.0 - x)) * m * 1.6 * (1.0 - edad * edad);
	} else if (tipo == 2) {
		float r = length(p);
		float a = atan(p.y, p.x);
		float rayos = pow(max(0.0, sin(a * 6.0 + sem + TIME * 3.0)), 8.0);
		float viaje = fract(r * 2.0 + TIME * 3.0);
		float conv = rayos * smoothstep(0.0, 0.3, viaje) * smoothstep(1.0, 0.6, viaje) * smoothstep(1.0, 0.25, r) * k;
		float nucleo = smoothstep(0.35 * k + 0.05, 0.0, r);
		c = col.rgb * conv * 1.2 + mix(col.rgb, vec3(1.0, 0.97, 0.92), 0.6) * nucleo * (0.6 + 0.4 * sin(TIME * 30.0 + sem)) * 1.4;
		c *= smoothstep(1.0, 0.8, r);
	} else if (tipo == 3) {
		float r = length(p);
		float ce = vceldas(p * 3.0 + sem + TIME * 0.6);
		float brasa = smoothstep(0.35, 0.0, ce) * smoothstep(1.0, 0.2, r);
		float centro = smoothstep(0.55, 0.0, r);
		c = (col.rgb * brasa * 1.2 + mix(col.rgb, vec3(1.0), 0.5) * centro * 1.3) * (1.0 - edad);
	} else {
		float r = length(p);
		float late = 0.7 + 0.3 * sin(TIME * 12.0 + sem);
		float aro = smoothstep(0.6, 0.85, r) * smoothstep(1.0, 0.88, r);
		float centro = smoothstep(0.5, 0.0, r) * 0.5;
		c = col.rgb * (aro * 1.3 + centro) * late * (1.0 - edad);
	}
	ALBEDO = c * col.a;
}
