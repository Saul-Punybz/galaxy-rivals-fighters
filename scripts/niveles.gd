class_name Niveles
extends RefCounted
## Campaña de 12 niveles en tres actos, dirigida por datos. Rival A y B = las otras dos razas
## respecto al jugador 1 (orden Imperio → Marchitos → Brotes saltándose la propia).
##   Acto I  (A):  1 afueras · 2 astilleros · 3 la base · 4 la flota
##   Acto II (B):  5 afueras · 6 astilleros · 7 la base · 8 la flota (más duro, formaciones propias)
##   Acto III (neutrales): 9 Custodios · 10 Custodios (Corona) · 11 Cristal · 12 Singularidad
##
## Un nivel: {num, acto, fac, etapa, fondo, eventos, inter, jefe, largo, debut}
## Evento: {t, e (clave de Catalogo.ENEMIGOS), n, form, x (0..1), sep, mov {tipo, ...}, elite}
## Movimientos: baja · entra · seno · arco · cruza · fijo · persigue (ver Enemigo).

const TOTAL := 12
const ETAPAS := ["afueras", "astilleros", "base", "flota"]
const JEFE_ETAPA := {"afueras": "plataforma", "astilleros": "astillero_grande", "base": "nucleo", "flota": "titan"}
const INTER_ETAPA := {"afueras": "generador_inter", "astilleros": "astillero_inter", "base": "deposito_inter", "flota": "plataforma_inter"}
const LARGO := 120.0                 # segundos de oleadas antes del jefe

## Fondos: uno propio por nivel
const FONDOS := [
	{"cielo": 1, "tinte": Color(1.0, 0.9, 0.8), "gas_a": Color(0.16, 0.08, 0.04), "gas_b": Color(0.05, 0.08, 0.16), "planeta": "roca", "asteroides": true},
	{"cielo": 1, "tinte": Color(0.95, 0.85, 0.75), "gas_a": Color(0.2, 0.1, 0.04), "gas_b": Color(0.14, 0.05, 0.08), "ruinas": true, "nebulosa": Color(0.5, 0.25, 0.1)},
	{"cielo": 2, "tinte": Color(0.85, 0.9, 1.0), "gas_a": Color(0.04, 0.08, 0.18), "gas_b": Color(0.02, 0.12, 0.14), "planeta": "ciudad", "luna": true},
	{"cielo": 3, "tinte": Color(1.0, 0.85, 0.7), "gas_a": Color(0.22, 0.1, 0.03), "gas_b": Color(0.1, 0.03, 0.02), "sol": Color(1.0, 0.6, 0.25), "asteroides": true},
	{"cielo": 2, "tinte": Color(0.8, 0.9, 1.0), "gas_a": Color(0.03, 0.1, 0.16), "gas_b": Color(0.08, 0.12, 0.2), "planeta": "hielo", "asteroides": true},
	{"cielo": 3, "tinte": Color(0.9, 0.85, 1.0), "gas_a": Color(0.12, 0.04, 0.2), "gas_b": Color(0.05, 0.03, 0.14), "nebulosa": Color(0.35, 0.15, 0.5), "ruinas": true},
	{"cielo": 1, "tinte": Color(1.0, 0.8, 0.75), "gas_a": Color(0.2, 0.05, 0.02), "gas_b": Color(0.08, 0.02, 0.02), "planeta": "lava"},
	{"cielo": 3, "tinte": Color(1.0, 0.75, 0.7), "gas_a": Color(0.2, 0.04, 0.04), "gas_b": Color(0.1, 0.02, 0.08), "sol": Color(1.0, 0.3, 0.2), "asteroides": true, "densos": true},
	{"cielo": 2, "tinte": Color(0.75, 1.0, 0.85), "gas_a": Color(0.02, 0.12, 0.08), "gas_b": Color(0.02, 0.06, 0.06), "ruinas": true, "planeta": "oscuro"},
	{"cielo": 3, "tinte": Color(0.7, 0.95, 0.85), "gas_a": Color(0.03, 0.16, 0.1), "gas_b": Color(0.0, 0.05, 0.04), "nebulosa": Color(0.1, 0.45, 0.3), "ruinas": true},
	{"cielo": 2, "tinte": Color(0.75, 0.85, 1.0), "gas_a": Color(0.03, 0.08, 0.22), "gas_b": Color(0.06, 0.14, 0.26), "nebulosa": Color(0.2, 0.4, 0.8), "cristales": true},
	{"cielo": 1, "tinte": Color(0.6, 0.7, 1.0), "gas_a": Color(0.06, 0.06, 0.2), "gas_b": Color(0.12, 0.04, 0.22), "nebulosa": Color(0.3, 0.3, 0.9), "vortice": true, "cristales": true},
]


