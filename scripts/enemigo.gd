class_name Enemigo
extends RefCounted
## Enemigo, edificio o jefe. Lógica en 2D (campo de 630 x 840) y un nodo 3D con su modelo.
## Los jefes tienen fases (vida y tiempo por fase, cancelación de balas al cambiar) y piezas
## destruibles con sus propias armas (baterías, torretas, monolitos, cristales).

const SCROLL := 42.0               # px/s que baja el fondo (lo fijo baja con él)

var juego
var clave := ""
var info: Dictionary
var fac := "imperio"
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var hp := 10.0
var hpmax := 10.0
var r := 14.0
var pts := 100
var elite := false
var armas: Array = []              # {w, cd, est, retardo}
var mov: Dictionary = {}
var t := 0.0
var muerto := false
var fuera := false                 # salió de la pantalla (sin puntos)
var entro := false
var nodo: Node3D
var modelo: Node3D
var _flash := 0.0
var _overlay: StandardMaterial3D
var _ultimo_dano := -10.0
var corr: Array = []               # cargas de corrosión {t, dps, dueno}
var reanimable := true

# jefe
var jefe := false
var inter := false
var datos_jefe: Dictionary = {}
var fases: Array = []
var fase := 0
var fase_t := 0.0
var fase_hp := 0.0
var fase_hpmax := 0.0
var piezas: Array = []             # {off, hp, hpmax, r, armas, nodo, viva}
var invul := 0.0
var muriendo := -1.0
var nombre := ""
var _y_meta := 160.0
var _x0 := 315.0
var _giro_piezas := 0.0
var _mats_disolver: Array = []


static func crear(j, clave_: String, p: Vector2, mov_: Dictionary, elite_ := false, k_hp := 1.0) -> Enemigo:
	var e := Enemigo.new()
	e.juego = j
	e.clave = clave_
	e.info = Catalogo.ENEMIGOS[clave_]
	e.fac = e.info["fac"]
	e.pos = p
	e.mov = mov_
	e.elite = elite_
	e.hpmax = float(e.info["hp"]) * k_hp * (2.6 if elite_ else 1.0)
	e.hp = e.hpmax
	e.r = float(e.info["r"])
	e.pts = int(e.info["pts"]) * (3 if elite_ else 1)
	for w in e.info["armas"]:
		e.armas.append({"w": w, "cd": float(w["cd"]) * randf_range(0.2, 0.6) + 0.25, "est": {}})
	e._x0 = p.x
	return e


static func crear_jefe(j, clave_: String, fac_: String, acto: int) -> Enemigo:
	var e := Enemigo.new()
	e.juego = j
	e.jefe = true
	e.clave = clave_
	e.datos_jefe = Catalogo.jefe(clave_, fac_, acto)
	var d := e.datos_jefe
	e.inter = d.get("inter", false)
	e.fac = d["fac"]
	e.nombre = d["nombre"]
	e.r = float(d["r"])
	e.pts = int(d["pts"])
	e.fases = d["fases"]
	e._y_meta = float(d["y"])
	e.pos = Vector2(GR.ANCHO * 0.5, -float(d["tam"]) * 12.0 - 40.0)
	e._x0 = GR.ANCHO * 0.5
	e.reanimable = false
	e.invul = 99.0
	e._giro_piezas = float(d.get("giro_piezas", 0.0))
	for p in d.get("piezas", []):
		var pd: Dictionary = p
		var arms: Array = []
		for w in pd["armas"]:
			arms.append({"w": w, "cd": float(w["cd"]) * randf_range(0.5, 1.0) + 1.0, "est": {}})
		e.piezas.append({"off": pd["off"], "off0": pd["off"], "hp": float(pd["hp"]), "hpmax": float(pd["hp"]), "r": float(pd["r"]),
			"armas": arms, "nodo": null, "viva": true, "modelo": pd["modelo"], "tam": float(pd["tam"]), "flash": 0.0})
	e._empezar_fase(0)
	e.hpmax = 0.0
	for f in e.fases:
		e.hpmax += float(f["hp"])
	e.hp = e.hpmax
	return e


