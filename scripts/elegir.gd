class_name Elegir
extends Control
## Selección de un jugador en tres pasos imposibles de fallar: FACCIÓN → NAVE → DIFICULTAD.
## El modelo de lo resaltado se ve grande, iluminado y girando al centro, con el fondo teñido del
## color de la facción. Flechas/WASD o cruceta/stick cambian, Enter/Espacio/Z o A confirman,
## Esc/X o B vuelven, y el ratón elige con clic. Todo pasa por `accion()` (las pruebas la usan).

signal listo(naves: Array, disps: Array, dificultad: String)
signal volver

const PASOS := ["faccion", "nave", "dificultad"]
const DIFS := ["asistido", "normal", "duro"]
const NOMBRE_DIF := {"asistido": "ASISTIDO", "normal": "NORMAL", "duro": "DURO"}

var nivel := 1
var paso := 0
var sel := [0, 0, 1]                  # índice elegido en cada paso
var raza := "imperio"
var nave := "heraldo"
var _tarjetas: Array = []             # Control por opción del paso actual
var _titulo: Label
var _nombre: Label
var _velo: ColorRect
var _mundo: Node3D
var _modelo: Node3D
var _clave_modelo := ""
var _t := 0.0
var _bloqueo := 0.2


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	# arranca en la última nave elegida
	var ultima := Datos.ultima_nave
	for r in GR.RAZAS.size():
		var naves: Array = Jugador.POR_RAZA[GR.RAZAS[r]]
		if ultima in naves:
			sel[0] = r
			sel[1] = naves.find(ultima)
	sel[2] = maxi(0, DIFS.find(Datos.ultima_dificultad))
	_velo = ColorRect.new()
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_velo)
	_armar_vista()
	_titulo = Estilo.etiqueta("", 30, Estilo.TINTA, Estilo.fino())
	_titulo.anchor_left = 0.5
	_titulo.anchor_right = 0.5
	_titulo.anchor_top = 0.06
	_titulo.offset_left = -400
	_titulo.offset_right = 400
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_titulo)
	_nombre = Estilo.etiqueta("", 96)
	_nombre.anchor_left = 0.5
	_nombre.anchor_right = 0.5
	_nombre.anchor_top = 0.6
	_nombre.offset_left = -600
	_nombre.offset_right = 600
	_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_nombre)
	_mostrar_paso()


func _armar_vista() -> void:
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.set_anchors_preset(Control.PRESET_FULL_RECT)
	cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cont)
	var vista := SubViewport.new()
	vista.own_world_3d = true
	vista.transparent_bg = true
	vista.msaa_3d = Viewport.MSAA_4X
	cont.add_child(vista)
	_mundo = Node3D.new()
	vista.add_child(_mundo)
	var clave := DirectionalLight3D.new()
	clave.rotation_degrees = Vector3(-40, -35, 0)
	clave.light_energy = 1.4
	_mundo.add_child(clave)
	var contra := DirectionalLight3D.new()
	contra.name = "Contra"
	contra.rotation_degrees = Vector3(-15, 165, 0)
	contra.light_energy = 1.6
	_mundo.add_child(contra)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.31, 0.38)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	_mundo.add_child(we)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.4, 6.2)
	cam.rotation_degrees = Vector3(-21, 0, 0)
	cam.fov = 34
	_mundo.add_child(cam)


func _opciones() -> Array:
	match PASOS[paso]:
		"faccion":
			return GR.RAZAS
		"nave":
			return Jugador.POR_RAZA[raza]
		_:
			return DIFS


