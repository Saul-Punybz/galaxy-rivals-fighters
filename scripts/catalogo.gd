class_name Catalogo
extends RefCounted
## Datos de enemigos, edificios y jefes. Todo el balance de los rivales vive aquí.
## Ninguna de las seis naves jugables (Heraldo, Catedral, Carroñero, Osario, Semilla, Gran Tronco)
## aparece como enemigo.
##
## Enemigo: fac · modelo · tam (largo en unidades del mundo) · hp · r (radio de choque, px) ·
## pts · armas · clase ("nave" se mueve según el evento; "fijo" baja con el fondo) · extras.
## Armas: ver Patrones. "invocar" y "reanimar" los resuelve Enemigo.

const ENEMIGOS := {
	# ---------------------------------------------------------- Imperio Solar (marfil y oro)
	"imperio_dron": {"fac": "imperio", "modelo": "imperio_dron", "tam": 1.7, "hp": 8, "r": 14, "pts": 100,
		"armas": [{"p": "apuntado", "cd": 2.4, "n": 1, "v": 150, "f": 1, "r": 6}]},
	"imperio_satelite": {"fac": "imperio", "modelo": "imperio_satelite", "tam": 2.2, "hp": 26, "r": 18, "pts": 300,
		"armas": [{"p": "anillo", "cd": 2.8, "n": 10, "v": 105, "f": 0, "r": 6}]},
	"imperio_torreta": {"fac": "imperio", "modelo": "imperio_torreta", "tam": 2.5, "hp": 36, "r": 20, "pts": 400, "clase": "fijo",
		"armas": [{"p": "apuntado", "cd": 1.7, "n": 3, "ab": 22, "v": 165, "f": 1, "c": 1, "r": 6}]},
	"imperio_bateria": {"fac": "imperio", "modelo": "imperio_bateria", "tam": 3.2, "hp": 80, "r": 26, "pts": 800, "clase": "fijo",
		"armas": [{"p": "apuntado", "cd": 2.3, "n": 5, "ab": 50, "v": 120, "f": 0, "r": 9}]},
	"imperio_constructora": {"fac": "imperio", "modelo": "imperio_constructora", "tam": 2.4, "hp": 26, "r": 18, "pts": 300,
		"armas": [{"p": "apuntado", "cd": 1.9, "n": 2, "ab": 10, "v": 200, "f": 1, "r": 6}]},
	"imperio_sembradora": {"unico": true, "fac": "imperio", "modelo": "imperio_sembradora", "tam": 2.6, "hp": 32, "r": 20, "pts": 350,
		"armas": [{"p": "racimo", "cd": 2.8, "v": 130, "hijas": 10, "f": 2, "t": 1.0}]},
	"imperio_apresadora": {"fac": "imperio", "modelo": "imperio_apresadora", "tam": 2.6, "hp": 48, "r": 22, "pts": 500,
		"armas": [{"p": "amarre", "cd": 4.5, "dur": 2.0, "ancho": 16, "largo": 700}]},
	"imperio_remolcador": {"fac": "imperio", "modelo": "imperio_remolcador", "tam": 4.6, "hp": 150, "r": 40, "pts": 1500,
		"armas": [{"p": "muro", "cd": 3.2, "n": 14, "v": 115, "f": 0, "r": 8, "hueco": 120},
			{"p": "apuntado", "cd": 1.3, "n": 5, "ab": 50, "v": 160, "f": 1}]},
	"imperio_vagon": {"fac": "imperio", "modelo": "imperio_vagon", "tam": 2.4, "hp": 40, "r": 20, "pts": 300,
		"armas": [{"p": "apuntado", "cd": 2.6, "n": 1, "v": 140, "f": 0, "r": 8}]},
	# ---------------------------------------------------------- peligro de escenario
	"asteroide": {"fac": "roca", "modelo": "asteroide", "tam": 2.8, "hp": 34, "r": 22, "pts": 120, "clase": "roca", "armas": []},
	# ---------------------------------------------------------- Marchitos (solo violetas)
	"marchitos_dron": {"fac": "marchitos", "modelo": "marchitos_dron", "tam": 1.7, "hp": 8, "r": 14, "pts": 100,
		"armas": [{"p": "seno", "cd": 2.2, "n": 1, "v": 140, "amp": 18, "f": 4}]},
	"despojo": {"fac": "marchitos", "modelo": "despojo", "tam": 2.2, "hp": 14, "r": 16, "pts": 150,
		"armas": [{"p": "seno", "cd": 1.9, "n": 2, "ab": 22, "v": 130, "amp": 16, "f": 4}]},
	"marchitos_satelite": {"fac": "marchitos", "modelo": "marchitos_satelite", "tam": 2.2, "hp": 26, "r": 18, "pts": 300,
		"armas": [{"p": "anillo", "cd": 2.5, "n": 12, "v": 100, "giro": 28, "f": 4}]},
	"marchitos_torreta": {"fac": "marchitos", "modelo": "marchitos_torreta", "tam": 2.5, "hp": 36, "r": 20, "pts": 400, "clase": "fijo",
		"armas": [{"p": "seno", "cd": 1.9, "n": 3, "ab": 40, "v": 145, "amp": 22, "f": 4}]},
	"marchitos_bateria": {"fac": "marchitos", "modelo": "marchitos_bateria", "tam": 3.2, "hp": 80, "r": 26, "pts": 800, "clase": "fijo",
		"armas": [{"p": "espiral", "cd": 0.16, "brazos": 2, "paso": 19, "v": 115, "f": 1, "c": 1}]},
	"marchitos_constructora": {"unico": true, "fac": "marchitos", "modelo": "marchitos_constructora", "tam": 2.4, "hp": 26, "r": 18, "pts": 300,
		"armas": [{"p": "seno", "cd": 1.6, "n": 2, "ab": 16, "v": 170, "amp": 14, "f": 4}]},
	"marchitos_sembradora": {"unico": true, "fac": "marchitos", "modelo": "marchitos_sembradora", "tam": 2.6, "hp": 32, "r": 20, "pts": 350,
		"armas": [{"p": "racimo", "cd": 2.8, "v": 120, "hijas": 12, "f": 4, "t": 1.1}]},
	"marchitos_apresadora": {"fac": "marchitos", "modelo": "marchitos_apresadora", "tam": 2.6, "hp": 48, "r": 22, "pts": 500,
		"armas": [{"p": "amarre", "cd": 4.5, "dur": 2.0, "ancho": 16, "largo": 700}]},
	"marchitos_remolcador": {"fac": "marchitos", "modelo": "marchitos_remolcador", "tam": 4.0, "hp": 150, "r": 38, "pts": 1500,
		"armas": [{"p": "seno", "cd": 1.0, "n": 5, "ab": 70, "v": 125, "amp": 30, "f": 4}, {"p": "anillo", "cd": 3.0, "n": 16, "v": 90, "f": 1}]},
	"sepulturero": {"fac": "marchitos", "modelo": "sepulturero", "tam": 6.0, "hp": 340, "r": 54, "pts": 3000,
		"armas": [{"p": "laser", "cd": 4.6, "ancho": 14, "dur": 1.2, "aviso": 1.0}, {"p": "seno", "cd": 1.1, "n": 6, "ab": 100, "v": 120, "amp": 26, "f": 4},
			{"p": "reanimar", "cd": 6.0, "n": 2}]},
	# ---------------------------------------------------------- Brotes (rojo y rosa, ráfagas)
	"brotes_dron": {"fac": "brotes", "modelo": "brotes_dron", "tam": 1.6, "hp": 6, "r": 12, "pts": 100,
		"armas": [{"p": "rafaga", "cd": 2.2, "n": 3, "v": 220, "f": 3, "r": 4}]},
	"brotes_satelite": {"fac": "brotes", "modelo": "brotes_satelite", "tam": 2.2, "hp": 24, "r": 18, "pts": 300,
		"armas": [{"p": "flor", "cd": 2.0, "petalos": 5, "por": 3, "v": 120, "f": 3, "r": 4}]},
	"brotes_torreta": {"fac": "brotes", "modelo": "brotes_torreta", "tam": 2.5, "hp": 34, "r": 20, "pts": 400, "clase": "fijo",
		"armas": [{"p": "rafaga", "cd": 1.5, "n": 5, "v": 220, "f": 3, "r": 4, "con_laser": true}]},
	"brotes_bateria": {"fac": "brotes", "modelo": "brotes_bateria", "tam": 3.2, "hp": 76, "r": 26, "pts": 800, "clase": "fijo",
		"armas": [{"p": "rafaga", "cd": 2.1, "n": 4, "lineas": 5, "ab": 64, "v": 190, "f": 3, "r": 4}]},
	"brotes_constructora": {"unico": true, "fac": "brotes", "modelo": "brotes_constructora", "tam": 2.4, "hp": 24, "r": 18, "pts": 300,
		"armas": [{"p": "rafaga", "cd": 1.7, "n": 4, "lineas": 2, "ab": 14, "v": 230, "f": 3, "r": 4}]},
	"brotes_sembradora": {"unico": true, "fac": "brotes", "modelo": "brotes_sembradora", "tam": 2.6, "hp": 30, "r": 20, "pts": 350,
		"armas": [{"p": "racimo", "cd": 2.6, "v": 130, "hijas": 12, "f": 3, "r_madre": 10, "t": 0.9}]},
	"brotes_apresadora": {"fac": "brotes", "modelo": "brotes_apresadora", "tam": 2.6, "hp": 46, "r": 22, "pts": 500,
		"armas": [{"p": "amarre", "cd": 4.5, "dur": 2.0, "ancho": 16, "largo": 700}]},
	"enredadera": {"fac": "brotes", "modelo": "enredadera", "tam": 4.2, "hp": 120, "r": 34, "pts": 1500,
		"armas": [{"p": "racimo", "cd": 2.3, "n": 2, "ab": 44, "v": 140, "hijas": 10, "f": 3, "r_madre": 12, "t": 1.0},
			{"p": "invocar", "cd": 4.0, "tipo": "enredadera_semilla", "n": 2}]},
	"enredadera_semilla": {"fac": "brotes", "modelo": "enredadera_semilla_mini", "tam": 1.3, "hp": 4, "r": 11, "pts": 50,
		"armas": [{"p": "rafaga", "cd": 1.6, "n": 2, "v": 240, "f": 3, "r": 4}], "persigue": true},
	# ---------------------------------------------------------- Neutrales
	"custodios_piramide": {"fac": "custodios", "modelo": "custodios_piramide_invertida", "tam": 4.6, "hp": 170, "r": 40, "pts": 2000,
		"armas": [{"p": "laser", "cd": 3.6, "ancho": 10, "aviso": 1.0, "dur": 0.8}, {"p": "rejilla", "cd": 2.6, "v": 85, "f": 2, "sep": 54, "n": 4}]},
	"cristal_prisma": {"fac": "cristal", "modelo": "cristal_torre_prisma", "tam": 3.6, "hp": 120, "r": 30, "pts": 1500,
		"armas": [{"p": "barrido", "cd": 4.2, "ancho": 8, "giro": 34, "dur": 1.4, "aviso": 0.8}, {"p": "apuntado", "cd": 1.5, "n": 5, "ab": 60, "v": 165, "f": 1}]},
	"custodios_esquirla": {"fac": "custodios", "modelo": "custodios_esquirla", "tam": 1.8, "hp": 12, "r": 14, "pts": 150,
		"armas": [{"p": "apuntado", "cd": 2.0, "n": 3, "ab": 16, "v": 160, "f": 2}]},
	"cristal_esquirla": {"fac": "cristal", "modelo": "cristal_esquirla", "tam": 1.8, "hp": 12, "r": 14, "pts": 150,
		"armas": [{"p": "apuntado", "cd": 1.8, "n": 2, "ab": 8, "v": 220, "f": 1}]},
	"cristal_lanza": {"fac": "cristal", "modelo": "cristal_torre_lanza", "tam": 3.4, "hp": 90, "r": 26, "pts": 1200,
		"armas": [{"p": "laser", "cd": 2.9, "ancho": 6, "aviso": 0.7, "dur": 0.5}, {"p": "rafaga", "cd": 2.0, "n": 5, "v": 230, "f": 1}]},
}

