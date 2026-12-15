class_name Bot
extends RefCounted
## Piloto automático (modo --auto): esquiva razonable y dispara. Mira las balas cercanas, prueba
## nueve direcciones y elige la de menos peligro, con preferencia por ponerse bajo el enemigo más
## cercano y quedarse en la franja de abajo. Usa la furia con la barra llena cuando aprieta.

var _t := 0.0
var _ultima := Vector2.ZERO
const DIRS := [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1),
	Vector2(0.707, 0.707), Vector2(-0.707, 0.707), Vector2(0.707, -0.707), Vector2(-0.707, -0.707)]


## habil: 1 = piloto perfecto (para --invencible). Menos de 1 = jugador de habilidad media:
## reacciona con retardo (decide cada pocos cuadros y mantiene la decisión) y a veces se equivoca.
var habil := 1.0
var _memo := {}                   # por jugador: {cuadros, ent}


func decidir(juego, j: Jugador) -> Dictionary:
	if habil >= 1.0:
		return _decidir(juego, j)
	var m: Dictionary = _memo.get(j.idx, {"cuadros": 0, "ent": {}})
	m["cuadros"] = int(m["cuadros"]) - 1
	if int(m["cuadros"]) <= 0:
		var ent := _decidir(juego, j)
		if randf() < (1.0 - habil) * 0.25 and not ent.is_empty():
			ent["mover"] = DIRS[randi() % DIRS.size()]
		m["ent"] = ent
		# jugador humano medio: reacciona con 0,25–0,35 s de retardo
		m["cuadros"] = randi_range(15, 21) if habil < 1.0 else 1
	else:
		_t += GR.PASO
	_memo[j.idx] = m
	return m["ent"]


func _decidir(juego, j: Jugador) -> Dictionary:
	_t += GR.PASO
	if not j.vivo:
		return {}
	var b: Balas = juego.balas
	var p := j.pos
	var cerca: Array = []
	var R := 220.0
	for i in b.ene.n:
		var q := b.ene.pos[i]
		if absf(q.x - p.x) < R and absf(q.y - p.y) < R:
			cerca.append([q, b.ene.vel[i], b.ene.rad[i]])
	var meta_x := GR.ANCHO * 0.5
	var obj: Vector2 = juego.enemigo_cercano(p)
	if obj.x != INF:
		meta_x = obj.x
	var meta_y := 720.0
	# como un jugador: va por la ficha de mejora que ya bajó a su franja
	var fd := INF
	for it in juego.items:
		if it["tipo"] == "mejora" and not it.get("flota", false):
			var ip: Vector2 = it["pos"]
			if ip.y > 400.0 and ip.distance_to(p) < fd:
				fd = ip.distance_to(p)
				meta_x = ip.x
				meta_y = clampf(ip.y + 10.0, 500.0, 760.0)
	var mejor := Vector2.ZERO
	var mejor_v := INF
	var foco := cerca.size() > 14
	# el bot medio trata como golpe la mitad del ancho VISIBLE de la nave (como un humano)
	var hb: float = j.hitbox() if habil >= 1.0 else float(j.cfg["tam"]) * 0.6 / GR.K * 0.5
	var vel := float(j.cfg["foco"] if foco else j.cfg["vel"])
	for d in DIRS:
		var pf: Vector2 = p + d * vel * 0.14
		pf.x = clampf(pf.x, 14, GR.ANCHO - 14)
		pf.y = clampf(pf.y, 40, GR.ALTO - 18)
		var pel := 0.0
		for c in cerca:
			for tt in [0.07, 0.14, 0.24]:
				var qf: Vector2 = c[0] + c[1] * tt
				var dd: float = (p + d * vel * tt).distance_to(qf) - float(c[2]) - hb
				if dd < 30.0:
					pel += (30.0 - dd) * (30.0 - dd) * (2.0 if dd < 6.0 else 1.0)
		for r in juego.rayos.lista:
			if r["enemigo"]:
				var dr := Rayos.distancia(r, pf)
				var lim := float(r["ancho"]) * 2.0 + 26.0
				if dr < lim:
					pel += (lim - dr) * 60.0
		for e in juego.enemigos:
			if not e.jefe and e.clase() == "nave" and pf.distance_to(e.pos) < e.r + 24.0:
				pel += 2000.0
		pel += absf(pf.x - meta_x) * 0.6 + absf(pf.y - meta_y) * 0.4
		pel += maxf(0.0, 480.0 - pf.y) * 8.0
		pel += maxf(0.0, 40.0 - pf.x) * 20.0 + maxf(0.0, pf.x - (GR.ANCHO - 40.0)) * 20.0
		if d == _ultima:
			pel -= 3.0
		if pel < mejor_v:
			mejor_v = pel
			mejor = d
	_ultima = mejor
	var disparo := true
	if j.nave == "catedral" and fmod(_t, 1.6) < 0.05:
		disparo = false
	var jefe = juego.jefe_actual
	if jefe != null and absf(jefe.pos.x - p.x) < 60.0 and cerca.size() < 10:
		foco = true
	var furia: bool = j.furia >= 100.0 and (cerca.size() > 22 or (jefe != null and jefe.invul <= 0.0))
	return {"mover": mejor, "disparo": disparo, "foco": foco, "furia": furia}
