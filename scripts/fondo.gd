class_name Fondo
extends Node3D
## Fondo con profundidad que baja con el scroll, con dirección de arte por nivel (ARTE):
##   cielo pintado oscurecido + nebulosa en tres colores · dos capas de gas con paralaje ·
##   tres capas de estrellas · planeta con atmósfera, terminador y nubes · estructura lejana en
##   silueta · cinturón de rocas · estrella del sistema · ruinas · esquirlas · vórtice (final).
## Cada capa se dimensiona con el encuadre real de la cámara (GR.rect_plano): cubre la pantalla
## con margen en cualquier aspecto (16:9, 16:10, 21:9). Todo va bajo el plano del juego, más
## oscuro y menos saturado que el primer plano.

const ESTRELLAS := preload("res://shaders/estrellas.gdshader")

## Paleta por nivel: nebulosa (3 colores), atmósfera del planeta, y extras
const ARTE := {
	# nivel 1: oscuro y calmado (claridad: balas enemigas > jugador > enemigos > disparos > fondo)
	1: {"neb": [Color(0.03, 0.08, 0.12), Color(0.1, 0.07, 0.05), Color(0.06, 0.04, 0.1)], "atmos": Color(0.3, 0.42, 0.55), "nubes": 0.12,
		"calma": 0.55},
	2: {"neb": [Color(0.3, 0.07, 0.18), Color(0.34, 0.2, 0.05), Color(0.06, 0.1, 0.26)], "atmos": Color(1.0, 0.6, 0.3), "planeta": "gigante",
		"estructura": "astillero"},
	3: {"neb": [Color(0.03, 0.12, 0.32), Color(0.02, 0.26, 0.28), Color(0.22, 0.08, 0.26)], "atmos": Color(0.4, 0.8, 1.0), "nubes": 0.55,
		"estructura": "astillero"},
	4: {"neb": [Color(0.32, 0.1, 0.04), Color(0.3, 0.22, 0.05), Color(0.16, 0.05, 0.26)], "atmos": Color(1.0, 0.7, 0.35), "planeta": "gigante"},
	5: {"neb": [Color(0.04, 0.22, 0.32), Color(0.12, 0.12, 0.36), Color(0.22, 0.3, 0.38)], "atmos": Color(0.6, 0.9, 1.0), "nubes": 0.6},
	6: {"neb": [Color(0.24, 0.06, 0.34), Color(0.08, 0.05, 0.3), Color(0.34, 0.1, 0.2)], "atmos": Color(0.8, 0.5, 1.0), "planeta": "oscuro",
		"estructura": "astillero"},
	7: {"neb": [Color(0.34, 0.06, 0.03), Color(0.3, 0.14, 0.02), Color(0.03, 0.16, 0.2)], "atmos": Color(1.0, 0.45, 0.2), "nubes": 0.3,
		"estructura": "astillero"},
	8: {"neb": [Color(0.34, 0.04, 0.08), Color(0.28, 0.06, 0.26), Color(0.32, 0.18, 0.04)], "atmos": Color(1.0, 0.4, 0.5), "planeta": "gigante"},
	9: {"neb": [Color(0.03, 0.2, 0.12), Color(0.02, 0.1, 0.16), Color(0.14, 0.22, 0.06)], "atmos": Color(0.3, 1.0, 0.6), "nubes": 0.35},
	10: {"neb": [Color(0.02, 0.26, 0.16), Color(0.04, 0.16, 0.22), Color(0.2, 0.26, 0.1)], "atmos": Color(0.35, 1.0, 0.7), "planeta": "oscuro"},
	11: {"neb": [Color(0.04, 0.12, 0.36), Color(0.14, 0.24, 0.4), Color(0.26, 0.1, 0.36)], "atmos": Color(0.5, 0.8, 1.0), "planeta": "hielo",
		"estructura": "ciudadela"},
	12: {"neb": [Color(0.1, 0.08, 0.36), Color(0.26, 0.06, 0.34), Color(0.04, 0.2, 0.34)], "atmos": Color(0.6, 0.6, 1.0)},
}
## Colores de superficie por tipo de planeta: [bajo, medio, alto, mar, mar_nivel, extras]
const SUPERFICIE := {
	"roca": [Color(0.32, 0.24, 0.18), Color(0.46, 0.36, 0.26), Color(0.58, 0.52, 0.46), Color(0.04, 0.1, 0.18), 0.32],
	"ciudad": [Color(0.16, 0.2, 0.14), Color(0.26, 0.28, 0.2), Color(0.4, 0.38, 0.32), Color(0.03, 0.08, 0.2), 0.45],
	"hielo": [Color(0.5, 0.58, 0.66), Color(0.66, 0.74, 0.82), Color(0.82, 0.86, 0.92), Color(0.06, 0.16, 0.3), 0.38],
	"lava": [Color(0.06, 0.05, 0.05), Color(0.14, 0.12, 0.11), Color(0.22, 0.2, 0.18), Color(0.05, 0.04, 0.04), 0.0],
	"oscuro": [Color(0.06, 0.08, 0.08), Color(0.1, 0.13, 0.12), Color(0.16, 0.2, 0.18), Color(0.02, 0.05, 0.06), 0.35],
	"gigante": [Color(0.5, 0.34, 0.2), Color(0.66, 0.52, 0.36), Color(0.78, 0.7, 0.56), Color(0.4, 0.3, 0.2), 0.0],
}
const AL_SOL := Vector3(-0.75, 0.55, -0.45)

