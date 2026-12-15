class_name PruebasBrotes
extends RefCounted
## Comprobaciones de armas de Semilla y Gran Tronco. `t` es la batería (t.ok, t._juego, t._fin).
##
## Rayos de savia: cantidad y ancho por nave y rango, que duren mientras se dispara y se mueve,
## que lleguen al borde de arriba, que se apaguen al soltar o al perder una vida, que cada rango
## pegue más y que en rango 0 el daño no pase de +25 % sobre el arma de antes.

## Ancho de choque de los rayos de antes (Semilla con foco: 3 · 2,2; Gran Tronco: 3)
const ANCHO_ANTES := {"semilla": 6.6, "tronco": 3.0}

## Daño por segundo del arma de antes (rango 0, NORMAL, 10 s; ver `dps`), medido con el código
## del commit "Base del rango". Clave: nave/foco/arma → [uno, fila].
const DPS_ANTES := {
	"semilla/0/0": [30.1, 89.8], "semilla/0/4": [112.0, 279.2],
	"semilla/1/0": [227.1, 228.9], "semilla/1/4": [523.3, 519.8],
	"tronco/0/0": [62.4, 211.3], "tronco/0/4": [105.3, 347.6],
	"tronco/1/0": [184.2, 178.5], "tronco/1/4": [306.5, 286.5],
}


static func correr(t: Pruebas) -> void:
	for nave in ["semilla", "tronco"]:
		_prueba_cantidad_y_ancho(t, nave)
		_prueba_sostenidos(t, nave)
		_prueba_se_apagan(t, nave)
		_prueba_ramas_y_flor(t, nave)
		_prueba_dano(t, nave)


static func _savia(j: Juego) -> Array:
	return j.rayos.lista.filter(func(r) -> bool: return r["vivo"] and String(r.get("estilo", "")) == "savia" and not r["enemigo"])


## Rayos de savia que salen de la nave (sin las ramas)
static func _principales(p: Jugador) -> Array:
	return p._savia.filter(func(r) -> bool: return r["vivo"])


static func _disparar(j: Juego, segs: float) -> void:
	for k in int(segs / GR.PASO):
		j.paso(GR.PASO)


static func _prueba_cantidad_y_ancho(t: Pruebas, nave: String) -> void:
	var n0 := 2 if nave == "semilla" else 3
	var w_antes: float = ANCHO_ANTES[nave]
	var anchos: Array = []
	for rg in [0, 1, 2, 3, 4]:
		var j := _vitrina(t, nave, rg, 0, false)
		var p: Jugador = j.jugadores[0]
		_disparar(j, 0.5)
		var rs := _principales(p)
		var esperado := n0 + (2 if rg >= 1 else 0)
		var w_min := 999.0
		var w_max := 0.0
		for r in rs:
			w_min = minf(w_min, float(r["ancho"]))
			w_max = maxf(w_max, float(r["ancho"]))
		anchos.append(w_max)
		t.ok("%s rango %d: %d rayos de savia sin foco" % [nave, rg, esperado], rs.size() == esperado, "hay %d" % rs.size())
		if rg == 0:
			t.ok("%s: rayos principales ≥3× más anchos que antes" % nave, w_min >= w_antes * 3.0 - 0.01, "mín %.1f (antes %.1f)" % [w_min, w_antes])
		t._fin(j)
	t.ok("%s: rango 3 ensancha los rayos" % nave, float(anchos[3]) > float(anchos[2]), "%.1f → %.1f" % [anchos[2], anchos[3]])
	# con foco: Semilla junta sus dos rayos en uno más ancho; Gran Tronco converge en un punto
	var jf := _vitrina(t, nave, 0, 0, true)
	var pf: Jugador = jf.jugadores[0]
	_disparar(jf, 0.6)
	var rf := _principales(pf)
	if nave == "semilla":
		t.ok("Semilla con foco: los dos rayos se juntan en uno", rf.size() == 1, "hay %d" % rf.size())
		t.ok("Semilla con foco: el rayo junto es ~4× el de antes", rf.size() == 1 and float(rf[0]["ancho"]) >= w_antes * 3.5)
	else:
		var punto := pf.pos + Vector2(0, -240)
		var cerca := rf.size() == 3 and rf.all(func(r) -> bool: return Rayos.distancia(r, punto) < 4.0)
		t.ok("Gran Tronco con foco: los 3 rayos convergen en un punto", cerca)
	t._fin(jf)


