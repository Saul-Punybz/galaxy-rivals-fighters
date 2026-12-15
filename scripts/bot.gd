class_name Bot
extends RefCounted
## Piloto automático (modo --auto y `--medir`): mira las balas cercanas, prueba nueve
## direcciones y elige la de menos peligro, con preferencia por ponerse bajo el enemigo más
## cercano y quedarse en la franja de abajo.
##
## Perfiles (`perfil`):
##   ""      según `habil`: 1 = piloto perfecto (para --invencible), menos = jugador medio
##   Los dos tardan en notar una bala recién salida (torpe 0,35 s, bueno 0,2 s).
##   "torpe" reacciona cada 0,45–0,6 s, se equivoca de dirección a menudo, no esquiva ni usa bomba
##   "bueno" reacciona cada 0,22–0,3 s, casi no se equivoca, esquiva cuando no hay salida y
##           usa la bomba si aprieta o contra el jefe
##   "atento" decide cada cuadro y sin errores, pero esquiva con el ancho VISIBLE de su nave (la
##           prueba de salida mide la nave visible: el piloto perfecto se cuela con su punto de golpe)
##   "parado" no se mueve; solo dispara (mide cuánto tarda en morir un jugador quieto)

var _t := 0.0
var _ultima := Vector2.ZERO
const DIRS := [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1),
	Vector2(0.707, 0.707), Vector2(-0.707, 0.707), Vector2(0.707, -0.707), Vector2(-0.707, -0.707)]


var habil := 1.0
var perfil := ""
var _memo := {}                   # por jugador: {cuadros, ent}
var _peligro := 0.0               # peligro de la mejor dirección en la última decisión


func decidir(juego, j: Jugador) -> Dictionary:
	if perfil == "parado":
		return {"mover": Vector2.ZERO, "disparo": true}
	if (perfil == "" and habil >= 1.0) or perfil == "atento":
		return _decidir(juego, j)
	var m: Dictionary = _memo.get(j.idx, {"cuadros": 0, "ent": {}})
	m["cuadros"] = int(m["cuadros"]) - 1
	if int(m["cuadros"]) <= 0:
		var ent := _decidir(juego, j)
		var error := (1.0 - habil) * 0.25
		var cuadros := randi_range(15, 21)          # jugador medio: 0,25–0,35 s
		match perfil:
			"torpe":
				error = 0.22
				cuadros = randi_range(27, 36)        # 0,45–0,6 s
				ent["furia"] = false
				ent.erase("esquiva")
			"bueno":
				error = 0.06
				cuadros = randi_range(13, 18)        # 0,22–0,3 s
		if randf() < error and not ent.is_empty():
			ent["mover"] = DIRS[randi() % DIRS.size()]
		m["ent"] = ent
		m["cuadros"] = cuadros
	else:
		_t += GR.PASO
		# la esquiva y la bomba son un toque, no se mantienen
		(m["ent"] as Dictionary).erase("esquiva")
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
	# un humano tarda en NOTAR una bala nueva (las recién salidas no las ve todavía)
	var nota: float = {"torpe": 0.35, "bueno": 0.2}.get(perfil, 0.0)
	for i in b.ene.n:
		var q := b.ene.pos[i]
		if b.ene.edad[i] < nota:
			continue
		if absf(q.x - p.x) < R and absf(q.y - p.y) < R:
			cerca.append([q, b.ene.vel[i], b.ene.rad[i]])
	var meta_x := GR.ANCHO * 0.5
	var obj: Vector2 = juego.enemigo_cercano(p)
	if obj.x != INF:
		meta_x = clampf(obj.x, 80.0, GR.ANCHO - 80.0)      # nunca persigue lo que ya salió por un lado
	var meta_y := 720.0
	var mejor := Vector2.ZERO
	var mejor_v := INF
	var mejor_pel := 0.0
	var foco := cerca.size() > 14
	# los perfiles humanos tratan como golpe la mitad del ancho VISIBLE de la nave
	var hb: float = j.hitbox() if (perfil == "" and habil >= 1.0) else float(j.cfg["tam"]) * 0.6 / GR.K * 0.5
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
			if r["enemigo"] and not r.get("guia", false):
				var dr := Rayos.distancia(r, pf)
				var lim := float(r["ancho"]) * 2.0 + 26.0 + (hb if perfil != "" else 0.0)
				if dr < lim:
					pel += (lim - dr) * 60.0
		for e in juego.enemigos:
			if not e.jefe and e.clase() in ["nave", "roca"]:
				var de: float = pf.distance_to(e.pos) - e.r - hb
				if de < 24.0:
					pel += 2000.0
				# embestida anunciada: apartarse de su línea
				if e.embistiendo():
					var dl: float = e.distancia_embestida(pf) - e.r - hb
					if dl < 40.0:
						pel += (40.0 - dl) * 60.0
		var riesgo := pel
		pel += absf(pf.x - meta_x) * 0.6 + absf(pf.y - meta_y) * 0.4
		pel += maxf(0.0, 480.0 - pf.y) * 8.0
		pel += maxf(0.0, 40.0 - pf.x) * 20.0 + maxf(0.0, pf.x - (GR.ANCHO - 40.0)) * 20.0
		if d == _ultima:
			pel -= 3.0
		if pel < mejor_v:
			mejor_v = pel
			mejor = d
			mejor_pel = riesgo
	_ultima = mejor
	_peligro = mejor_pel
	var disparo := true
	if j.nave == "catedral" and fmod(_t, 1.6) < 0.05:
		disparo = false
	var jefe = juego.jefe_actual
	if jefe != null and absf(jefe.pos.x - p.x) < 60.0 and cerca.size() < 10:
		foco = true
	var furia: bool = j.furia >= 100.0 and (cerca.size() > 22 or (jefe != null and jefe.invul <= 0.0))
	var ent := {"mover": mejor, "disparo": disparo, "foco": foco, "furia": furia}
	if perfil == "bueno":
		# sin salida a la vista: esquiva (atraviesa) o, con el casco bajo, bomba
		if mejor_pel > 900.0 and not OS.has_environment("GR_SIN_ESQUIVA"):
			ent["esquiva"] = true
			if j.furia >= 100.0 and j.casco < j.casco_max * 0.5:
				ent["furia"] = true
	return ent