func _empezar_fase(i: int) -> void:
	fase = i
	fase_t = 0.0
	fase_hpmax = float(fases[i]["hp"])
	fase_hp = fase_hpmax
	armas.clear()
	for w in fases[i]["armas"]:
		armas.append({"w": w, "cd": float(w["cd"]) * 0.5 + 1.2, "est": {}})


func tiempo_fase() -> float:
	return float(fases[fase]["t"]) if jefe else 0.0


# ================================================================ visual

func crear_nodo(padre: Node3D) -> void:
	nodo = Node3D.new()
	padre.add_child(nodo)
	var mk: String = datos_jefe.get("modelo", "") if jefe else String(info["modelo"])
	var tam: float = float(datos_jefe.get("tam", 10.0)) if jefe else float(info["tam"])
	if jefe and not Modelos.existe(mk) and datos_jefe.has("alt"):
		mk = datos_jefe["alt"]
	modelo = Modelos.instancia(mk, tam)
	modelo.rotation_degrees.y = 180.0          # los enemigos miran hacia abajo
	nodo.add_child(modelo)
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.albedo_color = Color(1, 1, 1, 0)
	for m in Modelos.mallas(modelo):
		(m as MeshInstance3D).material_overlay = _overlay
	if elite:
		_marca_elite()
	for p in piezas:
		var pk: String = p["modelo"]
		if pk == "":
			pk = "monolito" if fac == "custodios" else "cristal"
		var pt: float = p["tam"] if float(p["tam"]) > 0.0 else (3.0 if pk == "monolito" else 2.6)
		var pn := Modelos.instancia(pk, pt)
		pn.rotation_degrees.y = 180.0
		nodo.get_parent().add_child(pn)
		p["nodo"] = pn
		var ov := StandardMaterial3D.new()
		ov.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ov.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ov.albedo_color = Color(1, 1, 1, 0)
		for m in Modelos.mallas(pn):
			(m as MeshInstance3D).material_overlay = ov
		p["ov"] = ov
	actualizar_nodo()


