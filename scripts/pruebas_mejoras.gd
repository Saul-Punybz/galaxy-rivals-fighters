class_name PruebasMejoras
extends RefCounted
## Comprobaciones de figuras, rango, escudos y armas imperiales. `t` es la batería (t.ok, t._juego, t._fin).


static func correr(t: Pruebas) -> void:
	var j := t._juego(["osario"])
	var p: Jugador = j.jugadores[0]
	for tipo in ["arma", "apoyo", "escudo"]:
		p.subir_mejora(tipo)
	t.ok("con 3 figuras distintas el rango no sube", p.rango == 0 and p.colores.size() == 3)
	p.subir_mejora("bomba")
	t.ok("al juntar las 4 figuras sube el rango y empieza otra vuelta", p.rango == 1 and p.colores.is_empty())
	t._fin(j)
	_figuras(t)
	_fusion(t)
	_escudos(t)
	_apoyo(t)
	_armas_imperiales(t)


## La ficha solo ofrece las figuras que faltan; con una sola que falte, no cambia
static func _figuras(t: Pruebas) -> void:
	var j := t._juego(["heraldo"])
	var p: Jugador = j.jugadores[0]
	p.colores = {"arma": true, "apoyo": true}
	j._soltar("mejora", Vector2(200, 100), "arma")
	var vistas := {}
	for k in 60 * 7:
		j._paso_items(GR.PASO)
		if not j.items.is_empty():
			vistas[j.items[0]["sub"]] = true
	t.ok("la ficha solo ofrece las figuras que faltan (escudo, bomba)", vistas.keys().size() == 2 and vistas.has("escudo") and vistas.has("bomba"), str(vistas.keys()))
	j.items.clear()
	p.colores["escudo"] = true
	j._soltar("mejora", Vector2(200, 100), "arma")
	vistas.clear()
	for k in 60 * 5:
		j._paso_items(GR.PASO)
		if not j.items.is_empty():
			vistas[j.items[0]["sub"]] = true
	t.ok("si falta una sola figura, la ficha se queda en ella", vistas.keys() == ["bomba"], str(vistas.keys()))
	var todas := true
	for k in 40:
		if not (j._mejora_al_azar() == "bomba"):
			todas = false
	t.ok("las fichas nuevas salen con una figura que falta", todas)
	t._fin(j)


## Al completar: ~0.6 s de fusión sin parar el juego; la onda borra las balas cercanas, no las lejanas
static func _fusion(t: Pruebas) -> void:
	var j := t._juego(["catedral"])
	var p: Jugador = j.jugadores[0]
	p.pos = Vector2(300, 700)
	j.balas.vaciar()
	j.balas.enemiga(p.pos + Vector2(0, -120), Vector2.ZERO, 0, Color.WHITE, 5.0)
	j.balas.enemiga(p.pos + Vector2(0, -450), Vector2.ZERO, 0, Color.WHITE, 5.0)
	for tipo in Jugador.MEJORAS:
		p.subir_mejora(tipo)
	t.ok("al completar empieza la fusión", p._fusion >= 0.0 and p.rango == 1)
	var t0 := j.t_total
	var dur := 0.0
	while p._fusion >= 0.0 and dur < 2.0:
		p.paso(GR.PASO, {})
		j.t_total += GR.PASO
		dur += GR.PASO
	t.ok("la fusión dura ~0.6 s y el juego sigue", absf(dur - Jugador.FUSION_T) < 0.05 and j.t_total > t0, "%.2f s" % dur)
	t.ok("la onda de gas borra las balas cercanas y deja las lejanas", j.balas.ene.n == 1, "quedan %d" % j.balas.ene.n)
	t._fin(j)


static func _escudos(t: Pruebas) -> void:
	for nave in Jugador.NAVES:
		var j := t._juego([nave])
		var p: Jugador = j.jugadores[0]
		t.ok("%s: empieza con 1 carga de escudo" % nave, p.cargas() == 1 and p.escudo_max() == 1, "%d/%d" % [p.cargas(), p.escudo_max()])
		t._fin(j)
	var j2 := t._juego(["catedral"])
	var q: Jugador = j2.jugadores[0]
	q.invul = 0.0
	t.ok("el escudo absorbe un golpe", q.golpear(20.0) == "escudo" and q.cargas() == 0)
	var tt := 0.0
	while tt < 40.0:
		q.paso(GR.PASO, {})
		tt += GR.PASO
	t.ok("sin la mejora ESCUDO no se recarga solo (40 s)", q.escudo == 0)
	q.subir_mejora("escudo")
	t.ok("la mejora ESCUDO da una carga", q.escudo == 1 and q.escudo_max() == 2)
	q.invul = 0.0
	q.golpear(20.0)
	tt = 0.0
	while q.escudo < 1 and tt < 60.0:
		q.paso(GR.PASO, {})
		tt += GR.PASO
	t.ok("con ESCUDO 1 la carga vuelve en ~24 s", absf(tt - 24.0) < 0.5, "%.1f s" % tt)
	# un golpe a mitad de la recarga la reinicia
	q.invul = 0.0
	q.golpear(20.0)
	tt = 0.0
	var golpeado := false
	while q.escudo < 1 and tt < 80.0:
		q.paso(GR.PASO, {})
		tt += GR.PASO
		if not golpeado and tt >= 15.0:
			golpeado = true
			q.invul = 0.0
			q.golpear(10.0)
	t.ok("un golpe reinicia la recarga del escudo", absf(tt - (15.0 + 24.0)) < 0.6, "%.1f s" % tt)
	for k in 6:
		q.subir_mejora("escudo")
	q.savia_escudo = 0
	q.escudo = q.escudo_max()
	t.ok("con ESCUDO 4 el tope es 3 cargas y recarga en 18 s", q.escudo_max() == 3 and q.recarga_escudo() == 18.0)
	t._fin(j2)
	# Tronco: la savia no pasa del tope
	var j3 := t._juego(["tronco"])
	var r: Jugador = j3.jugadores[0]
	for k in 4:
		r.subir_mejora("escudo")
	r.escudo = 3
	r.savia = 0.99
	for k in 60:
		r.paso(GR.PASO, {})
	t.ok("la savia no pasa del tope de 3 cargas", r.cargas() == 3, str(r.cargas()))
	t._fin(j3)
	# ASISTIDO sigue siendo generoso
	var ja := t._juego(["heraldo"], 1, "asistido")
	var a: Jugador = ja.jugadores[0]
	a.furia = 0.0
	a.invul = 0.0
	a.golpear(20.0)
	t.ok("ASISTIDO: 0.8 s de invulnerabilidad tras un golpe", absf(a.invul - 0.8) < 0.01)
	tt = 0.0
	while a.escudo < 1 and tt < 60.0:
		a.furia = 0.0
		a.paso(GR.PASO, {})
		tt += GR.PASO
	t.ok("ASISTIDO: el escudo vuelve aun sin la mejora (~20 s)", absf(tt - 20.0) < 0.5, "%.1f s" % tt)
	t._fin(ja)