var desp := 0.0                  # px recorridos
var _cielo: ShaderMaterial
var _capas: Array = []           # [ShaderMaterial, factor] estrellas
var _gases: Array = []           # [ShaderMaterial, factor] capas de gas
var _moviles: Array = []         # {n: Node3D, v: float, giro: Vector3, reaparece: bool}
var cantidad := 1.0
var datos: Dictionary = {}
var arte: Dictionary = {}


func armar(d: Dictionary, num: int) -> void:
	datos = d
	arte = ARTE.get(num, ARTE[1])
	for c in get_children():
		c.queue_free()
	_capas.clear()
	_gases.clear()
	_moviles.clear()
	var neb: Array = arte["neb"]
	# cielo: cubre el encuadre entero a su altura, con margen
	var rc := GR.rect_plano(-70.0, 0.3)
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = rc.size
	q.mesh = pm
	_cielo = ShaderMaterial.new()
	_cielo.shader = load("res://shaders/fondo_cielo.gdshader")
	var tex := _textura("res://arte/fondos/cielo_%d.jpg" % int(d.get("cielo", 1)))
	if tex != null:
		_cielo.set_shader_parameter("cielo", tex)
	_cielo.set_shader_parameter("tinte", d.get("tinte", Color.WHITE))
	_cielo.set_shader_parameter("gas_a", d.get("gas_a", Color(0.1, 0.05, 0.2)))
	_cielo.set_shader_parameter("gas_b", d.get("gas_b", Color(0.03, 0.1, 0.2)))
	_cielo.set_shader_parameter("neb_a", neb[0])
	_cielo.set_shader_parameter("neb_b", neb[1])
	_cielo.set_shader_parameter("neb_c", neb[2])
	# CLARIDAD: el fondo es lo menos brillante de la pantalla (calma < 1 lo apaga y desatura más)
	var calma := float(arte.get("calma", 0.8))
	_cielo.set_shader_parameter("neb", 0.75 * calma)
	_cielo.set_shader_parameter("semilla", float(num) * 3.7)
	_cielo.set_shader_parameter("escala_u", rc.size.x / rc.size.y * 0.6)
	_cielo.set_shader_parameter("brillo", 0.42 * calma)
	_cielo.set_shader_parameter("satura", 0.8 * calma)
	_cielo.set_shader_parameter("gas", 0.5 * calma)
	_cielo.render_priority = -10
	q.material_override = _cielo
	q.position = Vector3(rc.get_center().x, -70, rc.get_center().y)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	# dos capas de gas con paralaje (más cerca = más rápida y más tenue)
	_capa_gas(-52.0, neb, 0.32 * calma, 1.6, float(num) * 1.3, 0.45, -9)
	_capa_gas(-30.0, [neb[1], neb[2], neb[0]], 0.18 * calma, 2.6, float(num) * 2.9 + 4.0, 0.8, -7)
	# estrella del sistema / nebulosa / vórtice
	if d.has("nebulosa"):
		_nebulosa(d["nebulosa"], GR.a3d(Vector2(GR.ANCHO * randf_range(0.25, 0.75), GR.ALTO * 0.3), -45), 26.0, 0.28, 0.8, false)
	if d.get("vortice", false):
		_nebulosa(Color(0.35, 0.3, 1.0), GR.a3d(Vector2(GR.ANCHO * 0.5, GR.ALTO * 0.35), -44), 46.0, 0.45, 0.25, true)
	if d.has("sol"):
		_sol(d["sol"])
	# estrellas: tres capas de profundidad, cada una cubre el encuadre a su altura
	var cs := [[300, 0.06, 0.3, -46.0], [170, 0.1, 0.55, -36.0], [70, 0.15, 0.9, -24.0]]
	for i in 3:
		_estrellas(int(cs[i][0] * cantidad), float(cs[i][1]), float(cs[i][2]), float(cs[i][3]))
	# planeta (todos los niveles con planeta o con uno propio de la paleta)
	var tipo_p: String = String(arte.get("planeta", d.get("planeta", "")))
	if tipo_p == "" and d.has("planeta"):
		tipo_p = d["planeta"]
	if tipo_p != "":
		_planeta(tipo_p, d.has("luna"), num)
	if arte.has("estructura"):
		_estructura(String(arte["estructura"]), num)
	if d.get("asteroides", false):
		_asteroides(int((90 if d.get("densos", false) else 45) * cantidad))
	if d.get("ruinas", false):
		_ruinas(int(26 * cantidad), Color(0.08, 0.08, 0.09), false)
	if d.get("cristales", false):
		_ruinas(int(20 * cantidad), Color(0.25, 0.45, 0.8), true)


