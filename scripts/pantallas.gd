class_name FondoMenu
extends Control
## Fondo vivo de los menús: el espacio del nivel 1 bajando y tres naves (una por raza) que cruzan
## despacio con su estela. Oscurecido a la izquierda para que el menú se lea.

var _vista: SubViewport
var _fondo: Fondo
var _naves: Array = []
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cont)
	_vista = SubViewport.new()
	_vista.own_world_3d = true
	cont.add_child(_vista)
	var mundo := Node3D.new()
	_vista.add_child(mundo)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0.01)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.32, 0.4)
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	mundo.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -30, 0)
	sol.light_energy = 1.3
	mundo.add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = GR.ALTO * GR.zs() * 0.8
	cam.rotation_degrees = Vector3(-GR.PITCH, 0, 0)
	cam.position = Vector3(0, sin(deg_to_rad(GR.PITCH)), cos(deg_to_rad(GR.PITCH))) * 80.0
	cam.far = 300.0
	mundo.add_child(cam)
	_fondo = Fondo.new()
	_fondo.cantidad = 0.8
	mundo.add_child(_fondo)
	_fondo.armar(Niveles.FONDOS[11], 12)
	var naves := [["heraldo", 2.6, Vector3(9, 0, 6)], ["osario", 3.6, Vector3(15, 1, -4)], ["tronco", 3.6, Vector3(4, 0, -12)]]
	for n in naves:
		var m := Modelos.instancia(n[0], n[1])
		m.position = n[2]
		mundo.add_child(m)
		_naves.append([m, n[2]])
	var sombra := ColorRect.new()
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0, 0, 0, 0.88), Color(0, 0, 0, 0.1)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	var tr := TextureRect.new()
	tr.texture = gt
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)


func _process(dt: float) -> void:
	_t += dt
	_fondo.paso(dt, 60.0)
	for i in _naves.size():
		var m: Node3D = _naves[i][0]
		var base: Vector3 = _naves[i][1]
		m.position = base + Vector3(sin(_t * 0.4 + i) * 1.2, 0, cos(_t * 0.3 + i * 2.0) * 1.5)
		m.rotation.z = sin(_t * 0.5 + i) * 0.25