## Raza enemiga del nivel n (1..12) según la raza del jugador 1
static func faccion(n: int, raza_j1: String) -> String:
	var riv := GR.rivales(raza_j1)
	if n <= 4:
		return riv[0]
	if n <= 8:
		return riv[1]
	return "custodios" if n <= 10 else "cristal"


static func nivel(n: int, raza_j1: String) -> Dictionary:
	n = clampi(n, 1, TOTAL)
	var fac := faccion(n, raza_j1)
	var d := {"num": n, "acto": 1 if n <= 4 else (2 if n <= 8 else 3), "fac": fac, "fondo": FONDOS[n - 1], "largo": LARGO}
	if n <= 8:
		var etapa: String = ETAPAS[(n - 1) % 4]
		d["etapa"] = etapa
		d["eventos"] = _oleadas(fac, etapa, int(d["acto"]), n)
		d["inter"] = {"t": 58.0, "clave": INTER_ETAPA[etapa], "fac": fac}
		d["jefe"] = {"clave": JEFE_ETAPA[etapa], "fac": fac}
	else:
		d["etapa"] = ["custodios", "corona", "cristal", "singularidad"][n - 9]
		d["eventos"] = _oleadas_neutral(n)
		match n:
			9:
				d["inter"] = {"t": 58.0, "clave": "prisma_inter", "fac": "cristal"}
				d["jefe"] = {"clave": "piramide", "fac": "custodios"}
			10:
				d["inter"] = {"t": 58.0, "clave": "corona_inter", "fac": "custodios"}
				d["jefe"] = {"clave": "corona", "fac": "custodios"}
			11:
				d["inter"] = {"t": 58.0, "clave": "prisma_inter", "fac": "cristal"}
				d["jefe"] = {"clave": "ciudadela", "fac": "cristal"}
			12:
				d["inter"] = {"t": 58.0, "clave": "corona_inter", "fac": "custodios"}
				d["jefe"] = {"clave": "singularidad", "fac": "cristal"}
	d["debut"] = _debut(d)
	d["peligros"] = PELIGROS[n - 1]
	return d


## Lo que debuta en cada nivel (para las pruebas y el diseño)
static func _debut(d: Dictionary) -> String:
	match int(d["num"]):
		1: return "torreta"
		2: return "sembradora"
		3: return "apresadora"
		4: return "pesada"
		5: return "convoy"
		6: return "racimo_cruzado"
		7: return "bateria_doble"
		8: return "pesada_escoltada"
		9: return "custodios_piramide"
		10: return "custodios_esquirla"
		11: return "cristal_prisma"
		_: return "gravedad"


## Peligros de escenario por nivel: asteroides destruibles (sueltan fichas), nubes de gas que
## tapan naves (no balas) y tormentas de viento que empujan balas y naves.
const PELIGROS := [["asteroides"], ["gas"], ["tormenta", "asteroides"], ["asteroides", "gas"],
	["gas"], ["asteroides", "tormenta"], ["gas", "tormenta"], ["asteroides", "gas", "tormenta"],
	["asteroides"], ["gas"], ["tormenta", "gas"], ["gas", "tormenta", "asteroides"]]


static func _ev(t: float, e: String, n: int, form: String, x: float, mov: Dictionary, elite := false, sep := 60.0) -> Dictionary:
	return {"t": t, "e": e, "n": n, "form": form, "x": x, "mov": mov, "elite": elite, "sep": sep}