## APOYO absorbe como mucho un golpe cada 12 s
static func _apoyo(t: Pruebas) -> void:
	var j := t._juego(["heraldo"])
	var p: Jugador = j.jugadores[0]
	for k in 3:
		p.subir_mejora("apoyo")
	p.escudo = 0
	p.invul = 0.0
	var r1 := p.golpear(20.0)
	p.invul = 0.0
	var r2 := p.golpear(20.0)
	t.ok("APOYO absorbe un golpe y el siguiente llega al casco", r1 == "apoyo" and r2 == "casco", "%s %s" % [r1, r2])
	var tt := 0.0
	while tt < Jugador.APOYO_CD:
		p.paso(GR.PASO, {})
		tt += GR.PASO
	p.escudo = 0
	p.invul = 0.0
	t.ok("pasados 12 s APOYO vuelve a absorber", p.golpear(20.0) == "apoyo")
	t._fin(j)


## Daño por segundo de Heraldo y Catedral por rango (ARMA 0) contra 3 blancos quietos: sube en
## cada rango y en el rango 4 pega bastante más que en el 0
static func _armas_imperiales(t: Pruebas) -> void:
	for nave in ["heraldo", "catedral"]:
		var dps: Array = []
		var rayos_max: Array = []
		for R in Jugador.RANGO_MAX + 1:
			var m := _medir(t, nave, R)
			dps.append(m[0])
			rayos_max.append(m[1])
		var sube := true
		for R in range(1, dps.size()):
			if float(dps[R]) <= float(dps[R - 1]):
				sube = false
		print("      DPS %s por rango 0..4: %s  (rayos a la vez: %s)" % [nave, ", ".join(dps.map(func(x) -> String: return "%.0f" % x)), str(rayos_max)])
		t.ok("%s: cada rango pega más" % nave, sube)
		t.ok("%s: en rango 4 pega al menos 1.5 veces lo del rango 0" % nave, float(dps[4]) >= 1.5 * float(dps[0]), "%.0f / %.0f" % [dps[4], dps[0]])
		t.ok("%s: el rango cambia lo que se ve (más rayos o haces)" % nave, int(rayos_max[4]) > int(rayos_max[0]) or nave == "heraldo" and int(rayos_max[4]) >= 1)


static func _medir(t: Pruebas, nave: String, R: int) -> Array:
	var j := t._juego([nave])
	j.invencible = true
	var p: Jugador = j.jugadores[0]
	p.rango = R
	p.pos = Vector2(GR.ANCHO * 0.5, 720)
	var blancos: Array = []
	for dx in [0.0, -130.0, 130.0]:
		var e := Enemigo.crear(j, "imperio_remolcador", Vector2(p.pos.x + dx, 330.0 + absf(dx) * 0.3), {"tipo": "fijo"})
		e.entro = true
		e.armas = []
		e.hp = 1.0e9
		e.hpmax = 1.0e9
		j._agregar(e)
		blancos.append(e)
	var dur := 6.4
	var tt := 0.0
	var rmax := 0
	while tt < dur:
		# la Catedral carga 1.6 s y suelta (como el bot); el Heraldo mantiene el fuego
		var fuego := true if nave == "heraldo" else fmod(tt, 2.0) < 1.6
		p.paso(GR.PASO, {"disparo": fuego})
		j.rayos.paso(GR.PASO)
		j._choques(GR.PASO)
		var nr := 0
		for r in j.rayos.lista:
			if not r["enemigo"]:
				nr += 1
		rmax = maxi(rmax, nr)
		tt += GR.PASO
	var total := 0.0
	for e in blancos:
		total += e.hpmax - e.hp
	t._fin(j)
	return [total / dur, rmax]