static func _prueba_sostenidos(t: Pruebas, nave: String) -> void:
	var j := _vitrina(t, nave, 1, 2, false, true)
	var p: Jugador = j.jugadores[0]
	_disparar(j, 0.3)
	var antes := _principales(p).duplicate()
	var x0 := p.pos.x
	var lejos := true
	var cerca := true
	var max_dx := 0.0
	for k in int(5.0 / GR.PASO):
		j.paso(GR.PASO)
		max_dx = maxf(max_dx, absf(p.pos.x - x0))
		for r in _principales(p):
			if (r["o"] as Vector2).distance_to(p.pos) > 70.0:
				cerca = false
			var fin: Vector2 = (r["o"] as Vector2) + Vector2.from_angle(r["ang"]) * float(r["largo"])
			if fin.y > 0.0:
				lejos = false
	var despues := _principales(p)
	var mismos := despues.size() == antes.size() and antes.all(func(r) -> bool: return r["vivo"] and despues.has(r))
	t.ok("%s: los rayos siguen vivos (los mismos) tras 5 s disparando y moviéndose" % nave, mismos and max_dx > 100.0, "movió %.0f px" % max_dx)
	t.ok("%s: los rayos salen de la nave mientras se mueve" % nave, cerca)
	t.ok("%s: los rayos llegan al borde superior" % nave, lejos)
	t._fin(j)


static func _prueba_se_apagan(t: Pruebas, nave: String) -> void:
	# al soltar el disparo
	var j := _vitrina(t, nave, 2, 0, false)
	var p: Jugador = j.jugadores[0]
	_disparar(j, 0.5)
	var habia := _savia(j).size()
	j.config["fuego"] = false
	_disparar(j, 0.05)
	t.ok("%s: al soltar el disparo se apagan los rayos (sin huérfanos)" % nave, habia > 0 and _savia(j).is_empty() and p._savia.is_empty() and p._savia_ramas.is_empty(),
		"antes %d · después %d" % [habia, _savia(j).size()])
	t._fin(j)
	# al perder una vida
	var j2 := _vitrina(t, nave, 2, 0, false)
	var p2: Jugador = j2.jugadores[0]
	_disparar(j2, 0.5)
	var habia2 := _savia(j2).size()
	j2.invencible = false
	p2.invul = 0.0
	p2.escudo = 0
	p2.savia_escudo = 0
	p2.casco = 1.0
	var que := p2.golpear(50.0)
	t.ok("%s: al perder una vida se apagan los rayos" % nave, habia2 > 0 and que == "vida" and _savia(j2).is_empty(), "golpe: %s · quedan %d" % [que, _savia(j2).size()])
	t._fin(j2)
	# sin vidas (fuera de la partida)
	var j3 := _vitrina(t, nave, 0, 0, false)
	var p3: Jugador = j3.jugadores[0]
	_disparar(j3, 0.5)
	p3.vivo = false
	_disparar(j3, 0.05)
	t.ok("%s: fuera de la partida no quedan rayos" % nave, _savia(j3).is_empty())
	t._fin(j3)


static func _prueba_ramas_y_flor(t: Pruebas, nave: String) -> void:
	for rg in [1, 2]:
		var j := _vitrina(t, nave, rg, 0, false)
		var p: Jugador = j.jugadores[0]
		_blancos(j, p, "fila")
		var vio := false
		for k in int(2.0 / GR.PASO):
			j.paso(GR.PASO)
			p.pos = Vector2(GR.ANCHO * 0.5, 700.0)
			if not p._savia_ramas.is_empty():
				vio = true
		if rg == 1:
			t.ok("%s rango 1: todavía sin ramas" % nave, not vio)
		else:
			t.ok("%s rango 2: los rayos se ramifican hacia otra unidad" % nave, vio)
		t._fin(j)
	# rango 4: cada pocos segundos florece un estallido de espinas en el punto de contacto
	var j4 := _vitrina(t, nave, 4, 0, false)
	var p4: Jugador = j4.jugadores[0]
	_blancos(j4, p4, "uno")
	var flores := 0
	var antes := 0.0
	for k in int(6.0 / GR.PASO):
		j4.paso(GR.PASO)
		p4.pos = Vector2(GR.ANCHO * 0.5, 700.0)
		if p4._savia_flor > antes + 1.0:
			flores += 1
		antes = p4._savia_flor
	t.ok("%s rango 4: florece cada pocos segundos (%d en 6 s)" % [nave, flores], flores >= 2 and flores <= 4)
	t._fin(j4)


