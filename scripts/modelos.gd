class_name Modelos
extends RefCounted
## Modelos 3D: si existe res://models/<clave>.glb se carga (importado como escena o, si no está
## importado, leído en tiempo de ejecución con GLTFDocument), se centra, se gira para que la proa
## mire a -Z y se normaliza a largo 1 (lado mayor). Cada modelo se carga UNA vez y se duplica.
## Si falta el archivo, se arma una figura de respaldo por código con los colores de su facción:
## el juego funciona sin ningún .glb.

const DIR := "res://models/"

## Giro en Y (grados) para que la proa mire a -Z. Naves: ShipModels.MODEL_YAW de Frontera;
## edificios: BuildingModels.GLB_YAW; neutrales: su GLB_YAW.
const YAW := {"titan_brotes": -90.0, "titan_imperio": 180.0, "titan_marchitos": -90.0, "osario": -90.0, "catedral": -90.0,
	"imperio_sembradora": -90.0, "brotes_sembradora": -90.0, "marchitos_sembradora": 90.0,
	"marchitos_apresadora": 180.0, "brotes_apresadora": -90.0, "imperio_apresadora": 180.0, "tronco": 180.0,
	"imperio_remolcador": -90.0, "marchitos_remolcador": -90.0, "marchitos_constructora": 107.0, "brotes_constructora": -90.0,
	"imperio_constructora": -90.0, "sepulturero": 180.0, "enredadera": -90.0, "heraldo": -90.0, "despojo": -90.0,
	"carronero": -90.0, "semilla": -90.0, "enredadera_semilla_mini": -90.0,
	"imperio_torreta": 180.0, "marchitos_torreta": 180.0, "brotes_torreta": 180.0, "brotes_astillero": 180.0,
	"imperio_bateria": 180.0, "marchitos_bateria": 135.0, "brotes_bateria": 180.0,
	"marchitos_astillero_grande": 180.0, "brotes_astillero_grande": 180.0, "imperio_astillero_grande": 180.0,
	"imperio_deposito": 180.0, "brotes_deposito": -90.0, "custodios_corona": 88.0, "cristal_torre_lanza": 90.0}
## Modelos que vienen de pie y se acuestan (giro en X)
const PITCH := {"marchitos_plataforma": 90.0}

static var _proto := {}
static var forzar_respaldo := false      # pruebas: no tocar los .glb


static func faccion_de(clave: String) -> String:
	for f in ["imperio", "marchitos", "brotes", "custodios", "cristal"]:
		if clave.begins_with(f):
			return f
	match clave:
		"heraldo", "catedral": return "imperio"
		"carronero", "osario", "despojo", "sepulturero": return "marchitos"
		"semilla", "tronco", "enredadera", "enredadera_semilla_mini": return "brotes"
		"monolito": return "custodios"
		"cristal": return "cristal"
	return "imperio"


static func liberar() -> void:
	for k in _proto:
		if _proto[k] != null and is_instance_valid(_proto[k]):
			(_proto[k] as Node).free()
	_proto.clear()


static func existe(clave: String) -> bool:
	return ResourceLoader.exists(DIR + clave + ".glb") or FileAccess.file_exists(DIR + clave + ".glb")


## Precarga (pantalla de carga entre niveles)
static func precargar(claves: Array) -> void:
	for c in claves:
		_prototipo(String(c))


## Instancia el modelo con lado mayor = tam (unidades del mundo). Proa hacia -Z.
static func instancia(clave: String, tam: float) -> Node3D:
	var raiz := Node3D.new()
	var p: Node3D = _prototipo(clave)
	var n: Node3D
	if p != null:
		n = p.duplicate()
	else:
		n = respaldo(clave)
	n.scale = Vector3.ONE * tam
	raiz.add_child(n)
	raiz.set_meta("glb", p != null)
	return raiz


static func _prototipo(clave: String) -> Node3D:
	if _proto.has(clave):
		return _proto[clave]
	var res: Node3D = null
	if not forzar_respaldo and clave != "":
		res = _cargar(clave)
	_proto[clave] = res
	return res


