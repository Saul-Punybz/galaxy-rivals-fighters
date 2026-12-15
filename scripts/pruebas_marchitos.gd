class_name PruebasMarchitos
extends RefCounted
## Comprobaciones de armas de Carroñero y Osario. `t` es la batería (t.ok, t._juego, t._fin).
## Los pasos son a mano (jugador, rayos y choques) para que no entre el director del nivel ni se
## muevan los blancos.


static func correr(t: Pruebas) -> void:
	_rayo_vivo(t)
	_trenza(t)
	_rayo_pegado(t)
	_cambiar_blanco(t)
	_alcance(t)
	_rangos(t)


static func _paso(j: Juego, p: Jugador, ent: Dictionary) -> void:
	p.paso(GR.PASO, ent)
	j.rayos.paso(GR.PASO)
	j._choques(GR.PASO)


static func _blanco(j: Juego, q: Vector2, clave := "imperio_bateria") -> Enemigo:
	var e := Enemigo.crear(j, clave, q, {"tipo": "baja", "v": 0.0})
	e.hpmax = 1e8
	e.hp = 1e8
	j._agregar(e)
	return e


static func _fuego(foco := false, mv := Vector2.ZERO) -> Dictionary:
	return {"mover": mv, "disparo": true, "foco": foco}


## El rayo de Osario no se apaga ni se recrea al moverse ni al cambiar entre normal y Shift, y llega
## al borde de arriba.
static func _rayo_vivo(t: Pruebas) -> void:
	var j := t._juego(["osario"])
	var p: Jugador = j.jugadores[0]
	j.enemigos.clear()
	p.pos = Vector2(GR.ANCHO * 0.5, GR.ALTO - 56.0)
	_paso(j, p, _fuego())
	var r0: Dictionary = p._rayo_foco
	var siempre := not r0.is_empty()
	var arriba := true
	var n := int(5.0 / GR.PASO)
	for k in n:
		var tt := k * GR.PASO
		var mv := Vector2(sin(tt * 3.0), cos(tt * 2.3) * 0.6)
		_paso(j, p, _fuego(fmod(tt, 1.4) < 0.7, mv))
		var r: Dictionary = p._rayo_foco
		if not is_same(r, r0) or not r["vivo"] or not j.rayos.lista.has(r) or not j.rayos.activo(r):
			siempre = false
		var o: Vector2 = r["o"]
		var f := Vector2.from_angle(r["ang"])
		var fin := o + f * GR.recortar(o, f, float(r["largo"]))
		if fin.y > 0.0:
			arriba = false
	t.ok("osario: el rayo sigue vivo 5 s disparando y moviéndose, con y sin Shift (sin recrearse)", siempre)
	t.ok("osario: el rayo llega al borde de arriba desde cualquier altura", arriba)
	_paso(j, p, {"mover": Vector2.ZERO, "disparo": false, "foco": false})
	t.ok("osario: al soltar el disparo el rayo se apaga", p._rayo_foco.is_empty() and not r0["vivo"])
	t._fin(j)


## Rango 3+: la trenza (dos hebras) sigue viva al moverse, llega arriba y las hebras se cruzan.
static func _trenza(t: Pruebas) -> void:
	var j := t._juego(["osario"])
	var p: Jugador = j.jugadores[0]
	j.enemigos.clear()
	p.rango = 3
	p.pos = Vector2(GR.ANCHO * 0.5, GR.ALTO - 56.0)
	_paso(j, p, _fuego())
	var t0: Array = p.trenza.duplicate()
	var igual := t0.size() == 2 * Jugador.TRENZA_TRAMOS
	var arriba := true
	var cruces := 0
	for k in int(3.0 / GR.PASO):
		_paso(j, p, _fuego(k % 60 < 30, Vector2(sin(k * 0.05), 0)))
		for i in t0.size():
			if not is_same(p.trenza[i], t0[i]) or not p.trenza[i]["vivo"]:
				igual = false
		var ult: Dictionary = p.trenza[Jugador.TRENZA_TRAMOS - 1]
		var fin: Vector2 = (ult["o"] as Vector2) + Vector2.from_angle(ult["ang"]) * float(ult["largo"])
		if fin.y > 0.0:
			arriba = false
	for i in Jugador.TRENZA_TRAMOS - 1:
		var a: Vector2 = p.trenza[i]["o"]
		var b: Vector2 = p.trenza[Jugador.TRENZA_TRAMOS + i]["o"]
		var a2: Vector2 = p.trenza[i + 1]["o"]
		var b2: Vector2 = p.trenza[Jugador.TRENZA_TRAMOS + i + 1]["o"]
		if signf(a.x - b.x) != signf(a2.x - b2.x):
			cruces += 1
	t.ok("osario rango 3: la trenza sigue viva 3 s moviéndose y llega arriba", igual and arriba)
	t.ok("osario rango 3: las dos hebras se cruzan varias veces (%d)" % cruces, cruces >= 3)
	p.rango = 2
	_paso(j, p, _fuego())
	t.ok("osario: bajo el rango 3 no hay trenza", p.trenza.is_empty())
	t._fin(j)


