class_name Fondo
extends Node3D
## Fondo con profundidad que baja con el scroll, propio de cada nivel (Niveles.FONDOS):
##   cielo pintado oscurecido y desaturado + gas propio · tres capas de estrellas con paralaje ·
##   planeta (roca, ciudad, hielo, lava, oscuro) · cinturón de asteroides · sol de gas · nebulosa ·
##   ruinas de basalto · esquirlas de cristal · vórtice (nivel final).
## Todo va bajo el plano del juego y más oscuro que las balas.

const ESTRELLAS := preload("res://shaders/estrellas.gdshader")

var desp := 0.0                  # px recorridos
var _cielo: ShaderMaterial
var _capas: Array = []           # [ShaderMaterial, factor]
var _moviles: Array = []         # {n: Node3D, v: float (unidades/s), giro: Vector3, reaparece: bool}
var cantidad := 1.0
var datos: Dictionary = {}


func armar(d: Dictionary, num: int) -> void:
	datos = d
	for c in get_children():
		c.queue_free()
	_capas.clear()
	_moviles.clear()
	var ancho := GR.ANCHO * GR.K
	var alto := GR.ALTO * GR.zs()
	# cielo
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(ancho * 2.2, alto * 2.2)
	q.mesh = pm
	_cielo = ShaderMaterial.new()
	_cielo.shader = load("res://shaders/fondo_cielo.gdshader")
	var tex := _textura("res://arte/fondos/cielo_%d.jpg" % int(d.get("cielo", 1)))
	if tex != null:
		_cielo.set_shader_parameter("cielo", tex)
	_cielo.set_shader_parameter("tinte", d.get("tinte", Color.WHITE))
	_cielo.set_shader_parameter("gas_a", d.get("gas_a", Color(0.1, 0.05, 0.2)))
	_cielo.set_shader_parameter("gas_b", d.get("gas_b", Color(0.03, 0.1, 0.2)))
	_cielo.set_shader_parameter("semilla", float(num) * 3.7)
	_cielo.set_shader_parameter("escala_u", 0.75)
	# color con dirección de arte por nivel (más vivo que antes, pero por debajo de las balas)
	_cielo.set_shader_parameter("brillo", 0.68)
	_cielo.set_shader_parameter("satura", 1.15)
	_cielo.set_shader_parameter("gas", 0.85)
	_cielo.render_priority = -10
	q.material_override = _cielo
	q.position = Vector3(0, -60, 0)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	# nebulosa / vórtice / sol
	if d.has("nebulosa"):
		_nebulosa(d["nebulosa"], Vector3(randf_range(-6, 6), -45, -10), 28.0, 0.35, 0.8, false)
	if d.get("vortice", false):
		_nebulosa(Color(0.35, 0.3, 1.0), Vector3(0, -44, 0), 46.0, 0.5, 0.25, true)
	if d.has("sol"):
		var sol := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(2, 2)
		sol.mesh = sq
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/gas_luz.gdshader")
		sol.material_override = sm
		sol.set_instance_shader_parameter("tinte", (d["sol"] as Color) * 0.55)
		sol.set_instance_shader_parameter("estado", Vector4(0.0, 0.3, 1, 1.0))
		sol.scale = Vector3.ONE * 14.0
		sol.position = Vector3(9, -50, -alto * 0.7)
		add_child(sol)
		_moviles.append({"n": sol, "v": 0.18, "giro": Vector3.ZERO, "reaparece": false})
	# estrellas: tres capas
	var cs := [[260, 0.06, 0.25], [160, 0.1, 0.5], [70, 0.14, 0.9]]
	for i in 3:
		_estrellas(int(cs[i][0] * cantidad), float(cs[i][1]), float(cs[i][2]), -40.0 + i * 6.0, alto * 1.6)
	# planeta
	if d.has("planeta"):
		_planeta(String(d["planeta"]), d.has("luna"))
	if d.get("asteroides", false):
		_asteroides(int((120 if d.get("densos", false) else 60) * cantidad))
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