static func _cargar(clave: String) -> Node3D:
	var path := DIR + clave + ".glb"
	var escena: Node3D = null
	if ResourceLoader.exists(path):
		var ps := load(path) as PackedScene
		if ps != null:
			escena = ps.instantiate() as Node3D
	if escena == null and FileAccess.file_exists(path):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(path, st) == OK:
			escena = doc.generate_scene(st) as Node3D
	if escena == null:
		return null
	var caja := AABB()
	var primero := true
	var fac := faccion_de(clave)
	var mate := _mat(_base_color(fac), 0.2, 0.75)
	for par in _mallas(escena, Transform3D.IDENTITY):
		var m: MeshInstance3D = par[0]
		if not _tiene_textura(m):
			m.material_override = mate
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b: AABB = par[1] * m.get_aabb()
		caja = b if primero else caja.merge(b)
		primero = false
	if primero:
		escena.free()
		return null
	var mayor := maxf(caja.size.x, maxf(caja.size.y, caja.size.z))
	var holder := Node3D.new()
	holder.rotation_degrees = Vector3(float(PITCH.get(clave, 0.0)), float(YAW.get(clave, 0.0)), 0.0)
	holder.scale = Vector3.ONE / maxf(mayor, 0.0001)
	var off := Node3D.new()
	off.position = -caja.get_center()
	off.add_child(escena)
	holder.add_child(off)
	var proto := Node3D.new()
	proto.add_child(holder)
	return proto


static func _mallas(n: Node, xf: Transform3D) -> Array:
	var out: Array = []
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append([n, t])
	for c in n.get_children():
		out.append_array(_mallas(c, t))
	return out


static func _tiene_textura(m: MeshInstance3D) -> bool:
	for i in m.mesh.get_surface_count():
		var mat := m.get_active_material(i)
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_texture != null:
			return true
	return false


## Todas las MeshInstance3D de un modelo (para parpadeo blanco y disolución)
static func mallas(n: Node) -> Array:
	var out: Array = []
	for c in n.find_children("*", "MeshInstance3D", true, false):
		out.append(c)
	return out


# ================================================================ materiales

static var _mats := {}


static func _mat(c: Color, metal: float, rugoso: float, emision := 0.0) -> StandardMaterial3D:
	var k := "%s_%s_%s_%s" % [c.to_html(), metal, rugoso, emision]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rugoso
	if emision > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emision
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[k] = m
	return m


static func _base_color(fac: String) -> Color:
	return {"imperio": Color(0.78, 0.72, 0.6), "marchitos": Color(0.58, 0.55, 0.5), "brotes": Color(0.42, 0.28, 0.18),
		"custodios": Color(0.12, 0.12, 0.13), "cristal": Color(0.45, 0.6, 0.8)}.get(fac, Color(0.5, 0.5, 0.5))


static func paleta(fac: String) -> Dictionary:
	match fac:
		"imperio":
			return {"casco": _mat(Color(0.86, 0.81, 0.69), 0.25, 0.45), "acento": _mat(Color(0.92, 0.68, 0.25), 0.85, 0.3),
				"luz": _mat(Color(1.0, 0.72, 0.3), 0.0, 1.0, 2.5)}
		"marchitos":
			return {"casco": _mat(Color(0.66, 0.62, 0.55), 0.05, 0.8), "acento": _mat(Color(0.36, 0.2, 0.15), 0.6, 0.7),
				"luz": _mat(Color(0.68, 0.3, 1.0), 0.0, 1.0, 2.5)}
		"brotes":
			return {"casco": _mat(Color(0.38, 0.24, 0.14), 0.0, 0.9), "acento": _mat(Color(0.22, 0.36, 0.16), 0.0, 0.85),
				"luz": _mat(Color(1.0, 0.3, 0.45), 0.0, 1.0, 2.5)}
		"custodios":
			return {"casco": _mat(Color(0.07, 0.07, 0.08), 0.3, 0.6), "acento": _mat(Color(0.12, 0.13, 0.12), 0.2, 0.7),
				"luz": _mat(Color(0.15, 1.0, 0.55), 0.0, 1.0, 3.0)}
		_:
			return {"casco": _mat(Color(0.45, 0.65, 0.95, 0.85), 0.1, 0.15), "acento": _mat(Color(0.75, 0.88, 1.0, 0.9), 0.2, 0.1),
				"luz": _mat(Color(0.4, 0.75, 1.0), 0.0, 1.0, 3.0)}


# ================================================================ figuras de respaldo