## Drones, satélites… por facción (las plantillas de nivel arman las oleadas con esto)
const PLANTEL := {
	"imperio": {"dron": "imperio_dron", "satelite": "imperio_satelite", "torreta": "imperio_torreta", "bateria": "imperio_bateria",
		"constructora": "imperio_constructora", "sembradora": "imperio_sembradora", "apresadora": "imperio_apresadora",
		"pesada": "imperio_remolcador", "convoy": "imperio_vagon", "chica": "imperio_constructora"},
	"marchitos": {"dron": "marchitos_dron", "satelite": "marchitos_satelite", "torreta": "marchitos_torreta", "bateria": "marchitos_bateria",
		"constructora": "marchitos_constructora", "sembradora": "marchitos_sembradora", "apresadora": "marchitos_apresadora",
		"pesada": "sepulturero", "convoy": "marchitos_remolcador", "chica": "despojo"},
	"brotes": {"dron": "brotes_dron", "satelite": "brotes_satelite", "torreta": "brotes_torreta", "bateria": "brotes_bateria",
		"constructora": "brotes_constructora", "sembradora": "brotes_sembradora", "apresadora": "brotes_apresadora",
		"pesada": "enredadera", "convoy": "enredadera", "chica": "enredadera_semilla"},
}

## Estilo de tiro por facción para las plantillas de jefe: {abanico, anillo, especial, lluvia}
static func estilo(fac: String) -> Dictionary:
	match fac:
		"imperio":
			return {"abanico": {"p": "apuntado", "n": 5, "ab": 40, "v": 140, "f": 0, "r": 9},
				"anillo": {"p": "anillo", "n": 22, "v": 110, "f": 2, "c": 1, "paso": 8},
				"espiral": {"p": "espiral", "brazos": 4, "paso": 10, "v": 130, "f": 1},
				"muro": {"p": "muro", "n": 20, "v": 120, "f": 0, "r": 8, "hueco": 110},
				"laser": {"p": "laser", "ancho": 16, "aviso": 1.1, "dur": 1.0},
				"racimo": {"p": "racimo", "v": 140, "hijas": 16, "f": 2, "t": 1.2, "r_madre": 14}}
		"marchitos":
			return {"abanico": {"p": "seno", "n": 5, "ab": 60, "v": 130, "amp": 24, "f": 4},
				"anillo": {"p": "anillo", "n": 20, "v": 105, "giro": 30, "f": 4},
				"espiral": {"p": "espiral_doble", "brazos": 3, "paso": 13, "v": 120, "f": 1},
				"muro": {"p": "seno", "n": 9, "ab": 140, "v": 110, "amp": 34, "f": 4, "apunta": false},
				"laser": {"p": "barrido", "ancho": 18, "aviso": 1.0, "dur": 1.6, "giro": 30},
				"racimo": {"p": "racimo", "v": 120, "hijas": 14, "f": 4, "t": 1.1, "r_madre": 13}}
		"brotes":
			return {"abanico": {"p": "rafaga", "n": 5, "lineas": 5, "ab": 60, "v": 200, "f": 3, "r": 4},
				"anillo": {"p": "flor", "petalos": 6, "por": 4, "v": 120, "f": 3, "r": 4, "giro": 30},
				"espiral": {"p": "espiral", "brazos": 5, "paso": 9, "v": 160, "f": 3, "r": 4},
				"muro": {"p": "lluvia", "n": 6, "v": 170, "f": 3, "r": 4},
				"laser": {"p": "laser", "ancho": 6, "aviso": 0.6, "dur": 0.5},
				"racimo": {"p": "racimo", "v": 140, "hijas": 12, "f": 3, "t": 0.9, "r_madre": 12}}
		"custodios":
			return {"abanico": {"p": "apuntado", "n": 7, "ab": 50, "v": 150, "f": 2},
				"anillo": {"p": "anillo", "n": 24, "v": 100, "f": 2},
				"espiral": {"p": "espiral", "brazos": 4, "paso": 15, "v": 120, "f": 2},
				"muro": {"p": "rejilla", "v": 85, "f": 2, "sep": 50, "n": 4, "filas": 2},
				"laser": {"p": "laser", "ancho": 12, "aviso": 1.0, "dur": 0.9},
				"racimo": {"p": "racimo", "v": 130, "hijas": 16, "f": 2, "t": 1.1, "r_madre": 13}}
		_:
			return {"abanico": {"p": "apuntado", "n": 7, "ab": 70, "v": 170, "f": 1},
				"anillo": {"p": "anillo", "n": 26, "v": 110, "f": 1},
				"espiral": {"p": "espiral_doble", "brazos": 4, "paso": 11, "v": 130, "f": 1},
				"muro": {"p": "gravedad", "n": 18, "v": 160, "g": 140, "f": 0},
				"laser": {"p": "barrido", "ancho": 8, "aviso": 0.8, "dur": 1.4, "giro": 36},
				"racimo": {"p": "racimo", "v": 140, "hijas": 18, "f": 1, "t": 1.0, "r_madre": 13}}