static func _textura(ruta: String) -> Texture2D:
	if ResourceLoader.exists(ruta):
		var t := load(ruta) as Texture2D
		if t != null:
			return t
	if FileAccess.file_exists(ruta):
		var img := Image.load_from_file(ruta)
		if img != null:
			return ImageTexture.create_from_image(img)
	return null


func _capa_gas(h: float, cols: Array, fuerza: float, escala: float, semilla: float, factor: float, prioridad: int) -> void:
	var rc := GR.rect_plano(h, 0.25)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = rc.size
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/gas_capa.gdshader")
	m.set_shader_parameter("c_a", cols[0])
	m.set_shader_parameter("c_b", cols[1])
	m.set_shader_parameter("c_c", cols[2])
	m.set_shader_parameter("fuerza", fuerza)
	m.set_shader_parameter("escala", escala)
	m.set_shader_parameter("semilla", semilla)
	m.set_shader_parameter("aspecto", rc.size.x / rc.size.y)
	m.render_priority = prioridad
	mi.material_override = m
	mi.position = Vector3(rc.get_center().x, h, rc.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_gases.append([m, factor / rc.size.y])


func _sol(c: Color) -> void:
	# estrella lejana: núcleo chico y corona de gas, sin quemar el cuadro
	var pos3 := GR.a3d(Vector2(GR.ANCHO * 0.82, GR.ALTO * 0.08), -55)
	for capa in [[16.0, 0.28], [5.0, 0.9]]:
		var sol := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(2, 2)
		sol.mesh = sq
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/gas_luz.gdshader")
		sol.material_override = sm
		sol.set_instance_shader_parameter("tinte", c.lerp(Color.WHITE, 0.35 if capa[0] < 10.0 else 0.0) * float(capa[1]))
		sol.set_instance_shader_parameter("estado", Vector4(0.0, 0.3, 1, 1.0))
		sol.scale = Vector3.ONE * float(capa[0])
		sol.position = pos3
		sol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sol)
		_moviles.append({"n": sol, "v": 0.12, "giro": Vector3.ZERO, "reaparece": false})


func _nebulosa(c: Color, p: Vector3, tam: float, fuerza: float, giro: float, vortice: bool) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(tam, tam)
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/nebula.gdshader")
	m.set_shader_parameter("color_a", c * 0.5)
	m.set_shader_parameter("color_b", c.lerp(Color.WHITE, 0.2) * 0.7)
	m.set_shader_parameter("seed", randf() * 10.0)
	m.set_shader_parameter("strength", fuerza)
	m.set_shader_parameter("spin", giro * (0.2 if vortice else 0.03))
	m.render_priority = -9
	mi.material_override = m
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if not vortice:
		_moviles.append({"n": mi, "v": 0.25, "giro": Vector3.ZERO, "reaparece": true})


