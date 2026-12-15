class_name Patrones
extends RefCounted
## Biblioteca de patrones de balas componibles. Cada arma de un enemigo o jefe es un diccionario
## {"p": nombre, "cd": segundos, ...parámetros}; `disparar` la ejecuta desde un origen.
## La dificultad entra por juego.dens (cantidad) y balas.vel_mult (velocidad).
##
## Parámetros comunes: n (balas) · v (px/s) · f (forma: 0 orbe 1 grano 2 rombo 3 espina) ·
## c (0 = color principal de la facción, 1 = secundario) · r (radio) · ab (abertura en grados)
##
## Patrones: apuntado · anillo · espiral · espiral_doble · muro · lluvia · seno · racimo ·
## gravedad · laser · barrido · rafaga · flor · rejilla · retardo · amarre · relampago · cortina

## Regla dura de NORMAL: todo patrón deja un paso de al menos 3 anchos visibles de la nave pesada
## (la Catedral mide ~0.6 de su largo de ancho). Muros, rejillas y anillos abren ese hueco cerca
## del jugador; los rayos apuntados no se juntan (nunca dos que encierren).
static func paso_min() -> float:
	return 3.0 * 9.4 * 0.6 / GR.K


## Ancho visible de la nave pesada (Catedral), en px del campo
static func ancho_nave() -> float:
	return 9.4 * 0.6 / GR.K


# ================================================================ formas legibles
# Los enemigos comunes atacan con UNA forma por tipo, siempre la misma, con balas rectas a velocidad
# constante y equiespaciadas: LINEA (columna de 4) · PAR (dos juntas) · ABANICO3/ABANICO5 (ángulos
# iguales, con paso para la nave entre vecinas a la distancia del jugador) · ANILLO (en realidad un
# ARCO corto hacia el jugador: dos tramos apretados unidos por gas, con el hueco donde está él, que
# se apaga después de pasarlo) · MURO (tramo sólido con un hueco de 2,5 naves) · CRUZ (4 brazos
# de 2) · RAYO (los láseres con aviso). El ataque lo autoriza el director (`Juego.pedir_ataque`).
const FORMAS := ["linea", "par", "abanico3", "abanico5", "anillo", "muro", "cruz", "rayo"]


## La forma de un arma de enemigo común (sale de su patrón original)
static func forma_de(w: Dictionary) -> String:
	var n := int(w.get("n", 1))
	match String(w["p"]):
		"apuntado", "seno":
			return "linea" if n <= 1 else ("par" if n == 2 else ("abanico3" if n <= 3 else "abanico5"))
		"rafaga":
			var lin := int(w.get("lineas", 1))
			return "linea" if lin <= 1 else ("par" if lin == 2 else "abanico5")
		"anillo", "racimo", "retardo", "gravedad", "flor":
			return "anillo"
		"espiral", "espiral_doble":
			return "cruz"
		"muro", "rejilla", "lluvia", "cortina", "relampago":
			return "muro"
		"laser", "barrido", "amarre":
			return "rayo"
	return "linea"


## Velocidad de las formas (antes de vel_mult): rápidas, para que un ataque no se quede flotando
## mezclado con el siguiente
static func v_forma(w: Dictionary) -> float:
	return maxf(float(w.get("v", 150.0)), 150.0) * 2.3


## Cuántas balas suelta una forma (para pedir permiso antes de empezar: el tope nunca corta)
static func balas_de(forma: String, o: Vector2, obj: Vector2) -> int:
	match forma:
		"linea": return 4
		"par": return 2
		"abanico3": return 3
		"abanico5": return 5
		"anillo": return ARCO_POR_LADO * 2
		"muro": return 10
		"cruz": return 8
		_: return 0


## Arco: balas por lado del hueco, separación entre vecinas (en naves pesadas, a la distancia del
## jugador) y hueco donde está él
const ARCO_POR_LADO := 5
const ARCO_SEP := 0.42
const ARCO_HUECO := 2.4
static var arcos := 0                   # contador de arcos (id de la banda de gas que une sus balas)


