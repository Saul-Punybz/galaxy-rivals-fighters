class_name PruebasReto
extends RefCounted
## Comprobaciones de dificultad, ataques y jefes. `t` es la batería (t.ok, t._juego, t._fin).


static func correr(t: Pruebas) -> void:
	_dano(t)
	_director(t)
	_arco(t)
	_embestida(t)
	_rayos(t)
	_jefe_por_fases(t)
	_salida_semillas(t)


## 3–4 errores vacían una nave ligera; 5 la pesada (sin escudo)
static func _dano(t: Pruebas) -> void:
	for par in [["heraldo", [3, 4]], ["catedral", [5, 5]]]:
		var j := t._juego([par[0]])
		var p: Jugador = j.jugadores[0]
		p.escudo = 0
		var golpes := 0
		var v0 := p.vidas
		while p.vidas == v0 and golpes < 20:
			p.invul = 0.0
			j.balas.vaciar()
			j.balas.enemiga(p.pos, Vector2(0, 10), 0, Color.WHITE, 7.5)
			j._choques(GR.PASO)
			golpes += 1
		var rango: Array = par[1]
		t.ok("%s pierde una vida con %d–%d balas (%d)" % [par[0], rango[0], rango[1], golpes], golpes >= rango[0] and golpes <= rango[1])
		t._fin(j)


## El director: nunca dos barreras vivas; las llegadas a la fila del jugador separadas
static func _director(t: Pruebas) -> void:
	var j := t._juego(["heraldo"], 3)
	j.t_total = 10.0
	t.ok("nivel 3: entra una barrera", j.pedir_ataque(10, 150.0, 0.5, 0.0, -1, "barrera", 450.0))
	j.t_total += 1.0
	t.ok("nivel 3: otra barrera no se cruza con la primera", not j.pedir_ataque(10, 150.0, 0.5, 0.0, -1, "barrera", 300.0))
	t.ok("nivel 3: un rayo tampoco", not j.pedir_ataque(0, 0.0, 0.9, 1.0, -1, "rayo", 450.0))
	t.ok("nivel 3: algo apuntado que llega después sí (se combinan)", j.pedir_ataque(4, 150.0, 0.5, 0.0, -1, "apuntado", 600.0))
	var a: Dictionary = j.ataques[0]
	var b: Dictionary = j.ataques[1]
	t.ok("las dos llegadas quedan separadas ≥ %.1f s" % j.separacion(), absf(float(a["l0"]) - float(b["l0"])) >= j.separacion() - 0.01)
	j.t_total += 0.5
	t.ok("nivel 3: como mucho 2 vivos", not j.pedir_ataque(2, 150.0, 0.5, 0.0, -1, "apuntado", 900.0))
	t._fin(j)
	var j1 := t._juego(["heraldo"], 1)
	j1.t_total = 10.0
	j1.pedir_ataque(4, 150.0, 0.5, 0.0, -1, "apuntado", 450.0)
	var l0 := float(j1.ataques[0]["l0"])
	j1.t_total = l0 + 0.01
	t.ok("nivel 1: al llegar un ataque ya se anuncia el siguiente (sin respiro vacío)", j1.pedir_ataque(4, 150.0, 0.5, 0.0, -1, "apuntado", 450.0))
	t._fin(j1)


## El anillo de los comunes es un arco corto hacia el jugador, apretado y con el hueco en él
static func _arco(t: Pruebas) -> void:
	var j := t._juego(["heraldo"], 1)
	var o := Vector2(GR.ANCHO * 0.5, 150)
	var obj := Vector2(GR.ANCHO * 0.5 + 120, 760)
	var n := Patrones.disparar_forma(j, "imperio", o, "anillo", (obj - o).normalized(), obj, {"p": "anillo", "v": 110})
	var a0 := (obj - o).angle()
	var max_desvio := 0.0
	var en_hueco := 0
	for i in j.balas.ene.n:
		max_desvio = maxf(max_desvio, absf(angle_difference(j.balas.ene.vel[i].angle(), a0)))
	# a la distancia del jugador: vecinas a menos de media nave y ninguna bala sobre él
	var d := o.distance_to(obj)
	var pos_j: Array = []
	for i in j.balas.ene.n:
		var q: Vector2 = o + j.balas.ene.vel[i].normalized() * d
		pos_j.append(q)
		if q.distance_to(obj) < Patrones.ancho_nave() * 0.9:
			en_hueco += 1
	t.ok("el arco tiene %d balas y abre menos de ±60° hacia el jugador (%.0f°)" % [n, rad_to_deg(max_desvio)], n >= 8 and max_desvio < deg_to_rad(60.0))
	t.ok("el hueco del arco está donde está el jugador", en_hueco == 0)
	var vida_ok := true
	for i in j.balas.ene.n:
		vida_ok = vida_ok and j.balas.ene.vida[i] < 6.0 and j.balas.ene.a1[i] > 0.0
	t.ok("las balas del arco se apagan tras pasar al jugador y van unidas por la banda", vida_ok)
	t._fin(j)