func _estrellas(n: int, tam: float, brillo: float, y: float) -> void:
	var rc := GR.rect_plano(y, 0.2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = n
	var tintes := [Color(0.62, 0.74, 1.0), Color(0.85, 0.9, 1.0), Color(1.0, 0.95, 0.88), Color(1.0, 0.85, 0.65)]
	for i in n:
		var s := tam * randf_range(0.6, 1.6)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, 1, s)),
			Vector3(randf_range(rc.position.x, rc.end.x), y, randf_range(rc.position.y, rc.end.y))))
		mm.set_instance_color(i, tintes[randi() % tintes.size()] * randf_range(0.5, 1.0))
		mm.set_instance_custom_data(i, Color(randf() * 10.0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = ESTRELLAS
	m.set_shader_parameter("alto", rc.size.y)
	m.set_shader_parameter("centro_z", rc.get_center().y)
	m.set_shader_parameter("brillo", brillo)
	m.render_priority = -8
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-200, -100, -200), Vector3(400, 200, 400))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_capas.append([m, brillo * 0.5 + 0.1])


func _planeta(tipo: String, luna: bool, num: int) -> void:
	var sup: Array = (SUPERFICIE.get(tipo, SUPERFICIE["roca"]) as Array).duplicate()
	# planeta apagado: nunca más brillante que las naves
	var apaga := float(arte.get("calma", 0.8))
	for i in 4:
		sup[i] = (sup[i] as Color) * apaga
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 64
	s.rings = 32
	mi.mesh = s
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/planeta_fondo.gdshader")
	m.set_shader_parameter("c_bajo", sup[0])
	m.set_shader_parameter("c_medio", sup[1])
	m.set_shader_parameter("c_alto", sup[2])
	m.set_shader_parameter("c_mar", sup[3])
	m.set_shader_parameter("mar", sup[4])
	m.set_shader_parameter("c_atmos", arte["atmos"])
	m.set_shader_parameter("nubes", float(arte.get("nubes", 0.0)) if tipo != "gigante" else 0.0)
	m.set_shader_parameter("ciudad", 1.0 if tipo == "ciudad" else 0.0)
	m.set_shader_parameter("lava", 1.0 if tipo == "lava" else 0.0)
	m.set_shader_parameter("hielo", 1.0 if tipo == "hielo" else (0.35 if tipo in ["roca", "ciudad"] else 0.0))
	m.set_shader_parameter("bandas", 1.0 if tipo == "gigante" else 0.0)
	m.set_shader_parameter("semilla", float(num) * 1.7 + 1.0)
	m.set_shader_parameter("al_sol", AL_SOL)
	m.set_shader_parameter("brillo", 0.3)
	m.set_shader_parameter("satura", 0.6)
	m.render_priority = -6
	mi.material_override = m
	var tam := randf_range(11.0, 14.0) * (1.3 if tipo == "gigante" else 1.0)
	mi.scale = Vector3.ONE * tam
	var lado := -1.0 if num % 2 == 0 else 1.0
	mi.position = GR.a3d(Vector2(GR.ANCHO * (0.5 + lado * 0.36), GR.ALTO * 0.22), -38.0 - tam)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# halo de atmósfera
	var at := MeshInstance3D.new()
	at.mesh = s
	var am := ShaderMaterial.new()
	am.shader = load("res://shaders/atmosfera.gdshader")
	am.set_shader_parameter("c_atmos", arte["atmos"])
	am.set_shader_parameter("al_sol", AL_SOL)
	am.set_shader_parameter("fuerza", 0.7)
	am.render_priority = -5
	at.material_override = am
	at.scale = Vector3.ONE * 1.06
	at.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(at)
	_moviles.append({"n": mi, "v": 0.35, "giro": Vector3(0, 0.02, 0), "reaparece": false})
	if luna:
		var l := MeshInstance3D.new()
		l.mesh = s
		var lm := m.duplicate() as ShaderMaterial
		lm.set_shader_parameter("nubes", 0.0)
		lm.set_shader_parameter("ciudad", 0.0)
		lm.set_shader_parameter("c_bajo", Color(0.3, 0.3, 0.32))
		lm.set_shader_parameter("c_medio", Color(0.42, 0.42, 0.44))
		lm.set_shader_parameter("c_alto", Color(0.55, 0.55, 0.57))
		lm.set_shader_parameter("mar", 0.0)
		l.material_override = lm
		l.scale = Vector3.ONE * tam * 0.2
		l.position = mi.position + Vector3(-lado * tam * 0.9, tam * 0.3, tam * 0.5)
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(l)
		_moviles.append({"n": l, "v": 0.45, "giro": Vector3(0, 0.04, 0), "reaparece": false})