func _estrellas(n: int, tam: float, brillo: float, y: float, alto: float) -> void:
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
	var ancho := GR.ANCHO * GR.K * 1.3
	for i in n:
		var s := tam * randf_range(0.6, 1.6)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, 1, s)), Vector3(randf_range(-ancho * 0.5, ancho * 0.5), y, randf_range(-alto * 0.5, alto * 0.5))))
		mm.set_instance_color(i, tintes[randi() % tintes.size()] * randf_range(0.5, 1.0))
		mm.set_instance_custom_data(i, Color(randf() * 10.0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = ESTRELLAS
	m.set_shader_parameter("alto", alto)
	m.set_shader_parameter("brillo", brillo)
	m.render_priority = -8
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3(-100, -100, -100), Vector3(200, 200, 200))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_capas.append([m, brillo * 0.5 + 0.1])


func _planeta(tipo: String, luna: bool) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 48
	s.rings = 24
	mi.mesh = s
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/planet.gdshader")
	m.set_shader_parameter("seed", randf() * 9.0 + 1.0)
	m.set_shader_parameter("to_sun", Vector3(-0.6, 0.6, -0.4))
	m.set_shader_parameter("dim", 0.6)
	m.set_shader_parameter("ice", Color(0.45, 0.48, 0.55))
	match tipo:
		"roca":
			m.set_shader_parameter("sea_level", 0.2)
			m.set_shader_parameter("land_low", Color(0.3, 0.22, 0.16))
			m.set_shader_parameter("land_mid", Color(0.42, 0.33, 0.24))
			m.set_shader_parameter("land_high", Color(0.5, 0.44, 0.38))
			m.set_shader_parameter("city_amount", 0.0)
		"ciudad":
			m.set_shader_parameter("city_amount", 1.5)
		"hielo":
			m.set_shader_parameter("ice_latitude", 0.25)
			m.set_shader_parameter("city_amount", 0.0)
		"lava":
			m.set_shader_parameter("lava", 1.0)
		"oscuro":
			m.set_shader_parameter("sea_level", 0.0)
			m.set_shader_parameter("land_low", Color(0.05, 0.06, 0.06))
			m.set_shader_parameter("land_mid", Color(0.08, 0.1, 0.09))
			m.set_shader_parameter("land_high", Color(0.1, 0.16, 0.13))
			m.set_shader_parameter("city_amount", 0.0)
	mi.material_override = m
	var tam := randf_range(13.0, 18.0)
	mi.scale = Vector3.ONE * tam
	var lado := -1.0 if randf() < 0.5 else 1.0
	mi.position = Vector3(lado * randf_range(9, 13), -38, -GR.ALTO * GR.zs() * 0.55)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_moviles.append({"n": mi, "v": 0.45, "giro": Vector3(0, 0.03, 0), "reaparece": false})
	if luna:
		var l := mi.duplicate() as MeshInstance3D
		l.scale = Vector3.ONE * tam * 0.22
		l.position = mi.position + Vector3(-lado * 9.0, 4, 6)
		add_child(l)
		_moviles.append({"n": l, "v": 0.6, "giro": Vector3(0, 0.05, 0), "reaparece": false})


func _asteroides(n: int) -> void:
	var raiz := Node3D.new()
	add_child(raiz)
	var roca := SphereMesh.new()
	roca.radius = 0.5
	roca.height = 1.0
	roca.radial_segments = 6
	roca.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.18, 0.16)
	mat.roughness = 0.95
	for i in n:
		var mi := MeshInstance3D.new()
		mi.mesh = roca
		mi.material_override = mat
		var s := randf_range(0.2, 1.1)
		mi.scale = Vector3(s * randf_range(0.7, 1.4), s * randf_range(0.6, 1.0), s * randf_range(0.7, 1.3))
		var x := randf_range(-20, 20)
		var banda := x * 0.6 + randf_range(-5, 5)
		mi.position = Vector3(x, randf_range(-24, -12), banda)
		mi.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)
	raiz.position.z = -GR.ALTO * GR.zs() * 1.3
	_moviles.append({"n": raiz, "v": 1.2, "giro": Vector3.ZERO, "reaparece": true, "hijos_giran": true})


func _ruinas(n: int, c: Color, cristal: bool) -> void:
	var raiz := Node3D.new()
	add_child(raiz)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.metallic = 0.3 if not cristal else 0.1
	mat.roughness = 0.6 if not cristal else 0.15
	if cristal:
		# esquirlas oscuras de doble punta: fondo, nunca más brillantes que las balas
		mat.albedo_color = c * 0.35
		mat.emission_enabled = true
		mat.emission = c * 0.08
	var cil := CylinderMesh.new()
	cil.top_radius = 0.0 if cristal else 0.35
	cil.bottom_radius = 0.4
	cil.height = 2.0
	cil.radial_segments = 6 if cristal else 4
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
		mi.position = Vector3(randf_range(-18, 18), randf_range(-26, -10), randf_range(-40, 40))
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
	var alto := GR.ALTO * GR.zs()
	for m in _moviles:
		var n: Node3D = m["n"]
		n.position.z += float(m["v"]) * velocidad_px * GR.zs() * 0.03 * dt
		n.rotation += (m["giro"] as Vector3) * dt
		if m.get("hijos_giran", false):
			for h in n.get_children():
				(h as Node3D).rotate_y(dt * 0.2)
		if m["reaparece"] and n.position.z > alto * 1.4:
			n.position.z = -alto * 1.4