## Arco de `por_lado` balas a cada lado de un hueco apuntado a `obj`, apretadas para que se lean
## como una banda y no como puntos; se apagan (vida) poco después de pasar la distancia del jugador.
## Las balas llevan en a1 el número de arco y en a2 su orden (la banda de gas las une al dibujar).
static func arco(juego, o: Vector2, obj: Vector2, por_lado: int, v: float, f: int, col: Color, r: float, sep := ARCO_SEP, hueco := ARCO_HUECO) -> int:
	var b: Balas = juego.balas
	var anv := ancho_nave()
	var d := maxf(o.distance_to(obj), 260.0)
	var a0 := (obj - o).angle()
	var paso := anv * sep / d
	var medio := anv * hueco * 0.5 / d
	var vida := (d * 1.3 + 40.0) / maxf(v * b.vel_mult, 40.0)
	arcos += 1
	var hechas := 0
	for s in [-1.0, 1.0]:
		for k in por_lado:
			var a: float = a0 + s * (medio + k * paso)
			var i := b.enemiga(o, Vector2.from_angle(a) * v, f, col, r)
			if i >= 0:
				b.ene.vida[i] = vida
				b.ene.a1[i] = float(arcos)
				b.ene.a2[i] = s * (k + 1)
				hechas += 1
	return hechas


## Dispara una forma desde `o` en la dirección `dir` (fijada al empezar el aviso). Velocidad `v`
## (antes de vel_mult). Devuelve las balas creadas.
static func disparar_forma(juego, faccion: String, o: Vector2, forma: String, dir: Vector2, obj: Vector2, w: Dictionary) -> int:
	var b: Balas = juego.balas
	b.raza_actual = float(Balas.RAZA_IDX.get(faccion, 0.0))
	b.forma_forzada = 4 if faccion == "marchitos" else -1
	b.radio_k = 1.25
	var col := _color(juego, faccion, w)
	var f := int(w.get("f", 0))
	var v := v_forma(w)
	var r := maxf(float(w.get("r", 6.0)), 6.0)
	var a0 := dir.angle()
	var hechas := 0
	var anv := ancho_nave()
	match forma:
		"linea":
			for k in 4:
				hechas += int(b.enemiga(o - dir * k * 26.0, dir * v, f, col, r) >= 0)
		"par":
			var lat := dir.orthogonal()
			for s in [-1.0, 1.0]:
				hechas += int(b.enemiga(o + lat * s * 8.0, dir * v, f, col, r) >= 0)
		"abanico3", "abanico5":
			var n := 3 if forma == "abanico3" else 5
			var d := maxf(o.distance_to(obj), 260.0)
			var paso := maxf(anv * 1.5 / d, deg_to_rad(14.0))
			for k in n:
				var a := a0 + (k - (n - 1) * 0.5) * paso
				hechas += int(b.enemiga(o, Vector2.from_angle(a) * v, f, col, r) >= 0)
		"anillo":
			hechas += arco(juego, o, obj, ARCO_POR_LADO, v, f, col, r)
		"muro":
			# tramo horizontal sólido (cada 30 px) con un hueco de 2,5 naves donde está el jugador
			var hueco := anv * 2.5
			var hx := clampf(obj.x, hueco * 0.5 + 20.0, GR.ANCHO - hueco * 0.5 - 20.0)
			for s in [-1.0, 1.0]:
				for k in 5:
					var x: float = hx + s * (hueco * 0.5 + 15.0 + k * 30.0)
					if x > 0.0 and x < GR.ANCHO:
						hechas += int(b.enemiga(Vector2(x, o.y), Vector2(0, v), f, col, r) >= 0)
		"cruz":
			var giro := 0.0 if int(juego.t_total * 0.5) % 2 == 0 else PI * 0.25
			for k in 4:
				var a := PI * 0.5 + giro + TAU * k / 4.0
				for m in 2:
					hechas += int(b.enemiga(o + Vector2.from_angle(a) * m * 30.0, Vector2.from_angle(a) * v, f, col, r) >= 0)
	b.forma_forzada = -1
	b.radio_k = 1.0
	if hechas > 0 and juego.has_method("sonar_disparo_enemigo"):
		juego.sonar_disparo_enemigo(faccion)
	return hechas