## Estructura lejana en silueta (astillero, ciudadela): casi negra, con contraluz de la atmósfera
func _estructura(tipo: String, num: int) -> void:
	var clave: String = ["imperio_astillero_grande", "marchitos_astillero_grande", "brotes_astillero_grande"][num % 3]
	if tipo == "ciudadela":
		clave = "cristal_ciudadela_anillo"
	if not Modelos.existe(clave):
		return
	var n := Modelos.instancia(clave, 30.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.03, 0.03, 0.04)
	mat.roughness = 0.9
	mat.rim_enabled = true
	mat.rim = 1.0
	mat.rim_tint = 0.8
	mat.emission_enabled = true
	mat.emission = (arte["atmos"] as Color) * 0.03
	for m in Modelos.mallas(n):
		(m as MeshInstance3D).material_override = mat
	n.position = GR.a3d(Vector2(GR.ANCHO * (0.2 if num % 2 == 0 else 0.8), -GR.ALTO * 0.35), -32.0)
	n.rotation_degrees = Vector3(12, randf_range(0, 360), 0)
	add_child(n)
	_moviles.append({"n": n, "v": 0.7, "giro": Vector3(0, 0.01, 0), "reaparece": true})


func _asteroides(n: int) -> void:
	var raiz := Node3D.new()
	add_child(raiz)
	var rocas := [Modelos.roca_malla(1), Modelos.roca_malla(2), Modelos.roca_malla(3)]
	var mat := Modelos.roca_material(0.55)
	var rc := GR.rect_plano(-18.0, 0.2)
	for i in n:
		var mi := MeshInstance3D.new()
		mi.mesh = rocas[i % 3]
		mi.material_override = mat
		var s := randf_range(0.3, 1.4)
		mi.scale = Vector3(s * randf_range(0.8, 1.3), s * randf_range(0.7, 1.0), s * randf_range(0.8, 1.2))
		var x := randf_range(rc.position.x, rc.end.x)
		var banda := x * 0.5 + randf_range(-5, 5)
		mi.position = Vector3(x, randf_range(-24, -12), banda)
		mi.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)
	raiz.position.z = rc.position.y - 10.0
	_moviles.append({"n": raiz, "v": 1.2, "giro": Vector3.ZERO, "reaparece": true, "hijos_giran": true})


func _ruinas(n: int, c: Color, cristal: bool) -> void:
	var raiz := Node3D.new()
	add_child(raiz)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.metallic = 0.3 if not cristal else 0.1
	mat.roughness = 0.6 if not cristal else 0.15
	if cristal:
		mat.albedo_color = c * 0.35
		mat.emission_enabled = true
		mat.emission = c * 0.08
	var cil := CylinderMesh.new()
	cil.top_radius = 0.0 if cristal else 0.35
	cil.bottom_radius = 0.4
	cil.height = 2.0
	cil.radial_segments = 6 if cristal else 4
	var rc := GR.rect_plano(-18.0, 0.2)
	for i in n:
		var mi := MeshInstance3D.new()
		mi.mesh = cil
		mi.material_override = mat
		mi.scale = Vector3.ONE * randf_range(0.5, 1.8)
		if cristal:
			mi.scale = Vector3(1, 2.2, 1) * randf_range(0.35, 1.1)
			var otra := MeshInstance3D.new()
			otra.mesh = cil
			otra.material_override = mat
			otra.rotation.x = PI
			otra.position.y = -2.0
			mi.add_child(otra)
		mi.position = Vector3(randf_range(rc.position.x, rc.end.x), randf_range(-26, -10), randf_range(rc.position.y, rc.end.y))
		mi.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)
	_moviles.append({"n": raiz, "v": 0.9, "giro": Vector3.ZERO, "reaparece": true, "hijos_giran": true})


func paso(dt: float, velocidad_px: float) -> void:
	desp += velocidad_px * dt
	if _cielo != null:
		_cielo.set_shader_parameter("desp", desp * 0.00012)
	for c in _capas:
		(c[0] as ShaderMaterial).set_shader_parameter("desp", desp * GR.zs() * float(c[1]) * 0.6)
	for g in _gases:
		(g[0] as ShaderMaterial).set_shader_parameter("desp", desp * GR.zs() * float(g[1]) * 0.6)
	var rc := GR.rect_plano(-20.0, 0.4)
	for m in _moviles:
		var n: Node3D = m["n"]
		n.position.z += float(m["v"]) * velocidad_px * GR.zs() * 0.03 * dt
		n.rotation += (m["giro"] as Vector3) * dt
		if m.get("hijos_giran", false):
			for h in n.get_children():
				(h as Node3D).rotate_y(dt * 0.2)
		if m["reaparece"] and n.position.z > rc.end.y + 40.0:
			n.position.z = rc.position.y - 40.0