static func arma(fac: String, nombre: String, cd: float, extra := {}) -> Dictionary:
	var w: Dictionary = (estilo(fac)[nombre] as Dictionary).duplicate()
	w["cd"] = cd
	w.merge(extra, true)
	return w


# ================================================================ jefes y edificios

## Jefes y edificios. fases: [{hp, t (s), armas, mov}] · piezas: [{off (px desde el centro), hp, r,
## modelo, tam, armas}]. Un jefe intermedio (inter) tiene dos fases cortas.
## Escala de cada jefe en pantalla: los Titanes ocupan ~la mitad del alto, los edificios jefe
## ~30 % del ancho (16:9), los intermedios algo más de la mitad de eso. Todo lo que cuelga del
## jefe (piezas, bocas, radios, altura) crece con él.
const ESCALA_JEFE := {"titan": 1.35, "plataforma": 2.3, "astillero_grande": 1.4, "nucleo": 1.6, "piramide": 2.0,
	"corona": 1.2, "ciudadela": 1.3, "singularidad": 1.1, "plataforma_inter": 2.0, "generador_inter": 2.4,
	"astillero_inter": 1.5, "deposito_inter": 1.85, "corona_inter": 2.0, "prisma_inter": 2.2}


static func jefe(clave: String, fac: String, acto := 1) -> Dictionary:
	var d := _jefe_base(clave, fac, acto)
	if d.is_empty():
		return d
	var k: float = ESCALA_JEFE.get(clave, 1.0)
	d["esc"] = k
	d["tam"] = float(d["tam"]) * k
	d["r"] = float(d["r"]) * k
	# arriba, con la parte de arriba dentro de la pantalla (debajo de la barra del jefe)
	# la Catacumba es larga y angosta: se pone de lado y más grande para que imponga
	if clave == "titan" and d["fac"] == "marchitos":
		d["giro"] = 90.0
		d["tam"] = float(d["tam"]) * 1.25
		d["r"] = float(d["r"]) * 1.2
		d["y"] = 230.0
	else:
		d["y"] = maxf(float(d["y"]), float(d["tam"]) * 9.5 + 60.0)
	for p in d.get("piezas", []):
		p["off"] = (p["off"] as Vector2) * k
		p["r"] = float(p["r"]) * k
		if float(p["tam"]) > 0.0:
			p["tam"] = float(p["tam"]) * k
		else:
			p["tam"] = (3.0 if String(p["modelo"]) in ["", "monolito"] and d["fac"] == "custodios" else 2.6) * k
		for w in p["armas"]:
			_escalar_arma(w, k)
	for f in d["fases"]:
		for w in f["armas"]:
			_escalar_arma(w, k)
	if d.has("giro"):
		# de lado: bocas y piezas giran con el casco (lo largo pasa a ser lo ancho)
		var kg := float(d["tam"]) / (float(d["tam"]) / 1.25)
		for p in d.get("piezas", []):
			var o: Vector2 = p["off"]
			p["off"] = Vector2(o.y, -o.x) * kg
		for f in d["fases"]:
			for w in f["armas"]:
				if w.has("off"):
					var o2: Vector2 = w["off"]
					w["off"] = Vector2(o2.y * kg, o2.x * 0.5)
	return d