func _marca_elite() -> void:
	# élite: halo de gas de su color bajo la nave y un rombo encendido encima (es lo que suelta el injerto)
	var c: Color = Jugador.INJERTO_COLOR[tipo_injerto()]
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	halo.mesh = q
	var hm := ShaderMaterial.new()
	hm.shader = load("res://shaders/gas_luz.gdshader")
	halo.material_override = hm
	halo.set_instance_shader_parameter("tinte", c)
	halo.set_instance_shader_parameter("estado", Vector4(0.15, randf(), 1, 0.32))
	halo.scale = Vector3.ONE * r * 1.6 * GR.K
	halo.position = Vector3(0, -0.5, 0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(halo)
	var rombo := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.28
	s.height = 0.8
	s.radial_segments = 4
	s.rings = 2
	rombo.mesh = s
	rombo.material_override = Modelos._mat(c, 0.0, 1.0, 3.0)
	rombo.position = Vector3(0, 1.6, -r * GR.K * 1.1)
	rombo.name = "Rombo"
	nodo.add_child(rombo)


func tipo_injerto() -> String:
	match fac:
		"imperio": return "solar"
		"marchitos": return "marchito"
		"brotes": return "brote"
		"custodios": return "jade"
	return "cristal"


func actualizar_nodo() -> void:
	if nodo == null:
		return
	nodo.position = GR.a3d(pos, 0.0)
	if not jefe and clase() == "nave":
		var inclin := clampf(vel.x / 300.0, -0.5, 0.5)
		modelo.rotation = Vector3(0, PI, -inclin)
	_overlay.albedo_color.a = clampf(_flash, 0.0, 0.3 if jefe else 0.55)
	var rombo := nodo.get_node_or_null("Rombo")
	if rombo != null:
		rombo.rotation.y = t * 3.0
	for p in piezas:
		var pn: Node3D = p["nodo"]
		if pn == null:
			continue
		pn.visible = p["viva"]
		pn.position = GR.a3d(pos + (p["off"] as Vector2), 0.3)
		(p["ov"] as StandardMaterial3D).albedo_color.a = clampf(float(p["flash"]), 0.0, 0.8)


func quitar_nodo() -> void:
	for p in piezas:
		if p["nodo"] != null and is_instance_valid(p["nodo"]):
			(p["nodo"] as Node).queue_free()
	if nodo != null and is_instance_valid(nodo):
		nodo.queue_free()


func clase() -> String:
	return String(info.get("clase", "nave")) if not jefe else "jefe"


# ================================================================ paso

func paso(dt: float) -> void:
	t += dt
	_flash = maxf(0.0, _flash - dt * 9.0)
	for p in piezas:
		p["flash"] = maxf(0.0, float(p["flash"]) - dt * 6.0)
	if jefe:
		_paso_jefe(dt)
	else:
		_mover(dt)
		if pos.y > -10.0 and pos.y < GR.ALTO * 0.72 and pos.x > -10 and pos.x < GR.ANCHO + 10:
			entro = true
			_armas(dt, armas, pos)
		if fac == "brotes" and t - _ultimo_dano > 1.5 and hp < hpmax:
			hp = minf(hpmax, hp + hpmax * 0.05 * dt)       # los Brotes se curan si no los rematas
	_paso_corrosion(dt)


func _mover(dt: float) -> void:
	var tipo: String = mov.get("tipo", "baja")
	var v := float(mov.get("v", 120.0))
	match tipo:
		"baja":
			vel = Vector2(0, v)
		"fijo":
			vel = Vector2(0, SCROLL)
		"entra":
			var ym: float = mov.get("y_real", mov.get("y", 180.0))
			if not mov.has("_fase"):
				mov["_fase"] = 0
			match int(mov["_fase"]):
				0:
					vel = Vector2(0, maxf(40.0, (ym - pos.y) * 2.2))
					if pos.y >= ym - 3.0:
						mov["_fase"] = 1
						mov["_t"] = 0.0
				1:
					vel = vel * 0.9
					mov["_t"] = float(mov["_t"]) + dt
					if float(mov["_t"]) > float(mov.get("espera", 3.0)):
						mov["_fase"] = 2
				_:
					var lado := -1.0 if pos.x < GR.ANCHO * 0.5 else 1.0
					vel = vel.lerp(Vector2(lado * v * 0.6, v), clampf(dt * 2.0, 0.0, 1.0))
		"seno":
			vel = Vector2((cos(t * float(mov.get("frec", 1.0)) * TAU) * float(mov.get("amp", 60.0)) * float(mov.get("frec", 1.0)) * TAU), v)
		"arco":
			if t < dt * 1.5:
				var lado2 := float(mov.get("lado", 1))
				vel = Vector2(-lado2 * v, v * 0.25)
			# girar el rumbo hacia abajo
			var a := vel.angle()
			var meta := PI * 0.5
			vel = Vector2.from_angle(a + clampf(angle_difference(a, meta), -1.1 * dt, 1.1 * dt)) * v
		"cruza":
			vel = Vector2(-float(mov.get("lado", 1)) * v, 0.0)
		"persigue":
			var obj: Vector2 = juego.objetivo(pos)
			vel = Vector2(clampf((obj.x - pos.x) * 1.5, -v * 0.7, v * 0.7), v * 0.8)
	pos += vel * dt
	var margen := 120.0
	if pos.y > GR.ALTO + 60.0 or (entro and (pos.x < -margen or pos.x > GR.ANCHO + margen)) or pos.y < -900.0:
		fuera = true
	if tipo == "cruza" and (pos.x < -margen * 2.5 or pos.x > GR.ANCHO + margen * 2.5):
		fuera = true


func _armas(dt: float, lista: Array, o: Vector2) -> void:
	for a in lista:
		a["cd"] = float(a["cd"]) - dt * float(juego.cad_k) * (1.3 if jefe else 1.0)
		if float(a["cd"]) > 0.0:
			continue
		var w: Dictionary = a["w"]
		a["cd"] = float(w["cd"])
		var desde: Vector2 = o + (w.get("off", Vector2.ZERO) as Vector2)
		match String(w["p"]):
			"invocar":
				juego.invocar(String(w["tipo"]), int(w.get("n", 2)), desde)
			"reanimar":
				juego.reanimar(desde, int(w.get("n", 2)))
			_:
				juego.dens_extra = 1.5 if jefe and not inter else (1.25 if jefe else 1.0)
				Patrones.disparar(juego, fac, desde, w, a["est"])
				juego.dens_extra = 1.0
				# el rayo sigue a quien lo disparó
				if a["est"].has("rayo"):
					var ry: Dictionary = a["est"]["rayo"]
					ry["sigue"] = self
					ry["off"] = desde - pos
					a["est"].erase("rayo")


func _paso_corrosion(dt: float) -> void:
	if corr.is_empty():
		return
	var i := 0
	var dano := 0.0
	var dueno := -1
	while i < corr.size():
		var c: Dictionary = corr[i]
		c["t"] = float(c["t"]) - dt
		if float(c["t"]) <= 0.0:
			corr.remove_at(i)
			continue
		dano += float(c["dps"]) * dt
		dueno = int(c["dueno"])
		i += 1
	if dano > 0.0:
		recibir(dano, pos, dueno, 0.0, false)
		if randf() < 0.08 and juego.efectos != null:
			juego.efectos.corrosion(pos + Vector2(randf_range(-r, r), randf_range(-r, r) * 0.5), r * 1.2)


func corroer(cargas: int, dps: float, dueno: int) -> void:
	for k in cargas:
		if corr.size() >= 5:
			corr[0]["t"] = 3.0
			corr.push_back(corr.pop_front())
		else:
			corr.append({"t": 3.0, "dps": dps, "dueno": dueno})


# ================================================================ jefe

func _paso_jefe(dt: float) -> void:
	if muriendo >= 0.0:
		muriendo += dt
		vel = Vector2(0, 14)
		pos += vel * dt
		if randf() < 0.35:
			var off := Vector2(randf_range(-r * 1.3, r * 1.3), randf_range(-r, r))
			juego.efectos.explosion(pos + off, randf_range(40, 90), fac, randf() < 0.3)
			Sfx.play("boom")
		var k := clampf(muriendo / 2.4, 0.0, 1.0)
		for m in _mats_disolver:
			(m as ShaderMaterial).set_shader_parameter("corte", k)
		if muriendo > 2.6:
			muerto = true
		return
	# entrada
	if invul > 50.0:
		pos.y = lerpf(pos.y, _y_meta, clampf(dt * 1.4, 0.0, 1.0))
		if absf(pos.y - _y_meta) < 6.0:
			invul = 0.6
		_mover_piezas(dt)
		return
	invul = maxf(0.0, invul - dt)
	fase_t += dt
	match String(fases[fase].get("mov", "quieto")):
		"vaiven":
			var objx := GR.ANCHO * 0.5 + sin(t * 0.35) * (GR.ANCHO * 0.22)
			vel = Vector2((objx - pos.x) * 1.5, (_y_meta + sin(t * 0.6) * 18.0 - pos.y) * 1.5)
		_:
			vel = Vector2((GR.ANCHO * 0.5 + sin(t * 0.2) * 20.0 - pos.x), (_y_meta - pos.y)) * 1.2
	pos += vel * dt
	_mover_piezas(dt)
	if invul <= 0.0:
		_armas(dt, armas, pos)
		for p in piezas:
			if p["viva"]:
				_armas(dt, p["armas"], pos + (p["off"] as Vector2))
	if fase_t >= tiempo_fase() or fase_hp <= 0.0:
		_siguiente_fase()


func _mover_piezas(dt: float) -> void:
	if _giro_piezas == 0.0:
		return
	for p in piezas:
		var o: Vector2 = p["off0"]
		var a := o.angle() + t * _giro_piezas
		var rr := Vector2(o.length(), o.length() * 0.72)
		p["off"] = Vector2(cos(a) * rr.x, sin(a) * rr.y)


func _siguiente_fase() -> void:
	# quita lo que quedaba de la vida de la fase y cancela las balas
	hp = maxf(0.0, hp - maxf(fase_hp, 0.0))
	juego.cambio_de_fase(self)
	if fase + 1 >= fases.size():
		morir_jefe()
		return
	_empezar_fase(fase + 1)
	invul = 1.4
	Sfx.play("fase")


func morir_jefe() -> void:
	if muriendo >= 0.0:
		return
	muriendo = 0.0
	invul = 99.0
	juego.pausa_impacto(0.18)
	juego.camara_lenta(1.2)
	juego.sacudir(14.0)
	Sfx.play("boom_grande")
	for p in piezas:
		if p["viva"]:
			p["viva"] = false
			juego.efectos.explosion(pos + (p["off"] as Vector2), 70.0, fac, true)
	# disolución con borde encendido del color de la facción
	var cs: Array = GR.COLOR.get(fac, GR.COLOR["imperio"])
	if modelo != null:
		for m in Modelos.mallas(modelo):
			var mi := m as MeshInstance3D
			var sm := ShaderMaterial.new()
			sm.shader = load("res://shaders/disolver.gdshader")
			var base := mi.get_active_material(0)
			if base is BaseMaterial3D:
				var bm := base as BaseMaterial3D
				sm.set_shader_parameter("albedo", bm.albedo_color)
				if bm.albedo_texture != null:
					sm.set_shader_parameter("albedo_tex", bm.albedo_texture)
					sm.set_shader_parameter("usa_tex", true)
			sm.set_shader_parameter("borde_color", cs[0])
			sm.set_shader_parameter("escala", 2.0)
			mi.material_override = sm
			mi.material_overlay = null
			_mats_disolver.append(sm)


# ================================================================ daño

## Daño en el punto p. Devuelve true si pegó (a la pieza o al cuerpo).
func recibir(dano: float, p: Vector2, dueno := -1, corrosion := 0.0, flash := true) -> bool:
	if muerto or muriendo >= 0.0:
		return false
	_ultimo_dano = t
	if jefe:
		for pz in piezas:
			if pz["viva"] and p.distance_squared_to(pos + (pz["off"] as Vector2)) < pow(float(pz["r"]) + 6.0, 2):
				if invul > 0.0:
					return true
				pz["hp"] = float(pz["hp"]) - dano
				if flash:
					pz["flash"] = 0.6
				if float(pz["hp"]) <= 0.0:
					pz["viva"] = false
					juego.pieza_destruida(self, pz, dueno)
				return true
		if invul > 0.0:
			return p.distance_squared_to(pos) < r * r
		fase_hp -= dano
		hp -= dano
		if flash:
			_flash = maxf(_flash, 0.3)
		if corrosion > 0.0:
			corroer(1, corrosion, dueno)
		return true
	hp -= dano
	if flash:
		_flash = 0.7
	if corrosion > 0.0:
		corroer(1, corrosion, dueno)
	if hp <= 0.0 and not muerto:
		muerto = true
		juego.enemigo_muerto(self, dueno)
	return true


## ¿Toca el círculo (p, radio) al cuerpo o a alguna pieza viva?
func toca(p: Vector2, radio: float) -> bool:
	if muerto or muriendo >= 0.0 or (jefe and invul > 50.0):
		return false
	var rr := r + radio
	if p.distance_squared_to(pos) < rr * rr:
		return true
	for pz in piezas:
		if pz["viva"]:
			var r2 := float(pz["r"]) + radio
			if p.distance_squared_to(pos + (pz["off"] as Vector2)) < r2 * r2:
				return true
	return false