const V_JEFE := 1.45

const NOMBRES := ["apuntado", "anillo", "espiral", "espiral_doble", "muro", "lluvia", "seno", "racimo",
	"gravedad", "laser", "barrido", "rafaga", "flor", "rejilla", "retardo", "amarre", "relampago", "cortina"]


## Variantes de forma/tamaño por raza y patrón: [forma (-1 = la del arma), escala del radio]
const VARIANTES := {
	"marchitos": {"seno": [4, 1.0], "anillo": [0, 1.35], "espiral_doble": [2, 0.85], "racimo": [0, 1.5], "apuntado": [3, 0.9]},
	"imperio": {"anillo": [2, 1.0], "espiral": [1, 0.9], "racimo": [0, 1.4], "muro": [0, 1.0]},
	"brotes": {"flor": [2, 0.9], "racimo": [0, 1.3], "rafaga": [3, 1.0], "lluvia": [3, 0.8]},
}


static func _color(juego, faccion: String, w: Dictionary) -> Color:
	var cs: Array = GR.COLOR.get(faccion, GR.COLOR[GR.IMPERIO])
	return cs[int(w.get("c", 0)) % 2]


static func _n(juego, w: Dictionary, base: int) -> int:
	return maxi(1, int(round(float(w.get("n", base)) * float(juego.dens) * float(juego.dens_extra))))