## Daño por ventana de tiempo sobre un blanco quieto: crece por etapas, descarga y empieza de nuevo.
static func _rayo_pegado(t: Pruebas) -> void:
	for foco in [false, true]:
		var j := t._juego(["osario"])
		var p: Jugador = j.jugadores[0]
		j.enemigos.clear()
		p.pos = Vector2(GR.ANCHO * 0.5, GR.ALTO - 80.0)
		var e := _blanco(j, p.pos + Vector2(0, -360))
		p._cd = 999.0                     # sin misiles: solo el rayo
		var hp := e.hp
		var dps: Array = []              # dps medido en cada paso
		var descargas_t: Array = []
		var antes := 0
		for k in int(4.6 / GR.PASO):
			p._cd = 999.0
			_paso(j, p, _fuego(foco))
			dps.append((hp - e.hp) / GR.PASO)
			hp = e.hp
			if p.os_descargas > antes:
				antes = p.os_descargas
				descargas_t.append(k * GR.PASO)
		var nom := "osario%s" % (" con Shift" if foco else "")
		var ciclo := p.os_ciclo()
		var ini := _media(dps, 0.05, 0.3)
		var mitad := _media(dps, ciclo * 0.5, ciclo * 0.7)
		var alto := _media(dps, ciclo * 0.8, ciclo * 0.97)
		t.ok("%s: el daño por segundo crece al seguir pegado (%.0f → %.0f → %.0f)" % [nom, ini, mitad, alto], ini < mitad and mitad < alto and alto > ini * 2.5)
		t.ok("%s: descarga al llegar al ciclo (~%.1f s) y vuelve a empezar" % [nom, ciclo],
			descargas_t.size() >= 2 and absf(float(descargas_t[0]) - ciclo) < 0.15 and absf(float(descargas_t[1]) - 2.0 * ciclo) < 0.2, str(descargas_t))
		var tras := _media(dps, float(descargas_t[0]) + 0.05, float(descargas_t[0]) + 0.3) if descargas_t.size() > 0 else -1.0
		t.ok("%s: tras la descarga el daño vuelve al del principio" % nom, absf(tras - ini) < ini * 0.15, "%.0f vs %.0f" % [tras, ini])
		var promedio := _media(dps, 0.0, ciclo * 2.0 - GR.PASO)
		t.ok("%s: el ciclo completo rinde más que el inicio (%.0f vs %.0f dps)" % [nom, promedio, ini], promedio > ini * 2.5)
		if not foco:
			var viejo := (80.0 + 20.0 * p.potencia) * j.fuerza
			t.ok("osario: el inicio pega menos que el rayo anterior (%.0f vs %.0f)" % [ini, viejo], ini < viejo)
			print("INFO  osario rango 0 ARMA 0 (NORMAL, con la fuerza del modo): inicio %.0f · máximo %.0f · promedio del ciclo %.0f dps · descarga %.0f" % [ini, alto, promedio, p.os_golpe_descarga() * j.fuerza])
		t._fin(j)


static func _media(a: Array, t0: float, t1: float) -> float:
	var i0 := clampi(int(t0 / GR.PASO), 0, a.size() - 1)
	var i1 := clampi(int(t1 / GR.PASO), i0 + 1, a.size())
	var s := 0.0
	for i in range(i0, i1):
		s += float(a[i])
	return s / float(i1 - i0)


