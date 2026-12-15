shader_type spatial;
// Planeta de fondo con dirección de arte: superficie por ruido (roca, ciudad, hielo, lava, oscuro),
// luz propia con terminador suave hacia el sol del nivel, nubes que derivan, atmósfera en el borde
// del lado iluminado y luces de ciudad del lado de noche. Sin luces de la escena: queda más
// oscuro y menos saturado que el primer plano para no competir con las balas.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
#include "res://shaders/vfx_comun.gdshaderinc"

uniform vec3 c_bajo : source_color = vec3(0.3, 0.22, 0.16);
uniform vec3 c_medio : source_color = vec3(0.42, 0.33, 0.24);
uniform vec3 c_alto : source_color = vec3(0.5, 0.44, 0.38);
uniform vec3 c_mar : source_color = vec3(0.04, 0.08, 0.16);
uniform vec3 c_atmos : source_color = vec3(0.4, 0.6, 1.0);
uniform vec3 c_nube : source_color = vec3(0.55, 0.56, 0.6);
uniform float mar = 0.3;
uniform float nubes = 0.5;
uniform float ciudad = 0.0;
uniform float lava = 0.0;
uniform float hielo = 0.0;
uniform float bandas = 0.0;      // gigante gaseoso: franjas por latitud
uniform float semilla = 3.0;
uniform vec3 al_sol = vec3(-0.7, 0.5, -0.5);
uniform float brillo = 0.75;
uniform float satura = 0.75;

varying vec3 op;
varying vec3 wn;

float n3(vec3 p) {
	return vfbm(p.xy * 1.7 + p.z * 1.3 + semilla) * 0.6 + vfbm(p.yz * 2.1 - p.x + semilla * 2.0) * 0.4;
}

void vertex() {
	op = normalize(VERTEX);
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = op;
	float h = n3(p * 2.2);
	if (bandas > 0.5) {
		h = vfbm(vec2(p.y * 9.0 + vfbm(p.xz * 3.0 + semilla) * 1.4, semilla)) ;
	}
	float lat = abs(p.y);
	vec3 suelo = mix(c_bajo, c_medio, smoothstep(0.35, 0.55, h));
	suelo = mix(suelo, c_alto, smoothstep(0.55, 0.75, h));
	float tierra = smoothstep(mar - 0.01, mar + 0.01, h);
	vec3 col = mix(c_mar, suelo, tierra);
	col = mix(col, vec3(0.75, 0.8, 0.88), smoothstep(0.75, 0.82, lat + (h - 0.5) * 0.3) * hielo);
	// nubes que derivan
	float nb = vfbm(vec2(atan(p.x, p.z) * 2.0 + TIME * 0.01, p.y * 3.0) * 2.0 + semilla * 5.0);
	float nube = smoothstep(0.52, 0.72, nb) * nubes;
	col = mix(col, c_nube, nube);
	// luz propia
	float nl = dot(normalize(wn), normalize(al_sol));
	float dia = smoothstep(-0.12, 0.35, nl);
	vec3 c = col * (0.04 + 0.96 * dia);
	// noche: ciudades y lava
	float noche = 1.0 - smoothstep(-0.2, 0.1, nl);
	float luces = smoothstep(0.62, 0.78, vruido(p.xy * 40.0 + p.z * 31.0)) * tierra * ciudad;
	c += vec3(1.0, 0.7, 0.35) * luces * noche * 0.9;
	float vena = smoothstep(0.47, 0.5, h) * smoothstep(0.53, 0.5, h);
	c += vec3(1.0, 0.32, 0.06) * vena * lava * (0.4 + 0.6 * noche) * 1.5;
	// atmósfera: borde del lado iluminado (y un poco por el terminador)
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float borde = pow(1.0 - nv, 2.5);
	c += c_atmos * borde * (0.25 + 0.95 * smoothstep(-0.35, 0.4, nl));
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(vec3(l), c, satura) * brillo;
}