func _mostrar_paso() -> void:
	for t in _tarjetas:
		t.queue_free()
	_tarjetas.clear()
	var ops := _opciones()
	sel[paso] = clampi(sel[paso], 0, ops.size() - 1)
	_titulo.text = ["FACCIÓN", "NAVE", "DIFICULTAD"][paso]
	var ancho := 300.0 if ops.size() == 3 else 380.0
	var hueco := 28.0
	var total := ops.size() * ancho + (ops.size() - 1) * hueco
	for i in ops.size():
		var t := Button.new()
		t.flat = true
		t.focus_mode = Control.FOCUS_NONE
		t.anchor_left = 0.5
		t.anchor_right = 0.5
		t.anchor_top = 0.8
		t.anchor_bottom = 0.8
		t.offset_left = -total * 0.5 + i * (ancho + hueco)
		t.offset_right = t.offset_left + ancho
		t.offset_top = 0
		t.offset_bottom = 96
		var vacio := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			t.add_theme_stylebox_override(st, vacio)
		var lab := Estilo.etiqueta(_texto(ops[i]), 44)
		lab.set_anchors_preset(Control.PRESET_FULL_RECT)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.add_child(lab)
		var idx := i
		t.mouse_entered.connect(func() -> void:
			if sel[paso] != idx:
				sel[paso] = idx
				Sfx.play("ui_mover")
				_refrescar())
		t.pressed.connect(func() -> void:
			sel[paso] = idx
			accion("aceptar"))
		t.draw.connect(_dibujar_tarjeta.bind(t, idx))
		add_child(t)
		# entrada suave desde abajo
		t.modulate.a = 0.0
		t.position.y += 30
		var tw := create_tween()
		tw.tween_interval(0.04 * i)
		tw.tween_property(t, "modulate:a", 1.0, 0.22)
		tw.parallel().tween_property(t, "position:y", t.position.y - 30, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tarjetas.append(t)
	_refrescar()


func _texto(op: String) -> String:
	match PASOS[paso]:
		"faccion":
			return GR.NOMBRE_RAZA[op]
		"nave":
			return Jugador.NOMBRES[op]
		_:
			return NOMBRE_DIF[op]


func _color() -> Color:
	return GR.UI_COLOR[raza]


func _dibujar_tarjeta(t: Button, i: int) -> void:
	var on: bool = sel[paso] == i
	var c: Color = _color() if PASOS[paso] != "faccion" else GR.UI_COLOR[GR.RAZAS[i]]
	var r := Rect2(Vector2.ZERO, t.size)
	if on:
		t.draw_rect(r, Color(c, 0.22))
		t.draw_rect(Rect2(0, r.size.y - 6, r.size.x, 6), c)
	else:
		t.draw_rect(Rect2(0, r.size.y - 2, r.size.x, 2), Color(1, 1, 1, 0.18))
	(t.get_child(0) as Label).add_theme_color_override("font_color", Color.WHITE if on else Color(Estilo.TINTA, 0.55))


func _refrescar() -> void:
	var ops := _opciones()
	match PASOS[paso]:
		"faccion":
			raza = ops[sel[0]]
			nave = Jugador.POR_RAZA[raza][0]
		"nave":
			nave = ops[sel[1]]
	_nombre.text = Jugador.NOMBRES[nave] if paso >= 1 else GR.NOMBRE_RAZA[raza]
	_nombre.add_theme_color_override("font_color", _color())
	var c := _color()
	var tw := create_tween()
	tw.tween_property(_velo, "color", Color(c.r * 0.22, c.g * 0.22, c.b * 0.22, 0.55), 0.3)
	var contra := _mundo.get_node_or_null("Contra") as DirectionalLight3D
	if contra != null:
		contra.light_color = c
	_poner_modelo(nave if paso >= 1 else Jugador.POR_RAZA[raza][0])
	for t in _tarjetas:
		t.queue_redraw()


func _poner_modelo(clave: String) -> void:
	if clave == _clave_modelo:
		return
	_clave_modelo = clave
	if _modelo != null and is_instance_valid(_modelo):
		_modelo.queue_free()
	var tam := 3.6 if clave in ["heraldo", "carronero", "semilla"] else 4.4
	_modelo = Modelos.instancia(clave, tam)
	_mundo.add_child(_modelo)
	_modelo.scale = Vector3.ONE * 0.7
	create_tween().tween_property(_modelo, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(dt: float) -> void:
	_t += dt
	_bloqueo -= dt
	if _modelo != null and is_instance_valid(_modelo):
		_modelo.rotation = Vector3(0.25 + sin(_t * 0.7) * 0.08, _t * 0.6, sin(_t * 0.9) * 0.1)


func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or _bloqueo > 0.0:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match (ev as InputEventKey).physical_keycode:
			KEY_LEFT, KEY_A, KEY_UP, KEY_W:
				accion("izquierda")
			KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S:
				accion("derecha")
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_Z:
				accion("aceptar")
			KEY_ESCAPE, KEY_X, KEY_BACKSPACE:
				accion("volver")
			_:
				return
		get_viewport().set_input_as_handled()
	elif ev is InputEventJoypadButton and ev.pressed:
		match (ev as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP:
				accion("izquierda")
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN:
				accion("derecha")
			JOY_BUTTON_A, JOY_BUTTON_START:
				accion("aceptar")
			JOY_BUTTON_B, JOY_BUTTON_BACK:
				accion("volver")
	elif ev is InputEventJoypadMotion and absf(ev.axis_value) > 0.6 and ev.axis == JOY_AXIS_LEFT_X:
		accion("izquierda" if ev.axis_value < 0 else "derecha")
		_bloqueo = 0.22


## Un paso de navegación: izquierda · derecha · aceptar · volver
func accion(a: String) -> void:
	var ops := _opciones()
	match a:
		"izquierda":
			sel[paso] = (sel[paso] - 1 + ops.size()) % ops.size()
			Sfx.play("ui_mover")
			_refrescar()
		"derecha":
			sel[paso] = (sel[paso] + 1) % ops.size()
			Sfx.play("ui_mover")
			_refrescar()
		"aceptar":
			Sfx.play("ui_ok")
			_refrescar()
			if paso < PASOS.size() - 1:
				paso += 1
				if paso == 1:
					sel[1] = clampi(sel[1], 0, 1)
				_mostrar_paso()
			else:
				var dif: String = DIFS[sel[2]]
				Datos.ultima_nave = nave
				Datos.ultima_dificultad = dif
				Datos.guardar_opciones()
				listo.emit([nave], ["teclado"], dif)
		"volver":
			Sfx.play("ui_mover")
			if paso == 0:
				volver.emit()
			else:
				paso -= 1
				_mostrar_paso()