## Embestida: avisa al menos 0,7 s quieto marcando la línea y después cruza recto
static func _embestida(t: Pruebas) -> void:
	var j := t._juego(["heraldo"], 1)
	var p: Jugador = j.jugadores[0]
	var e := Enemigo.crear(j, "imperio_dron", Vector2(p.pos.x - 200, 200), {"tipo": "entra", "y": 200, "espera": 9.0}, false, 1.0)
	e.entro = true
	j._agregar(e)
	t.ok("los drones pueden embestir", e.puede_embestir())
	e._emb = "aviso"
	e._emb_t = Enemigo.AVISO_EMB
	e._emb_dir = (p.pos - e.pos).normalized()
	var p0 := e.pos
	var tt := 0.0
	while e._emb == "aviso" and tt < 3.0:
		e.paso(GR.PASO)
		tt += GR.PASO
	t.ok("la embestida se anuncia ≥ 0,7 s casi quieta (%.2f s, %.0f px)" % [tt, p0.distance_to(e.pos)], tt >= 0.7 and p0.distance_to(e.pos) < 25.0)
	var dir0 := e._emb_dir
	for k in 20:
		e.paso(GR.PASO)
	t.ok("y cruza en línea recta", e.vel.normalized().dot(dir0) > 0.999 and e.vel.length() > 300.0)
	t._fin(j)


## Rayos: el dueño no lo arrastra; el hilo guía de las ráfagas no daña
static func _rayos(t: Pruebas) -> void:
	var j := t._juego(["heraldo"], 1)
	var e := Enemigo.crear(j, "marchitos_dron", Vector2(300, 200), {"tipo": "seno", "v": 80, "amp": 90}, false, 1.0)
	e.entro = true
	j._agregar(e)
	var ry: Dictionary = j.rayos.nuevo(e.pos, PI * 0.5, 900.0, 14.0, Color.WHITE, 0.9, 1.0, true)
	ry["sigue"] = e
	ry["off"] = Vector2.ZERO
	e.anclar_rayo(ry)
	var p0 := e.pos
	for k in 60:
		j.paso(GR.PASO)
	t.ok("el enemigo se queda quieto mientras su rayo avisa y quema", e.pos.distance_to(p0) < 1.0, str(e.pos - p0))
	var p: Jugador = j.jugadores[0]
	j.rayos.vaciar()
	j.balas.vaciar()
	p.invul = 0.0
	p.escudo = 0
	var c0 := p.casco
	var g: Dictionary = j.rayos.nuevo(p.pos + Vector2(0, -300), PI * 0.5, 600.0, 3.0, Color.WHITE, 0.0, 0.5, true)
	g["guia"] = true
	j._choques(GR.PASO)
	t.ok("el hilo guía de la ráfaga no daña", p.casco == c0)
	t._fin(j)


## Jefes: cada fase ataca más tiempo y descansa menos
static func _jefe_por_fases(t: Pruebas) -> void:
	var j := t._juego(["heraldo"], 1)
	var e := Enemigo.crear_jefe(j, "plataforma", "marchitos", 1)
	var s0 := e.sesion_jefe()
	e.fase = 2
	t.ok("la sesión de ataque del jefe crece con la fase (%.2f → %.2f s)" % [s0, e.sesion_jefe()], e.sesion_jefe() > s0 + 0.5)
	t._fin(j)


## El nivel real con varias semillas fijas: siempre hay salida de 2 s (la batería larga con 30
## semillas por nivel es `--medir=salida`)
static func _salida_semillas(t: Pruebas) -> void:
	for num in [1, 2, 3, 4]:
		var fallas := 0
		var peor := ""
		for s in [11, 12]:
			var r := Medir.salida_nivel(t._main, t, num, "normal", s)
			if int(r[0]) > 0:
				fallas += 1
				peor = "semilla %d: %s" % [s, r[1]]
		t.ok("nivel %d real, semillas 11-12: siempre hay salida de 2 s" % num, fallas == 0, peor)