static func _escalar_arma(w: Dictionary, k: float) -> void:
	if w.has("off"):
		w["off"] = (w["off"] as Vector2) * k
	if w.has("dx"):
		w["dx"] = float(w["dx"]) * k
	if w.has("ancho") and String(w.get("p", "")) in ["laser", "barrido", "cortina"]:
		w["ancho"] = float(w["ancho"]) * (1.0 + (k - 1.0) * 0.5)


static func _jefe_base(clave: String, fac: String, acto := 1) -> Dictionary:
	var k := 1.0 + 0.25 * (acto - 1)          # vida extra en el acto II y III
	match clave:
		"plataforma":
			return {"nombre": "PLATAFORMA", "modelo": fac + "_plataforma", "tam": 8.5, "fac": fac, "r": 70, "y": 170.0, "pts": 20000,
				"piezas": [_bat(fac, Vector2(-130, 30), acto), _bat(fac, Vector2(130, 30), acto)],
				"fases": [
					{"hp": 700 * k, "t": 30.0, "mov": "vaiven", "armas": [arma(fac, "abanico", 1.4), arma(fac, "anillo", 2.4)]},
					{"hp": 800 * k, "t": 35.0, "mov": "vaiven", "armas": [arma(fac, "espiral", 0.14), arma(fac, "abanico", 2.0), arma(fac, "laser", 4.0)]},
				]}
		"plataforma_inter":
			return {"nombre": "PLATAFORMA", "modelo": fac + "_plataforma", "tam": 6.0, "fac": fac, "r": 50, "y": 150.0, "pts": 8000, "inter": true,
				"fases": [{"hp": 380 * k, "t": 22.0, "mov": "vaiven", "armas": [arma(fac, "abanico", 1.5), arma(fac, "anillo", 3.0)]}]}
		"generador_inter":
			return {"nombre": "GENERADOR", "modelo": fac + "_generador", "tam": 5.0, "fac": fac, "r": 44, "y": 150.0, "pts": 8000, "inter": true,
				"piezas": [_bat(fac, Vector2(-110, 10), acto), _bat(fac, Vector2(110, 10), acto)],
				"fases": [{"hp": 420 * k, "t": 24.0, "mov": "vaiven", "armas": [arma(fac, "racimo", 2.2), arma(fac, "abanico", 1.6)]}]}
		"astillero_inter":
			return {"nombre": "ASTILLERO", "modelo": fac + "_astillero", "tam": 8.0, "fac": fac, "r": 60, "y": 150.0, "pts": 9000, "inter": true,
				"fases": [{"hp": 520 * k, "t": 26.0, "mov": "quieto", "armas": [arma(fac, "anillo", 2.0), {"p": "invocar", "cd": 3.0, "tipo": PLANTEL[fac]["dron"], "n": 3}]}]}
		"deposito_inter":
			return {"nombre": "DEPÓSITO", "modelo": fac + "_deposito", "tam": 6.5, "fac": fac, "r": 50, "y": 150.0, "pts": 9000, "inter": true,
				"fases": [{"hp": 520 * k, "t": 26.0, "mov": "vaiven", "armas": [arma(fac, "muro", 2.4), arma(fac, "espiral", 0.18)]}]}
		"astillero_grande":
			return {"nombre": "ASTILLERO MAYOR", "modelo": fac + "_astillero_grande", "tam": 15.0, "fac": fac, "r": 100, "y": 200.0, "pts": 40000,
				"piezas": [_tor(fac, Vector2(-200, 60), acto), _tor(fac, Vector2(200, 60), acto), _bat(fac, Vector2(-120, -50), acto), _bat(fac, Vector2(120, -50), acto)],
				"fases": [
					{"hp": 900 * k, "t": 35.0, "mov": "quieto", "armas": [arma(fac, "anillo", 2.0), {"p": "invocar", "cd": 2.6, "tipo": PLANTEL[fac]["dron"], "n": 3}]},
					{"hp": 1000 * k, "t": 40.0, "mov": "quieto", "armas": [arma(fac, "muro", 2.6), arma(fac, "espiral", 0.15), {"p": "invocar", "cd": 4.5, "tipo": PLANTEL[fac]["chica"], "n": 2}]},
					{"hp": 900 * k, "t": 40.0, "mov": "quieto", "armas": [arma(fac, "racimo", 1.6), arma(fac, "laser", 3.0), arma(fac, "abanico", 1.2)]},
				]}
		"nucleo":
			return {"nombre": "NÚCLEO", "modelo": fac + "_nucleo", "tam": 13.0, "fac": fac, "r": 90, "y": 190.0, "pts": 50000,
				"piezas": [_pieza(fac + "_generador", 4.0, Vector2(-190, -10), 160 * k, [arma(fac, "anillo", 2.6)]),
					_pieza(fac + "_generador", 4.0, Vector2(190, -10), 160 * k, [arma(fac, "anillo", 2.6)]),
					_pieza(fac + "_deposito", 4.4, Vector2(-120, 110), 200 * k, [arma(fac, "abanico", 1.8)]),
					_pieza(fac + "_deposito", 4.4, Vector2(120, 110), 200 * k, [arma(fac, "abanico", 1.8)])],
				"fases": [
					{"hp": 1000 * k, "t": 40.0, "mov": "quieto", "armas": [arma(fac, "espiral", 0.16)]},
					{"hp": 1100 * k, "t": 40.0, "mov": "quieto", "armas": [arma(fac, "espiral", 0.12), arma(fac, "muro", 2.4)]},
					{"hp": 1100 * k, "t": 45.0, "mov": "quieto", "armas": [arma(fac, "racimo", 1.3), arma(fac, "laser", 2.6), arma(fac, "anillo", 1.4)]},
				]}
		"titan":
			return titan(fac, acto)
		"piramide":
			return {"nombre": "PIRÁMIDE", "modelo": "custodios_piramide_invertida", "tam": 10.0, "fac": "custodios", "r": 80, "y": 190.0, "pts": 50000,
				"fases": [
					{"hp": 1300 * k, "t": 40.0, "mov": "vaiven", "armas": [arma("custodios", "muro", 2.0), arma("custodios", "laser", 3.0)]},
					{"hp": 1400 * k, "t": 45.0, "mov": "vaiven", "armas": [arma("custodios", "espiral", 0.13), {"p": "cortina", "cd": 4.0, "rayos": 3, "ancho": 14, "v": 130, "f": 2}]},
					{"hp": 1400 * k, "t": 45.0, "mov": "vaiven", "armas": [arma("custodios", "anillo", 0.9), arma("custodios", "racimo", 1.6), arma("custodios", "laser", 2.2)]},
				]}
		"corona":
			var mono: Array = []
			for i in 6:
				var a := TAU * i / 6.0 + PI / 6.0
				mono.append(_pieza("", 0.0, Vector2(cos(a) * 170.0, sin(a) * 120.0), 260 * k,
					[arma("custodios", "laser", 3.4 + i * 0.3), {"p": "apuntado", "cd": 2.0 + i * 0.2, "n": 3, "ab": 20, "v": 150, "f": 2}], 30))
			return {"nombre": "CORONA", "modelo": "custodios_corona", "tam": 17.0, "fac": "custodios", "r": 60, "y": 230.0, "pts": 60000,
				"piezas": mono, "giro_piezas": 0.25,
				"fases": [
					{"hp": 1200 * k, "t": 45.0, "mov": "quieto", "armas": [arma("custodios", "anillo", 2.0)]},
					{"hp": 1400 * k, "t": 50.0, "mov": "quieto", "armas": [arma("custodios", "espiral", 0.11), arma("custodios", "muro", 3.0)]},
					{"hp": 1400 * k, "t": 50.0, "mov": "quieto", "armas": [{"p": "flor", "cd": 0.9, "petalos": 7, "por": 4, "v": 115, "f": 2, "giro": 25}, arma("custodios", "racimo", 2.0)]},
				]}
		"corona_inter":
			return {"nombre": "PIRÁMIDE", "modelo": "custodios_piramide_invertida", "tam": 6.0, "fac": "custodios", "r": 46, "y": 150.0, "pts": 10000, "inter": true,
				"fases": [{"hp": 650 * k, "t": 26.0, "mov": "vaiven", "armas": [arma("custodios", "muro", 2.2), arma("custodios", "laser", 3.4)]}]}
		"ciudadela":
			return {"nombre": "CIUDADELA", "modelo": "cristal_ciudadela_anillo", "alt": "fortaleza_cristal", "tam": 16.0, "fac": "cristal", "r": 90, "y": 210.0, "pts": 60000,
				"piezas": [_pieza("cristal_torre_prisma", 3.2, Vector2(-200, 40), 300 * k, [arma("cristal", "laser", 3.6), arma("cristal", "abanico", 2.2)]),
					_pieza("cristal_torre_prisma", 3.2, Vector2(200, 40), 300 * k, [arma("cristal", "laser", 3.9), arma("cristal", "abanico", 2.2)]),
					_pieza("cristal_torre_lanza", 3.0, Vector2(-110, 130), 240 * k, [{"p": "laser", "cd": 2.4, "ancho": 6, "aviso": 0.6, "dur": 0.5}]),
					_pieza("cristal_torre_lanza", 3.0, Vector2(110, 130), 240 * k, [{"p": "laser", "cd": 2.6, "ancho": 6, "aviso": 0.6, "dur": 0.5}])],
				"fases": [
					{"hp": 1300 * k, "t": 45.0, "mov": "quieto", "armas": [arma("cristal", "anillo", 1.8)]},
					{"hp": 1400 * k, "t": 50.0, "mov": "quieto", "armas": [arma("cristal", "espiral", 0.12), arma("cristal", "racimo", 2.4)]},
					{"hp": 1500 * k, "t": 50.0, "mov": "quieto", "armas": [arma("cristal", "muro", 2.0), {"p": "cortina", "cd": 3.6, "rayos": 4, "ancho": 10, "v": 140, "f": 1}]},
				]}
		"prisma_inter":
			return {"nombre": "TORRE PRISMA", "modelo": "cristal_torre_prisma", "tam": 5.5, "fac": "cristal", "r": 44, "y": 150.0, "pts": 10000, "inter": true,
				"fases": [{"hp": 650 * k, "t": 26.0, "mov": "vaiven", "armas": [arma("cristal", "laser", 2.8), arma("cristal", "abanico", 1.4)]}]}
		"singularidad":
			var cr: Array = []
			for i in 4:
				var x := -165.0 + 110.0 * i
				cr.append(_pieza("", 0.0, Vector2(x, 10.0 if i % 3 == 0 else -14.0), 420 * k,
					[{"p": "apuntado", "cd": 1.6 + 0.2 * i, "n": 5, "ab": 40, "v": 170, "f": 1}, {"p": "barrido", "cd": 5.0 + i, "ancho": 7, "aviso": 0.9, "dur": 1.3, "giro": 40}], 26))
			return {"nombre": "SINGULARIDAD", "modelo": "cristal_singularidad", "tam": 19.0, "fac": "cristal", "r": 60, "y": 200.0, "pts": 100000,
				"piezas": cr, "final": true,
				"fases": [
					{"hp": 1400 * k, "t": 45.0, "mov": "vaiven", "armas": [{"p": "gravedad", "cd": 1.6, "n": 18, "v": 170, "g": 150, "f": 0, "centro": Vector2(GR.ANCHO * 0.5, 200)}]},
					{"hp": 1500 * k, "t": 50.0, "mov": "vaiven", "armas": [arma("cristal", "espiral", 0.1), {"p": "gravedad", "cd": 2.4, "n": 22, "v": 190, "g": 170, "f": 2, "centro": Vector2(GR.ANCHO * 0.5, 420)}]},
					{"hp": 1600 * k, "t": 50.0, "mov": "vaiven", "armas": [{"p": "flor", "cd": 0.8, "petalos": 8, "por": 4, "v": 120, "f": 1, "giro": -30}, arma("cristal", "laser", 2.0)]},
					{"hp": 1800 * k, "t": 60.0, "mov": "vaiven", "armas": [{"p": "espiral_doble", "cd": 0.09, "brazos": 4, "paso": 9, "v": 140, "f": 1},
						{"p": "gravedad", "cd": 2.0, "n": 20, "v": 200, "g": 190, "f": 0, "centro": Vector2(GR.ANCHO * 0.5, 330)}, {"p": "cortina", "cd": 4.4, "rayos": 3, "ancho": 10, "v": 120, "f": 2}]},
				]}
	push_error("Jefe desconocido: " + clave)
	return {}