static func _prueba_dano(t: Pruebas, nave: String) -> void:
	# rango 0: no más de +25 % sobre el arma de antes
	for foco in [false, true]:
		for arma in [0, 4]:
			var antes: Array = DPS_ANTES["%s/%d/%d" % [nave, 1 if foco else 0, arma]]
			var u := dps(t, nave, 0, arma, foco, "uno")
			var f := dps(t, nave, 0, arma, foco, "fila")
			print("  DPS %s foco=%s arma=%d rango 0: uno %.1f (antes %.1f) · fila %.1f (antes %.1f)" % [nave, foco, arma, u, antes[0], f, antes[1]])
			t.ok("%s foco=%s arma=%d: rango 0 ≤ +25 %% del daño de antes" % [nave, foco, arma],
				u <= float(antes[0]) * 1.25 and f <= float(antes[1]) * 1.25, "uno %.2f× · fila %.2f×" % [u / float(antes[0]), f / float(antes[1])])
	# cada rango pega más que el anterior (un blanco y una fila)
	for foco in [false, true]:
		var u_prev := -1.0
		var f_prev := -1.0
		var sube := true
		var txt := ""
		for rg in [0, 1, 2, 3, 4]:
			var u := dps(t, nave, rg, 0, foco, "uno")
			var f := dps(t, nave, rg, 0, foco, "fila")
			txt += " r%d %.0f/%.0f" % [rg, u, f]
			if u <= u_prev or f <= f_prev:
				sube = false
			u_prev = u
			f_prev = f
		print("  DPS %s foco=%s arma=0 por rango (uno/fila):%s" % [nave, foco, txt])
		t.ok("%s foco=%s: cada rango da más daño que el anterior" % [nave, foco], sube, txt)


## Daño por segundo total de la nave contra blancos que no mueren. "uno": un blanco 300 px arriba;
## "fila": cinco blancos repartidos a lo ancho (como la vitrina de armas).
static func dps(t: Pruebas, nave: String, rango: int, arma: int, foco: bool, caso: String, secs := 10.0) -> float:
	var j := _vitrina(t, nave, rango, arma, foco)
	var p: Jugador = j.jugadores[0]
	var es := _blancos(j, p, caso)
	for k in int(secs / GR.PASO):
		j.paso(GR.PASO)
		p.pos = Vector2(GR.ANCHO * 0.5, 700.0)
	var total := 0.0
	for e in es:
		total += 1e9 - e.hp
	t._fin(j)
	return total / secs


static func _blancos(j: Juego, p: Jugador, caso: String) -> Array:
	var pos: Array = []
	if caso == "uno":
		pos.append(Vector2(p.pos.x, p.pos.y - 300.0))
	else:
		for i in 5:
			pos.append(Vector2(GR.ANCHO * (0.18 + 0.16 * i), 200.0 + (i % 2) * 70.0))
	var es: Array = []
	for b in pos:
		var e := Enemigo.crear(j, "imperio_bateria", b, {"tipo": "baja", "v": 0.0})
		e.hpmax = 1e9
		e.hp = 1e9
		j._agregar(e)
		es.append(e)
	return es


## Juego sin director, con la entrada de la vitrina (dispara sin parar), invencible.
static func _vitrina(t: Pruebas, nave: String, rango: int, arma: int, foco: bool, barrer := false) -> Juego:
	var j := t._juego([nave])
	j.config["vitrina"] = "armas"
	j.config["foco"] = foco
	j.config["fuego"] = true
	j.config["barrer"] = barrer
	j.invencible = true
	var p: Jugador = j.jugadores[0]
	for k in arma:
		p.subir_mejora("arma")
	p.rango = rango
	p.pos = Vector2(GR.ANCHO * 0.5, 700.0)
	p.invul = 0.0
	return j