## Cambiar de unidad reinicia; soltarla un instante (<0.25 s) no; soltarla más, sí.
static func _cambiar_blanco(t: Pruebas) -> void:
	var j := t._juego(["osario"])
	var p: Jugador = j.jugadores[0]
	j.enemigos.clear()
	var y := GR.ALTO - 80.0
	p.pos = Vector2(GR.ANCHO * 0.3, y)
	var a := _blanco(j, Vector2(GR.ANCHO * 0.3, y - 360))
	var b := _blanco(j, Vector2(GR.ANCHO * 0.7, y - 360))
	for k in int(1.2 / GR.PASO):
		_paso(j, p, _fuego())
	var subio := p.os_pegado > 1.0 and p.os_etapa() >= 2
	p.pos.x = GR.ANCHO * 0.7
	for k in 3:
		_paso(j, p, _fuego())
	t.ok("osario: cambiar de unidad reinicia la carga", subio and p.os_pegado < 0.1 and p.os_etapa() == 0 and p._os_blanco == b, "%.2f s" % p.os_pegado)
	for k in int(1.0 / GR.PASO):
		_paso(j, p, _fuego())
	var antes := p.os_pegado
	p.pos.x = GR.ANCHO * 0.5                  # al vacío 0.1 s y de vuelta
	for k in 6:
		_paso(j, p, _fuego())
	p.pos.x = GR.ANCHO * 0.7
	for k in 2:
		_paso(j, p, _fuego())
	t.ok("osario: soltar la unidad menos de 0.25 s no reinicia", p.os_pegado >= antes and p._os_blanco == b, "%.2f → %.2f" % [antes, p.os_pegado])
	p.pos.x = GR.ANCHO * 0.5
	for k in int(0.4 / GR.PASO):
		_paso(j, p, _fuego())
	p.pos.x = GR.ANCHO * 0.7
	for k in 3:
		_paso(j, p, _fuego())
	t.ok("osario: soltarla más de 0.25 s reinicia", p.os_pegado < 0.1, "%.2f" % p.os_pegado)
	a = a
	t._fin(j)


## Todas las balas y misiles de las dos naves recorren al menos el alto del campo desde abajo:
## ninguna caduca en pantalla y la que más sube sale por arriba.
static func _alcance(t: Pruebas) -> void:
	var nada := func(_q: Vector2) -> Vector2: return Vector2.INF
	var no_pega := func(_q: Vector2, _r: float, _d: float, _o: int, _c: float, _col: Color) -> bool: return false
	for nave in ["osario", "carronero"]:
		for rango in [0, 4]:
			for foco in [false, true]:
				var j := t._juego([nave])
				var p: Jugador = j.jugadores[0]
				j.enemigos.clear()
				j.balas.vaciar()
				p.rango = rango
				p.mejoras["arma"] = 4 if rango == 4 else 0
				p.pos = Vector2(GR.ANCHO * 0.5, GR.ALTO - 56.0)
				var b: Balas.Pool = j.balas.jug
				var caducan := 0
				var arriba := INF
				var total := 0
				var huesos := 0
				for k in int(3.0 / GR.PASO):
					if k < int(1.0 / GR.PASO):
						var n0 := b.n
						p.paso(GR.PASO, _fuego(foco))
						p.pos = Vector2(GR.ANCHO * 0.5, GR.ALTO - 56.0)
						total += b.n - n0
					for i in b.n:
						arriba = minf(arriba, b.pos[i].y)
						if b.forma[i] == Balas.HUESO:
							huesos += 1
						var q := b.pos[i]
						if b.edad[i] + GR.PASO > b.vida[i] and q.y > -40.0 and q.x > -30.0 and q.x < GR.ANCHO + 30.0:
							caducan += 1
					j.balas.paso_jugador(GR.PASO, nada, no_pega)
				var nom := "%s rango %d%s" % [nave, rango, " con Shift" if foco else ""]
				t.ok("%s: ninguna bala caduca en pantalla y llegan arriba (%d disparadas)" % [nom, total], total > 0 and caducan == 0 and arriba < -40.0, "caducan %d · más alta %.0f" % [caducan, arriba])
				if nave == "osario":
					t.ok("%s: dispara misiles de hueso" % nom, huesos > 0)
				t._fin(j)


## Cada rango hace más daño que el anterior (mismo escenario, misma semilla).
static func _rangos(t: Pruebas) -> void:
	for nave in ["osario", "carronero"]:
		var previo := -1.0
		var bien := true
		var linea := ""
		for rango in 5:
			seed(4242)
			var j := t._juego([nave])
			var p: Jugador = j.jugadores[0]
			j.enemigos.clear()
			p.rango = rango
			p.pos = Vector2(GR.ANCHO * 0.5, GR.ALTO - 80.0)
			var bl: Array = []
			for q in [Vector2(0.5, 0.42), Vector2(0.36, 0.3), Vector2(0.64, 0.3), Vector2(0.5, 0.18)]:
				bl.append(_blanco(j, Vector2(GR.ANCHO * q.x, GR.ALTO * q.y)))
			for k in int(6.6 / GR.PASO):
				_paso(j, p, _fuego())
			var d := 0.0
			for e in bl:
				d += 1e8 - (e as Enemigo).hp
			linea += " %d:%.0f" % [rango, d / 6.6]
			if d <= previo:
				bien = false
			previo = d
			t._fin(j)
		t.ok("%s: cada rango hace más daño que el anterior (dps%s)" % [nave, linea], bien)