static func _add(r: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, esc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = esc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(mi)
	return mi


static func _caja(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _cil(arriba: float, abajo: float, alto: float, lados := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = arriba
	c.bottom_radius = abajo
	c.height = alto
	c.radial_segments = lados
	c.rings = 1
	return c


static func _esfera(r: float, seg := 10) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = maxi(4, seg / 2)
	return s


## Figura por código, de lado mayor ~1, proa a -Z, con los materiales de su facción.
static func respaldo(clave: String) -> Node3D:
	var r := Node3D.new()
	var fac := faccion_de(clave)
	var pal := paleta(fac)
	var casco: Material = pal["casco"]
	var acento: Material = pal["acento"]
	var luz: Material = pal["luz"]
	if clave == "asteroide":
		# roca facetada con cráteres y vetas minerales (malla propia, ver roca_malla)
		_add(r, roca_malla(1 + randi() % 3), roca_material(1.0), Vector3.ZERO, Vector3(randf() * 360, randf() * 360, randf() * 360),
			Vector3(1.0, randf_range(0.65, 0.85), randf_range(0.75, 0.95)))
		return r
	if clave.ends_with("_dron") or clave == "enredadera_semilla_mini":
		_add(r, _esfera(0.32, 4), casco, Vector3.ZERO, Vector3(0, 45, 0), Vector3(1, 0.5, 1.5))
		_add(r, _caja(1.0, 0.06, 0.22), acento, Vector3(0, 0, 0.1))
		_add(r, _esfera(0.12, 8), luz, Vector3(0, 0.12, 0))
	elif clave.ends_with("_esquirla"):
		_add(r, _cil(0.0, 0.28, 1.0, 4 if fac == "custodios" else 6), casco, Vector3.ZERO, Vector3(-90, 0, 0))
		_add(r, _esfera(0.12, 6), luz, Vector3(0, 0.12, 0.05))
	elif clave.ends_with("_satelite"):
		_add(r, _esfera(0.25, 10), casco)
		_add(r, _caja(1.0, 0.04, 0.3), acento)
		_add(r, _esfera(0.1, 8), luz, Vector3(0, 0.25, 0))
	elif clave.ends_with("_torreta"):
		_add(r, _cil(0.35, 0.45, 0.3, 8), casco)
		_add(r, _caja(0.14, 0.14, 0.7), acento, Vector3(0, 0.2, -0.3))
		_add(r, _esfera(0.12, 8), luz, Vector3(0, 0.25, 0))
	elif clave.ends_with("_bateria"):
		_add(r, _caja(0.9, 0.25, 0.6), casco)
		for i in 3:
			_add(r, _caja(0.1, 0.1, 0.6), acento, Vector3(-0.28 + 0.28 * i, 0.18, -0.35))
		_add(r, _esfera(0.12, 8), luz, Vector3(0, 0.2, 0.1))
	elif clave.contains("plataforma") or clave.contains("astillero") or clave.contains("nucleo") or clave.contains("ciudadela") or clave.contains("fortaleza"):
		var anillo := clave.contains("astillero") or clave.contains("ciudadela")
		if anillo:
			for i in 10:
				var a := TAU * i / 10.0
				_add(r, _caja(0.22, 0.12, 0.3), casco if i % 2 == 0 else acento, Vector3(cos(a) * 0.4, 0, sin(a) * 0.4), Vector3(0, -rad_to_deg(a), 0))
		else:
			_add(r, _cil(0.32, 0.4, 0.25, 8), casco)
			for i in 4:
				var a2 := TAU * i / 4.0 + PI / 4.0
				_add(r, _caja(0.22, 0.18, 0.22), acento, Vector3(cos(a2) * 0.38, 0, sin(a2) * 0.38))
		_add(r, _esfera(0.16, 10), luz, Vector3(0, 0.15, 0))
	elif clave.contains("generador") or clave.contains("deposito"):
		_add(r, _cil(0.3, 0.42, 0.5, 6), casco)
		_add(r, _esfera(0.18, 8), luz, Vector3(0, 0.3, 0))
	elif clave.contains("piramide"):
		_add(r, _cil(0.62, 0.0, 0.9, 4), casco, Vector3(0, 0, 0), Vector3(0, 45, 0))
		_add(r, _esfera(0.15, 8), luz, Vector3(0, 0.5, 0))
	elif clave.contains("corona"):
		_add(r, _cil(0.18, 0.22, 0.12, 12), acento)
		_add(r, _esfera(0.12, 8), luz, Vector3(0, 0.1, 0))
	elif clave == "monolito":
		_add(r, _caja(0.35, 1.0, 0.35), casco, Vector3(0, 0.2, 0))
		_add(r, _caja(0.12, 0.6, 0.38), luz, Vector3(0, 0.25, 0))
	elif clave == "cristal" or clave.contains("prisma") or clave.contains("lanza"):
		_add(r, _cil(0.0, 0.3, 1.0, 6), casco, Vector3.ZERO, Vector3(0, 0, 0))
		_add(r, _cil(0.0, 0.14, 0.9, 6), luz, Vector3(0, 0.1, 0))
	elif clave.contains("singularidad"):
		for i in 9:
			var x := -0.45 + 0.1125 * i
			_add(r, _esfera(0.05, 6), acento, Vector3(x, sin(i * 1.3) * 0.08, cos(i * 1.3) * 0.08))
		_add(r, _cil(0.03, 0.03, 1.0, 6), casco, Vector3.ZERO, Vector3(0, 0, 90))
		_add(r, _esfera(0.12, 12), luz)
	elif clave.begins_with("titan"):
		_casco_nave(r, casco, acento, luz, 1.0, 0.42)
		_add(r, _caja(0.2, 0.18, 0.5), acento, Vector3(-0.32, 0, 0.1))
		_add(r, _caja(0.2, 0.18, 0.5), acento, Vector3(0.32, 0, 0.1))
	elif clave in ["catedral", "osario", "tronco", "sepulturero", "enredadera"] or clave.ends_with("remolcador"):
		_casco_nave(r, casco, acento, luz, 1.0, 0.5)
	else:
		_casco_nave(r, casco, acento, luz, 1.0, 0.7)
	return r


static func _casco_nave(r: Node3D, casco: Material, acento: Material, luz: Material, largo: float, alas: float) -> void:
	# casco: prisma de tres caras alargado, alas planas y una luz de motor atrás
	_add(r, _cil(0.0, 0.16, largo, 3), casco, Vector3.ZERO, Vector3(-90, 0, 0), Vector3(1, 1, 0.55))
	_add(r, _caja(alas, 0.04, 0.28), acento, Vector3(0, 0, 0.15))
	_add(r, _esfera(0.08, 8), luz, Vector3(0, 0.02, 0.45))


# ================================================================ toberas

static var _toberas := {}

## Toberas medidas a mano sobre el modelo (vista trasera y cenital, prototipo con lado mayor = 1):
## x, y = centro de la boca · w = radio de la boca · z = 0: la cara trasera del modelo (+Z).
## Solo las naves con motor visible llevan llama; las demás (drones, satélites, torretas,
## constructoras...) no están aquí y no echan fuego.
const TOBERAS_MANO := {
	"heraldo": [Vector4(-0.192, -0.05, 0, 0.06), Vector4(-0.06, -0.006, 0, 0.055), Vector4(0.06, -0.006, 0, 0.055), Vector4(0.192, -0.05, 0, 0.06)],
	"catedral": [Vector4(-0.11, -0.02, 0, 0.032), Vector4(0.0, -0.02, 0, 0.036), Vector4(0.11, -0.02, 0, 0.032)],
	"carronero": [Vector4(-0.112, 0.032, 0, 0.04), Vector4(0.112, 0.032, 0, 0.04), Vector4(-0.112, -0.064, 0, 0.036), Vector4(0.112, -0.064, 0, 0.036)],
	"osario": [Vector4(0.0, 0.02, 0, 0.085)],
	"semilla": [Vector4(0.0, 0.0, 0.2, 0.05)],        # z a mano: el modelo trae una llama propia más atrás
	"tronco": [Vector4(0.0, 0.0, 0, 0.058)],
	"titan_imperio": [Vector4(-0.15, -0.03, 0, 0.035), Vector4(-0.04, -0.03, 0, 0.035), Vector4(0.04, -0.03, 0, 0.035), Vector4(0.15, -0.03, 0, 0.035)],
	"titan_marchitos": [Vector4(0.0, 0.0, 0, 0.04)],
	"titan_brotes": [Vector4(0.0, -0.11, 0, 0.1)],
	"imperio_apresadora": [Vector4(-0.144, -0.01, 0, 0.045), Vector4(0.144, -0.01, 0, 0.045)],
	"marchitos_apresadora": [Vector4(-0.064, 0.058, 0, 0.045), Vector4(0.064, 0.058, 0, 0.045)],
	"brotes_apresadora": [Vector4(-0.07, 0.048, 0, 0.038), Vector4(0.07, 0.048, 0, 0.038), Vector4(-0.07, -0.08, 0, 0.038), Vector4(0.07, -0.08, 0, 0.038)],
	"imperio_remolcador": [Vector4(-0.16, 0.0, 0, 0.04), Vector4(-0.054, 0.0, 0, 0.04), Vector4(0.054, 0.0, 0, 0.04), Vector4(0.16, 0.0, 0, 0.04)],
}


## Toberas del modelo: Vector4(x, y, z, radio) en coordenadas del prototipo. Vacío = sin motor.
static func toberas(clave: String) -> Array:
	if _toberas.has(clave):
		return _toberas[clave]
	var out: Array = []
	if TOBERAS_MANO.has(clave):
		var z := _cara_trasera(clave)
		for t in TOBERAS_MANO[clave]:
			out.append(Vector4(t.x, t.y, t.z if t.z != 0.0 else z, t.w))
	_toberas[clave] = out
	return out


## z de la cara trasera del modelo (+Z, la proa mira a -Z)
static func _cara_trasera(clave: String) -> float:
	var p := _prototipo(clave)
	var zmax := -INF
	if p != null:
		for par in _mallas(p, Transform3D.IDENTITY):
			var m: MeshInstance3D = par[0]
			var xf: Transform3D = par[1]
			for s in m.mesh.get_surface_count():
				var vs: PackedVector3Array = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				var paso := maxi(1, vs.size() / 4000)
				for i in range(0, vs.size(), paso):
					zmax = maxf(zmax, (xf * vs[i]).z)
	return zmax if zmax > -INF else 0.45


# ================================================================ rocas

static var _rocas := {}
static var _mat_roca := {}

## Roca procedural: icosfera desplazada por ruido (forma irregular, cráteres, facetas) con color
## por vértice (vetas y grietas oscuras). Lado mayor ~1. Tres variantes en caché.
static func roca_malla(variante: int) -> ArrayMesh:
	if _rocas.has(variante):
		return _rocas[variante]
	var ruido := FastNoiseLite.new()
	ruido.seed = variante * 977
	ruido.frequency = 1.4
	ruido.fractal_octaves = 4
	var crater := FastNoiseLite.new()
	crater.seed = variante * 31 + 5
	crater.noise_type = FastNoiseLite.TYPE_CELLULAR
	crater.frequency = 2.2
	var esf := SphereMesh.new()
	esf.radius = 0.5
	esf.height = 1.0
	esf.radial_segments = 28
	esf.rings = 14
	var arr := esf.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols := PackedColorArray()
	cols.resize(vs.size())
	for i in vs.size():
		var v := vs[i]
		var d := v.normalized()
		var n := ruido.get_noise_3dv(d * 1.3)
		var c := crater.get_noise_3dv(d * 1.5)
		var hueco := smoothstep(-0.2, -0.75, c) * 0.12
		var radio := 0.5 * (1.0 + n * 0.45 - hueco)
		vs[i] = d * radio
		var oscuro := clampf(0.55 + n * 0.6 - hueco * 3.0, 0.2, 1.0)
		var veta := smoothstep(0.35, 0.5, ruido.get_noise_3dv(d * 4.0 + Vector3(9, 0, 0)))
		cols[i] = Color(oscuro, oscuro * 0.95, oscuro * 0.9).lerp(Color(0.55, 0.42, 0.3), veta * 0.5)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_COLOR] = cols
	var st := SurfaceTool.new()
	var m0 := ArrayMesh.new()
	m0.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.create_from(m0, 0)
	st.deindex()
	st.generate_normals()             # caras planas: se leen las facetas
	var m := st.commit()
	_rocas[variante] = m
	return m


static func roca_material(brillo: float) -> StandardMaterial3D:
	if _mat_roca.has(brillo):
		return _mat_roca[brillo]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.5, 0.46, 0.42) * brillo
	m.roughness = 0.88
	m.metallic = 0.1
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.6
	_mat_roca[brillo] = m
	return m