## Oleadas de un nivel de raza (afueras, astilleros, base, flota). El acto II usa otras
## formaciones y entra más denso; cada etapa trae su debut.
static func _oleadas(fac: String, etapa: String, acto: int, n: int) -> Array:
	var P: Dictionary = Catalogo.PLANTEL[fac]
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 7919 + hash(fac)
	var ev: Array = []
	var dos := acto == 2
	var t := 2.0
	var formas := ["linea", "cuna", "columna"] if not dos else ["v", "par", "arco"]
	while t < LARGO - 4.0:
		if t > 52.0 and t < 64.0:      # el intermedio entra a los 58 s
			t = 64.0
		var r := rng.randf()
		var x := rng.randf_range(0.2, 0.8)
		var f: String = formas[rng.randi() % formas.size()]
		match etapa:
			"afueras":
				if r < 0.35:
					ev.append(_ev(t, P["dron"], 5 if not dos else 7, f, x, {"tipo": "entra", "y": rng.randf_range(140, 260), "espera": 2.5, "v": 150}))
				elif r < 0.6:
					ev.append(_ev(t, P["torreta"], 2 if not dos else 3, "linea", x, {"tipo": "fijo"}, false, 160.0))
				elif r < 0.75:
					ev.append(_ev(t, P["bateria"], 1, "linea", x, {"tipo": "fijo"}, rng.randf() < 0.3))
				elif r < 0.88:
					ev.append(_ev(t, P["satelite"], 2, "par", x, {"tipo": "seno", "v": 60, "amp": 80, "frec": 0.8}, true, 200.0))
				else:
					ev.append(_ev(t, P["constructora"], 3, "columna", x, {"tipo": "arco", "lado": 1 if x > 0.5 else -1, "v": 170}))
				if dos and rng.randf() < 0.35:
					ev.append(_ev(t + 1.5, P["convoy"], 4, "fila", 0.0, {"tipo": "cruza", "y": rng.randf_range(120, 300), "lado": -1 if rng.randf() < 0.5 else 1, "v": 90}, false, 70.0))
			"astilleros":
				if r < 0.3:
					ev.append(_ev(t, P["dron"], 6 if not dos else 8, f, x, {"tipo": "arco", "lado": -1 if rng.randf() < 0.5 else 1, "v": 190}))
				elif r < 0.5:
					ev.append(_ev(t, P["constructora"], 3, f, x, {"tipo": "entra", "y": 200, "espera": 3.0, "v": 120}, true))
				elif r < 0.7:
					ev.append(_ev(t, P["sembradora"], 2, "par", x, {"tipo": "entra", "y": 160, "espera": 3.5, "v": 110}, false, 240.0))
				elif r < 0.85:
					ev.append(_ev(t, P["satelite"], 3, "linea", x, {"tipo": "baja", "v": 70}, false, 130.0))
				else:
					ev.append(_ev(t, P["pesada"], 1, "linea", x, {"tipo": "entra", "y": 170, "espera": 6.0, "v": 50}, true))
				if dos and rng.randf() < 0.4:
					ev.append(_ev(t + 1.0, P["sembradora"], 2, "par", 1.0 - x, {"tipo": "cruza", "y": 140, "lado": 1, "v": 80}, false, 120.0))
			"base":
				if r < 0.3:
					ev.append(_ev(t, P["torreta"], 3, "linea", x, {"tipo": "fijo"}, false, 120.0))
				elif r < 0.5:
					ev.append(_ev(t, P["bateria"], 2 if dos else 1, "linea", x, {"tipo": "fijo"}, rng.randf() < 0.3, 220.0))
				elif r < 0.65:
					ev.append(_ev(t, P["apresadora"], 1, "linea", x, {"tipo": "entra", "y": 150, "espera": 5.0, "v": 90}, true))
				elif r < 0.85:
					ev.append(_ev(t, P["dron"], 6, f, x, {"tipo": "seno", "v": 110, "amp": 70, "frec": 1.2}))
				else:
					ev.append(_ev(t, P["satelite"], 2, "par", x, {"tipo": "entra", "y": 200, "espera": 4.0, "v": 80}, false, 220.0))
			"flota":
				if r < 0.3:
					ev.append(_ev(t, P["chica"], 6 if not dos else 8, f, x, {"tipo": "persigue" if P["chica"] == "enredadera_semilla" else "arco", "lado": -1 if x < 0.5 else 1, "v": 160}))
				elif r < 0.45:
					ev.append(_ev(t, P["dron"], 7, "v", x, {"tipo": "entra", "y": 220, "espera": 2.0, "v": 170}))
				elif r < 0.65:
					ev.append(_ev(t, P["pesada"], 1, "linea", x, {"tipo": "entra", "y": 160, "espera": 7.0, "v": 45}, rng.randf() < 0.5))
					if dos:
						ev.append(_ev(t + 0.5, P["dron"], 4, "par", x, {"tipo": "entra", "y": 250, "espera": 6.0, "v": 60}, false, 90.0))
				elif r < 0.8:
					ev.append(_ev(t, P["convoy"], 3, "fila", 0.0, {"tipo": "cruza", "y": rng.randf_range(110, 260), "lado": -1 if rng.randf() < 0.5 else 1, "v": 85}, false, 110.0))
				else:
					ev.append(_ev(t, P["apresadora"], 2, "par", x, {"tipo": "entra", "y": 140, "espera": 4.0, "v": 90}, true, 260.0))
		t += rng.randf_range(2.4, 3.4) * (0.82 if dos else 1.0)
	# debut garantizado de la etapa (por si el azar no lo trajo)
	match etapa:
		"afueras": ev.append(_ev(6.0, P["torreta"], 2, "linea", 0.5, {"tipo": "fijo"}, true, 200.0))
		"astilleros": ev.append(_ev(10.0, P["sembradora"], 1, "linea", 0.5, {"tipo": "entra", "y": 170, "espera": 4.0, "v": 100}, true))
		"base": ev.append(_ev(12.0, P["apresadora"], 1, "linea", 0.35, {"tipo": "entra", "y": 150, "espera": 5.0, "v": 90}, true))
		"flota": ev.append(_ev(16.0, P["pesada"], 1, "linea", 0.5, {"tipo": "entra", "y": 170, "espera": 7.0, "v": 45}, true))
	ev.sort_custom(func(a, b) -> bool: return float(a["t"]) < float(b["t"]))
	return ev


