class_name Efectos
extends Node3D
## Efectos con gas (regla de Saul: gas, no luces): bocanadas de humo teñido, núcleos calientes
## aditivos suaves, escombros que giran y se apagan. Sin anillos de impacto ni luces dinámicas.
## Cuadros reciclados; todo avanza con la lógica (se congela en pausa).

var _libres_gas: Array = []
var _libres_luz: Array = []
var _libres_esc: Array = []
var _vivos: Array = []          # {n, tipo, t, vida, v, crece, tam0, rot}
var _quad: QuadMesh
var _mat_gas: ShaderMaterial
var _mat_luz: ShaderMaterial
var _caja: BoxMesh
var cantidad := 1.0             # calidad: BAJA 0.5 · MEDIA 0.8 · ALTA 1.0
var part: Particulas            # gas estilizado (borde de erosión) y chispas
var tope := 260


func _ready() -> void:
	_quad = QuadMesh.new()
	_quad.size = Vector2(2, 2)
	_mat_gas = ShaderMaterial.new()
	_mat_gas.shader = load("res://shaders/gas_bola.gdshader")
	_mat_luz = ShaderMaterial.new()
	_mat_luz.shader = load("res://shaders/gas_luz.gdshader")
	_mat_luz.render_priority = 1
	_caja = BoxMesh.new()
	_caja.size = Vector3(1, 0.4, 0.7)


func _tomar(tipo: String) -> MeshInstance3D:
	var libres: Array = _libres_gas if tipo == "gas" else (_libres_luz if tipo == "luz" else _libres_esc)
	if not libres.is_empty():
		var n: MeshInstance3D = libres.pop_back()
		n.visible = true
		return n
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if tipo == "esc":
		mi.mesh = _caja
	else:
		mi.mesh = _quad
		mi.material_override = _mat_gas if tipo == "gas" else _mat_luz
		mi.extra_cull_margin = 4.0
	add_child(mi)
	return mi


func _soltar(e: Dictionary) -> void:
	var n: MeshInstance3D = e["n"]
	n.visible = false
	match String(e["tipo"]):
		"gas": _libres_gas.append(n)
		"luz": _libres_luz.append(n)
		_: _libres_esc.append(n)


## Bocanada de gas (humo teñido). tam en px lógicos.
func gas(p: Vector2, tam: float, tinte: Color, calor: Color, calor_k := 0.0, vida := 1.0, v := Vector2.ZERO, h := 0.5, crece := 1.8, opacidad := 0.85) -> void:
	if _vivos.size() >= tope:
		return
	var n := _tomar("gas")
	n.position = GR.a3d(p, h)
	n.scale = Vector3.ONE * tam * GR.K * 0.5
	n.set_instance_shader_parameter("tinte", tinte)
	n.set_instance_shader_parameter("calor_color", calor)
	var semilla := randf()
	n.set_instance_shader_parameter("estado", Vector4(0, semilla, calor_k, opacidad))
	_vivos.append({"n": n, "tipo": "gas", "t": 0.0, "vida": vida, "v": Vector3(v.x * GR.K, 0, v.y * GR.zs()), "crece": crece,
		"tam0": tam * GR.K * 0.5, "semilla": semilla, "calor": calor_k, "op": opacidad})


## Luz de gas aditiva (núcleo caliente, fogonazo suave)
func luz(p: Vector2, tam: float, color: Color, vida := 0.35, intensidad := 1.0, h := 1.0, crece := 1.3, v := Vector2.ZERO) -> void:
	if _vivos.size() >= tope:
		return
	var n := _tomar("luz")
	n.position = GR.a3d(p, h)
	n.scale = Vector3.ONE * tam * GR.K * 0.5
	n.set_instance_shader_parameter("tinte", color)
	var semilla := randf()
	n.set_instance_shader_parameter("estado", Vector4(0, semilla, 1, intensidad))
	_vivos.append({"n": n, "tipo": "luz", "t": 0.0, "vida": vida, "v": Vector3(v.x * GR.K, 0, v.y * GR.zs()), "crece": crece,
		"tam0": tam * GR.K * 0.5, "semilla": semilla, "int": intensidad})


func escombro(p: Vector2, tam: float, mat: Material, v: Vector2) -> void:
	if _vivos.size() >= tope:
		return
	var n := _tomar("esc")
	n.material_override = mat
	n.position = GR.a3d(p, 0.6)
	n.scale = Vector3.ONE * tam * GR.K * randf_range(0.6, 1.3)
	n.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	_vivos.append({"n": n, "tipo": "esc", "t": 0.0, "vida": randf_range(0.8, 1.6), "v": Vector3(v.x * GR.K, randf_range(-2, 2), v.y * GR.zs()),
		"crece": 0.0, "tam0": n.scale.x, "rot": Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))})