## Ejecuta un arma. `est` = estado propio del arma (ángulo de la espiral, etc.). Devuelve las
## balas creadas (para las pruebas).
static func disparar(juego, faccion: String, o: Vector2, w: Dictionary, est: Dictionary) -> int:
	var b: Balas = juego.balas
	b.raza_actual = float(Balas.RAZA_IDX.get(faccion, 0.0))
	# cada raza tiene 2-3 formas y tamaños según el patrón (no todas sus balas iguales)
	var vf: Array = VARIANTES.get(faccion, {}).get(String(w["p"]), [-1, 1.0])
	b.forma_forzada = int(vf[0])
	b.radio_k = float(vf[1])
	var col := _color(juego, faccion, w)
	var forma := int(w.get("f", 0))
	# las balas de los jefes, más rápidas: lentas se quedan flotando y encierran
	var v := float(w.get("v", 160.0)) * V_JEFE
	var r := float(w.get("r", 5.0))
	# lo apuntado fija la dirección al empezar el aviso, no al disparar
	var obj: Vector2 = est.get("obj_fijo", juego.objetivo(o))
	var a_obj := (obj - o).angle()
	var hechas := 0
	var n_antes: int = b.ene.n
	# NORMAL y ASISTIDO: toda bala va recta a velocidad constante (curvas solo en DURO)
	var p_nombre := String(w["p"])
	if not juego.curvas:
		match p_nombre:
			"seno": p_nombre = "apuntado"
			"racimo", "retardo", "gravedad":
				p_nombre = "anillo"
				if String(w["p"]) == "racimo":
					w = w.duplicate()
					w["n"] = int(w.get("hijas", 12))
			"lluvia": p_nombre = "muro"
	match p_nombre:
		"apuntado":
			var n: int = juego.cupo_apuntado(_n(juego, w, 3))
			var ab := deg_to_rad(float(w.get("ab", 30.0)))
			for k in n:
				var a := a_obj + (0.0 if n == 1 else lerpf(-ab * 0.5, ab * 0.5, float(k) / (n - 1)))
				hechas += int(b.enemiga(o, Vector2.from_angle(a) * v, forma, col, r) >= 0)
		"anillo":
			# ya no un anillo completo (al abrirse se leía como puntos sueltos): un ARCO apretado
			# hacia el jugador, con el hueco corrido un poco al azar, que se apaga tras pasarlo
			var n := _n(juego, w, 16)
			var off_h := randf_range(-0.12, 0.12) * ancho_nave() * 4.0
			var dest := obj + Vector2(off_h, 0)
			var ini := b.ene.n
			hechas += arco(juego, o, dest, clampi(n / 2, 4, 9), v, forma, col, r, 0.4, 2.6)
			for i in range(ini, b.ene.n):
				b.ene.giro[i] = deg_to_rad(float(w.get("giro", 0.0)))
				b.ene.acc[i] = float(w.get("acc", 0.0))
		"espiral", "espiral_doble":
			var brazos := maxi(1, int(round(float(w.get("brazos", 3)) * sqrt(float(juego.dens)))))
			var paso := deg_to_rad(float(w.get("paso", 11.0)))
			var a0 := float(est.get("a", 0.0))
			est["a"] = a0 + paso
			for k in brazos:
				var a := a0 + TAU * k / brazos
				hechas += int(b.enemiga(o, Vector2.from_angle(a) * v, forma, col, r) >= 0)
				if w["p"] == "espiral_doble":
					var a2 := -a0 * 1.0 + TAU * k / brazos + 0.3
					hechas += int(b.enemiga(o, Vector2.from_angle(a2) * v * 0.85, forma, _color(juego, faccion, {"c": 1 - int(w.get("c", 0))}), r) >= 0)
		"muro":
			var n := _n(juego, w, 18)
			var hueco := maxf(float(w.get("hueco", 90.0)), paso_min())
			var hx := clampf(obj.x + randf_range(-60, 60), 60, GR.ANCHO - 60)
			for k in n:
				var x := GR.ANCHO * (k + 0.5) / n
				if absf(x - hx) < hueco * 0.5:
					continue
				hechas += int(b.enemiga(Vector2(x, o.y), Vector2(0, v), forma, col, r) >= 0)
		"lluvia":
			var n := _n(juego, w, 4)
			for k in n:
				var p := Vector2(randf_range(10, GR.ANCHO - 10), -10.0)
				if w.get("desde_origen", false):
					p = o + Vector2(randf_range(-40, 40), 0)
				var a := PI * 0.5 + randf_range(-0.25, 0.25)
				var i := b.enemiga(p, Vector2.from_angle(a) * v * randf_range(0.8, 1.2), forma, col, r)
				if i >= 0:
					b.ene.acc[i] = float(w.get("acc", 0.0))
					hechas += 1
		"seno":
			var n := _n(juego, w, 3)
			var ab := deg_to_rad(float(w.get("ab", 40.0)))
			var base_a := a_obj if w.get("apunta", true) else PI * 0.5
			for k in n:
				var a := base_a + (0.0 if n == 1 else lerpf(-ab * 0.5, ab * 0.5, float(k) / (n - 1)))
				var i := b.enemiga(o, Vector2.from_angle(a) * v, forma, col, r)
				if i >= 0:
					b.ene.comp[i] = Balas.SENO
					b.ene.a1[i] = float(w.get("amp", 26.0))
					b.ene.a2[i] = float(w.get("frec", 6.0))
					b.ene.a3[i] = float(k) * 1.3 + (PI if k % 2 == 1 else 0.0)
					hechas += 1
		"racimo":
			var n := _n(juego, w, 1)
			var ab := deg_to_rad(float(w.get("ab", 50.0)))
			for k in n:
				var a := a_obj + (0.0 if n == 1 else lerpf(-ab * 0.5, ab * 0.5, float(k) / (n - 1)))
				var i := b.enemiga(o, Vector2.from_angle(a) * v, int(w.get("f_madre", 0)), col, float(w.get("r_madre", 11.0)))
				if i >= 0:
					b.ene.comp[i] = Balas.RACIMO
					b.ene.a1[i] = float(w.get("t", 1.1))
					b.ene.a2[i] = maxf(4.0, round(float(w.get("hijas", 12)) * float(juego.dens)))
					b.ene.a3[i] = float(w.get("v_hijas", 120.0))
					b.ene.acc[i] = -v * 0.6
					hechas += 1
		"gravedad":
			var n := _n(juego, w, 14)
			var off := randf() * TAU
			var centro: Vector2 = w.get("centro", o)
			for k in n:
				var a := off + TAU * k / n
				var i := b.enemiga(o, Vector2.from_angle(a) * v, forma, col, r)
				if i >= 0:
					b.ene.comp[i] = Balas.GRAVEDAD
					b.ene.a1[i] = centro.x
					b.ene.a2[i] = centro.y
					b.ene.a3[i] = float(w.get("g", 120.0))
					b.ene.vida[i] = float(w.get("vida", 7.0))
					b.ene.giro[i] = deg_to_rad(float(w.get("giro", 25.0)))
					hechas += 1
		"laser", "barrido", "amarre":
			if w["p"] != "amarre" and juego.rayos.hay_enemigo_apuntado():
				return 0                  # nunca dos rayos a la vez: no encierran
			var ang := a_obj if w.get("apunta", true) else deg_to_rad(float(w.get("ang", 90.0)))
			var aviso := float(w.get("aviso", 0.9)) / maxf(float(juego.vel_k), 0.5)
			var ry: Dictionary = juego.rayos.nuevo(o, ang, float(w.get("largo", 1100.0)), float(w.get("ancho", 10.0)), col,
				aviso, float(w.get("dur", 1.0)), true)
			if w["p"] == "barrido":
				# barre hacia el centro del campo y, a la distancia del jugador, a menos de la mitad
				# de la velocidad de la nave pesada: siempre se le puede ganar la carrera o cruzar antes
				var lim := 95.0 / maxf(o.distance_to(obj), 150.0)
				var giro := minf(deg_to_rad(float(w.get("giro", 40.0))), lim)
				var hacia := 1.0 if obj.x > GR.ANCHO * 0.5 else -1.0
				if absf(sin(ang)) < 0.5:
					hacia = 1.0 if randf() < 0.5 else -1.0
				ry["giro"] = giro * hacia
			if w["p"] == "amarre":
				ry["amarre"] = true
				ry["aviso"] = 0.4
			est["rayo"] = ry
			hechas += 1
		"rafaga":
			var lin := int(w.get("lineas", 1))
			var n: int = juego.cupo_apuntado(_n(juego, w, 6) * lin) / lin
			var ab := deg_to_rad(float(w.get("ab", 20.0)))
			for l in lin:
				var a := a_obj + (0.0 if lin == 1 else lerpf(-ab * 0.5, ab * 0.5, float(l) / (lin - 1)))
				for k in n:
					var dk := Vector2.from_angle(a)
					var i := b.enemiga(o - dk * k * 24.0 if not juego.curvas else o, dk * v * (1.0 if not juego.curvas else 1.0 + 0.09 * k), forma, col if k % 3 != 2 else _color(juego, faccion, {"c": 1}), r)
					hechas += int(i >= 0)
			if w.get("con_laser", false):
				# hilo guía de la ráfaga: marca el camino, no daña (0,25 s de aviso no se esquivan)
				var guia: Dictionary = juego.rayos.nuevo(o, a_obj, 900.0, 3.0, GR.COLOR[GR.BROTES][0], 0.25, 0.15, true)
				guia["guia"] = true
		"flor":
			var petalos := maxi(3, int(round(float(w.get("petalos", 6)) * sqrt(float(juego.dens)))))
			var por := int(w.get("por", 5))
			var off := float(est.get("rot", 0.0))
			est["rot"] = off + deg_to_rad(float(w.get("paso", 13.0)))
			for k in petalos:
				for m in por:
					var a := off + TAU * k / petalos + (m - por * 0.5) * 0.06
					var i := b.enemiga(o, Vector2.from_angle(a) * v * (0.7 + 0.08 * m), forma, col if m % 2 == 0 else _color(juego, faccion, {"c": 1}), r)
					if i >= 0:
						b.ene.giro[i] = deg_to_rad(float(w.get("giro", 35.0)))
						hechas += 1
		"rejilla":
			var n := _n(juego, w, 8)
			var sep := float(w.get("sep", 46.0))
			var x0 := fposmod(float(est.get("x", 0.0)), sep)
			est["x"] = x0 + sep * 0.5
			var filas := int(w.get("filas", 1))
			var hx2 := clampf(obj.x + randf_range(-120, 120), paso_min() * 0.5, GR.ANCHO - paso_min() * 0.5)
			for f in filas:
				for k in int(GR.ANCHO / sep) + 1:
					var x := x0 + k * sep
					if absf(x - hx2) < paso_min() * 0.5:
						continue
					hechas += int(b.enemiga(Vector2(x, o.y - f * sep), Vector2(0, v), forma, col, r) >= 0)
			for k in n:
				var a := PI * 0.5 + (k - n * 0.5) * 0.12
				hechas += int(b.enemiga(o, Vector2.from_angle(a) * v * 1.2, 2, _color(juego, faccion, {"c": 1}), r) >= 0)
		"retardo":
			var n := _n(juego, w, 10)
			for k in n:
				var a := TAU * k / n + randf() * 0.3
				var i := b.enemiga(o, Vector2.from_angle(a) * v * 0.6, forma, col, r)
				if i >= 0:
					b.ene.comp[i] = Balas.RETARDO
					b.ene.a1[i] = float(w.get("t", 0.9))
					b.ene.a2[i] = v * 1.4
					hechas += 1
		"relampago":
			# relámpago entre dos bocas (p. ej. los cañones del Cenit): un rayo corto horizontal
			var dx := float(w.get("dx", 120.0))
			var ry2: Dictionary = juego.rayos.nuevo(o - Vector2(dx, 0), 0.0, dx * 2.0, float(w.get("ancho", 8.0)), col, 0.5, 0.5, true)
			est["rayo"] = ry2
			hechas += 1
			var n := _n(juego, w, 6)
			for k in n:
				var p := o + Vector2(lerpf(-dx, dx, float(k) / maxf(n - 1, 1)), 0)
				hechas += int(b.enemiga(p, Vector2(0, v), 1, col, r) >= 0)
		"cortina":
			var n := int(w.get("rayos", 3))
			# rayos verticales separados al menos 1.3 pasos entre sí: siempre queda por dónde ir
			var xs: Array = [clampf(obj.x, 30, GR.ANCHO - 30)]
			var intentos := 0
			while xs.size() < n + 1 and intentos < 40:
				intentos += 1
				var x := randf_range(40, GR.ANCHO - 40)
				var lejos := true
				for x2 in xs:
					if absf(x - float(x2)) < paso_min() * 1.3:
						lejos = false
				if lejos:
					xs.append(x)
			for x in xs:
				juego.rayos.nuevo(Vector2(x, 0), PI * 0.5, GR.ALTO + 50.0, float(w.get("ancho", 12.0)), col, float(w.get("aviso", 1.1)), float(w.get("dur", 0.8)), true)
				hechas += 1
			var m := _n(juego, w, 10)
			for k in m:
				hechas += int(b.enemiga(o, Vector2.from_angle(PI * 0.5 + (k - m * 0.5) * 0.15) * v, forma, col, r) >= 0)
		_:
			push_warning("Patrón desconocido: %s" % w["p"])
	if not juego.curvas:
		for i in range(n_antes, b.ene.n):
			b.ene.comp[i] = 0
			b.ene.giro[i] = 0.0
			b.ene.acc[i] = 0.0
	if hechas > 0 and juego.has_method("sonar_disparo_enemigo"):
		juego.sonar_disparo_enemigo(faccion)
	return hechas