static func _oleadas_neutral(n: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 104729
	var ev: Array = []
	var t := 2.0
	var cust := n <= 10 or (n == 12 and true)
	while t < LARGO - 4.0:
		if t > 52.0 and t < 64.0:
			t = 64.0
		var r := rng.randf()
		var x := rng.randf_range(0.2, 0.8)
		var segunda := t > 60.0
		if n == 9 or (n == 12 and not segunda):
			if r < 0.4:
				ev.append(_ev(t, "custodios_esquirla", 6, "cuna", x, {"tipo": "entra", "y": 200, "espera": 2.5, "v": 140}))
			elif r < 0.7:
				ev.append(_ev(t, "custodios_piramide", 1, "linea", x, {"tipo": "entra", "y": 170, "espera": 6.0, "v": 50}, rng.randf() < 0.4))
			else:
				ev.append(_ev(t, "custodios_esquirla", 5, "columna", x, {"tipo": "seno", "v": 100, "amp": 90, "frec": 1.0}))
		elif n == 10:
			if r < 0.45:
				ev.append(_ev(t, "custodios_esquirla", 8, "v", x, {"tipo": "arco", "lado": -1 if x < 0.5 else 1, "v": 180}))
			elif r < 0.8:
				ev.append(_ev(t, "custodios_piramide", 2, "par", x, {"tipo": "entra", "y": 160, "espera": 6.0, "v": 50}, true, 260.0))
			else:
				ev.append(_ev(t, "custodios_esquirla", 6, "linea", x, {"tipo": "persigue", "v": 150}))
		else:
			if r < 0.35:
				ev.append(_ev(t, "cristal_esquirla", 7, "cuna" if n == 11 else "v", x, {"tipo": "entra", "y": 210, "espera": 2.0, "v": 160}))
			elif r < 0.6:
				ev.append(_ev(t, "cristal_prisma", 1, "linea", x, {"tipo": "entra", "y": 160, "espera": 6.0, "v": 50}, rng.randf() < 0.4))
			elif r < 0.8:
				ev.append(_ev(t, "cristal_lanza", 2, "par", x, {"tipo": "entra", "y": 180, "espera": 5.0, "v": 60}, false, 240.0))
			else:
				ev.append(_ev(t, "cristal_esquirla", 6, "columna", x, {"tipo": "arco", "lado": -1 if x < 0.5 else 1, "v": 190}))
		t += rng.randf_range(2.3, 3.2)
	match n:
		9: ev.append(_ev(5.0, "custodios_piramide", 1, "linea", 0.5, {"tipo": "entra", "y": 170, "espera": 6.0, "v": 50}, true))
		10: ev.append(_ev(4.0, "custodios_esquirla", 8, "v", 0.5, {"tipo": "arco", "lado": 1, "v": 180}, true))
		11: ev.append(_ev(5.0, "cristal_prisma", 1, "linea", 0.5, {"tipo": "entra", "y": 160, "espera": 6.0, "v": 50}, true))
	ev.sort_custom(func(a, b) -> bool: return float(a["t"]) < float(b["t"]))
	return ev


## Claves de modelo que usa un nivel (para precargar en la pantalla de carga)
static func modelos(d: Dictionary) -> Array:
	var out := {}
	for e in d["eventos"]:
		var info: Dictionary = Catalogo.ENEMIGOS.get(e["e"], {})
		if info.has("modelo"):
			out[info["modelo"]] = true
	for k in ["inter", "jefe"]:
		if d.has(k):
			var j: Dictionary = Catalogo.jefe(d[k]["clave"], d[k]["fac"], int(d["acto"]))
			out[j.get("modelo", "")] = true
			if j.has("alt"):
				out[j["alt"]] = true
			for p in j.get("piezas", []):
				out[p["modelo"]] = true
	out.erase("")
	return out.keys()
