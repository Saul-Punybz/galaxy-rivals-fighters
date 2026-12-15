shader_type spatial;
// Capa de estrellas (MultiMesh de cuadros planos): baja con el desplazamiento y se repite en
// vertical. COLOR = tinte · INSTANCE_CUSTOM.x = fase de titileo.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float desp = 0.0;          // unidades del mundo recorridas
uniform float alto = 50.0;         // alto de la franja que se repite
uniform float brillo = 1.0;
uniform float centro_z = 0.0;     // centro de la franja (cubre el encuadre de la cámara)
varying vec4 cus;

void vertex() {
	cus = INSTANCE_CUSTOM;
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float z = mod(o.z - centro_z + desp + alto * 0.5, alto) - alto * 0.5 + centro_z;
	VERTEX = VERTEX * length(MODEL_MATRIX[0].xyz);
	VERTEX += vec3(o.x, o.y, z);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = exp(-dot(p, p) * 5.0);
	float tw = 0.75 + 0.25 * sin(TIME * (1.0 + fract(cus.x * 0.37) * 2.0) + cus.x * 6.0);
	ALBEDO = COLOR.rgb * a * tw * brillo;
}