static func _pieza(modelo: String, tam: float, off: Vector2, hp: float, armas: Array, r := 30) -> Dictionary:
	return {"modelo": modelo, "tam": tam, "off": off, "hp": hp, "r": r, "armas": armas}


static func _bat(fac: String, off: Vector2, acto: int) -> Dictionary:
	var base: Dictionary = ENEMIGOS[PLANTEL[fac]["bateria"]]
	return _pieza(base["modelo"], 3.2, off, 140.0 * (1.0 + 0.25 * (acto - 1)), (base["armas"] as Array).duplicate(true), 26)


static func _tor(fac: String, off: Vector2, acto: int) -> Dictionary:
	var base: Dictionary = ENEMIGOS[PLANTEL[fac]["torreta"]]
	return _pieza(base["modelo"], 2.6, off, 110.0 * (1.0 + 0.25 * (acto - 1)), (base["armas"] as Array).duplicate(true), 22)


## Titanes: tres fases propias por raza (Cenit, Catacumba, Ceiba)
static func titan(fac: String, acto: int) -> Dictionary:
	var k := 1.0 + 0.25 * (acto - 1)
	match fac:
		"imperio":
			return {"nombre": "CENIT", "modelo": "titan_imperio", "tam": 15.0, "fac": fac, "r": 80, "y": 180.0, "pts": 80000, "titan": true,
				"fases": [
					# relámpagos entre los dos cañones y un gran disparo lento que revienta en anillos
					{"hp": 1500 * k, "t": 45.0, "mov": "vaiven", "armas": [{"p": "relampago", "cd": 2.6, "dx": 70, "ancho": 7, "n": 7, "v": 150, "off": Vector2(0, 90)},
						{"p": "racimo", "cd": 2.2, "v": 110, "hijas": 20, "f": 2, "t": 1.4, "r_madre": 16, "v_hijas": 110, "off": Vector2(0, 100)}]},
					# espirales dobles art déco
					{"hp": 1600 * k, "t": 50.0, "mov": "vaiven", "armas": [{"p": "espiral_doble", "cd": 0.12, "brazos": 4, "paso": 8, "v": 125, "f": 2},
						{"p": "apuntado", "cd": 1.6, "n": 3, "ab": 12, "v": 190, "f": 0, "r": 10}]},
					# cortinas con rayos telegrafiados
					{"hp": 1700 * k, "t": 55.0, "mov": "vaiven", "armas": [{"p": "cortina", "cd": 3.4, "rayos": 3, "ancho": 16, "v": 130, "f": 1, "n": 12},
						{"p": "muro", "cd": 2.2, "n": 20, "v": 120, "f": 0, "r": 8, "hueco": 100}, {"p": "anillo", "cd": 1.8, "n": 18, "v": 100, "f": 2, "c": 1}]},
				]}
		"marchitos":
			return {"nombre": "CATACUMBA", "modelo": "titan_marchitos", "tam": 15.0, "fac": fac, "r": 80, "y": 180.0, "pts": 80000, "titan": true,
				"fases": [
					# rayo central sostenido que barre
					{"hp": 1500 * k, "t": 45.0, "mov": "vaiven", "armas": [{"p": "barrido", "cd": 4.5, "ancho": 24, "aviso": 1.2, "dur": 2.4, "giro": 28, "off": Vector2(0, 80)},
						{"p": "seno", "cd": 1.0, "n": 6, "ab": 90, "v": 125, "amp": 28, "f": 4}]},
					# ríos de serpientes
					{"hp": 1600 * k, "t": 50.0, "mov": "vaiven", "armas": [{"p": "seno", "cd": 0.22, "n": 2, "ab": 160, "v": 135, "amp": 40, "frec": 5.0, "f": 4, "apunta": false},
						{"p": "seno", "cd": 1.4, "n": 5, "ab": 30, "v": 160, "amp": 18, "f": 1}]},
					# reanima escoltas
					{"hp": 1700 * k, "t": 55.0, "mov": "vaiven", "armas": [{"p": "reanimar", "cd": 5.0, "n": 3}, {"p": "anillo", "cd": 1.3, "n": 22, "v": 100, "giro": 32, "f": 4},
						{"p": "barrido", "cd": 5.5, "ancho": 20, "aviso": 1.1, "dur": 2.0, "giro": -34, "off": Vector2(0, 80)}]},
				]}
		_:
			return {"nombre": "CEIBA", "modelo": "titan_brotes", "tam": 15.0, "fac": "brotes", "r": 80, "y": 180.0, "pts": 80000, "titan": true,
				"fases": [
					# triples ráfagas desde los cristales de la melena
					{"hp": 1500 * k, "t": 45.0, "mov": "vaiven", "armas": [{"p": "rafaga", "cd": 0.9, "n": 5, "lineas": 3, "ab": 30, "v": 210, "f": 3, "r": 4, "off": Vector2(-120, 20)},
						{"p": "rafaga", "cd": 0.9, "n": 5, "lineas": 3, "ab": 30, "v": 210, "f": 3, "r": 4, "off": Vector2(120, 20)},
						{"p": "rafaga", "cd": 1.8, "n": 6, "lineas": 1, "v": 230, "f": 3, "r": 4, "con_laser": true}]},
					# lluvia de espinas
					{"hp": 1600 * k, "t": 50.0, "mov": "vaiven", "armas": [{"p": "lluvia", "cd": 0.12, "n": 2, "v": 190, "f": 3, "r": 4, "acc": 40},
						{"p": "racimo", "cd": 2.0, "n": 2, "ab": 60, "v": 140, "hijas": 12, "f": 3, "r_madre": 12, "t": 0.9}]},
					# flores de balas que giran
					{"hp": 1700 * k, "t": 55.0, "mov": "vaiven", "armas": [{"p": "flor", "cd": 0.7, "petalos": 7, "por": 4, "v": 125, "f": 3, "r": 4, "giro": 35},
						{"p": "flor", "cd": 0.95, "petalos": 5, "por": 3, "v": 105, "f": 0, "r": 5, "giro": -40, "c": 1}]},
				]}