## Explosión de una nave o pieza: gas de su facción, núcleo caliente y escombros.
func explosion(p: Vector2, tam: float, fac: String, grande := false) -> void:
	var cs: Array = GR.COLOR.get(fac, GR.COLOR["imperio"])
	var humo := Color(0.16, 0.15, 0.17)
	match fac:
		"marchitos": humo = Color(0.16, 0.09, 0.22)
		"brotes": humo = Color(0.2, 0.12, 0.1)
		"custodios": humo = Color(0.06, 0.14, 0.1)
		"cristal": humo = Color(0.12, 0.16, 0.24)
	# anticipación (destello corto) → golpe (gas de la raza que se abre con borde definido y
	# chispas) → disipación (humo oscuro que sube y la erosión se come el gas)
	# los Marchitos: gas más oscuro y corto, para no tapar balas
	var osc := 0.35 if fac == "marchitos" else 1.0
	var dur := 0.5 if fac == "marchitos" else 1.0
	if fac == "marchitos":
		tam *= 0.7              # nube chica y oscura: nunca tapa las balas
	var n := int(round((2 + (4 if grande else 0)) * cantidad))
	for i in n:
		var off := Vector2.from_angle(randf() * TAU) * randf() * tam * 0.3
		gas(p + off, tam * randf_range(0.4, 0.7), humo, Color(cs[1] * osc, 1.0), 0.4, randf_range(0.9, 1.5) * (1.3 if grande else 1.0) * dur,
			off * randf_range(0.6, 1.4) + Vector2(0, -25), randf_range(0.2, 0.8), 1.8, 0.55)
	if part != null:
		var m := int(round((5 + (7 if grande else 0)) * cantidad))
		for i in m:
			var a := randf() * TAU
			var off2 := Vector2.from_angle(a) * randf() * tam * 0.25
			part.gas(p + off2, tam * randf_range(0.35, 0.6), (cs[0] as Color).lerp(cs[1], randf()) * 0.6 * osc, randf_range(0.35, 0.6) * (1.4 if grande else 1.0) * dur,
				Vector2.from_angle(a) * randf_range(60, 200) * (1.5 if grande else 1.0), 1.0, 1.5)
		for i in m + 2:
			part.chispa(p, Vector2.from_angle(randf() * TAU) * randf_range(250, 600), tam * 0.35, (cs[0] as Color).lerp(Color.WHITE, 0.3 * osc), randf_range(0.2, 0.4) * dur)
	if fac != "marchitos":
		luz(p, tam * 0.5, cs[0], 0.18 if not grande else 0.3, 0.6)
	var pal := Modelos.paleta(fac)
	for i in int(round((3 + (8 if grande else 0)) * cantidad)):
		escombro(p, tam * 0.08, pal["casco"] if i % 2 == 0 else pal["acento"], Vector2.from_angle(randf() * TAU) * randf_range(60, 220))


## Chispa de impacto (muy chica y corta)
func impacto(p: Vector2, color: Color) -> void:
	if _vivos.size() > tope * 0.7:
		return
	luz(p, 16.0, color, 0.12, 0.7, 1.2, 1.0)


## Nube de corrosión (violeta, sin brillo)
func corrosion(p: Vector2, tam: float) -> void:
	gas(p, tam, Color(0.3, 0.12, 0.45), Color(0.6, 0.25, 1.0), 0.4, 0.7, Vector2(randf_range(-20, 20), -20), 0.8, 1.5, 0.5)


func paso(dt: float) -> void:
	var i := 0
	while i < _vivos.size():
		var e: Dictionary = _vivos[i]
		e["t"] = float(e["t"]) + dt
		var t: float = e["t"]
		var vida: float = e["vida"]
		if t >= vida:
			_soltar(e)
			_vivos.remove_at(i)
			continue
		var n: MeshInstance3D = e["n"]
		var k := t / vida
		n.position += (e["v"] as Vector3) * dt
		e["v"] = (e["v"] as Vector3) * (1.0 - 1.5 * dt)
		match String(e["tipo"]):
			"gas":
				n.scale = Vector3.ONE * float(e["tam0"]) * (1.0 + float(e["crece"]) * (1.0 - pow(1.0 - k, 2.0)))
				n.set_instance_shader_parameter("estado", Vector4(k, e["semilla"], e["calor"], e["op"]))
			"luz":
				n.scale = Vector3.ONE * float(e["tam0"]) * (1.0 + float(e["crece"]) * k)
				n.set_instance_shader_parameter("estado", Vector4(k, e["semilla"], 1, e["int"]))
			_:
				n.rotation += (e["rot"] as Vector3) * dt
				n.scale = Vector3.ONE * float(e["tam0"]) * (1.0 - k * k)
		i += 1


func vaciar() -> void:
	for e in _vivos:
		_soltar(e)
	_vivos.clear()


func cuantos() -> int:
	return _vivos.size()
