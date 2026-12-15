class_name Seleccion
extends Control
## Selección de 1 a 3 jugadores: cada uno entra pulsando disparo con su teclado o gamepad y elige
## raza y nave (el modelo gira en su recuadro). El jugador 1 elige además la dificultad.
## Arriba/abajo cambia de fila, izquierda/derecha cambia el valor, disparo avanza y confirma,
## furia o Esc vuelve.

signal listo(naves: Array, disps: Array, dificultad: String)
signal volver

const DIFS := ["asistido", "normal", "duro"]

var nivel := 1
var slots: Array = []          # {disp, raza, nave, fila, listo, panel, vista, modelo, ...}
var dif := 1
var _prev := {}
var _t := 0.0
var _espera := 0.3


func _ready() -> void:
	var t := Estilo.etiqueta("SELECCIÓN", 72)
	t.anchor_left = 0.05
	t.anchor_top = 0.04
	add_child(t)
	if nivel > 1:
		var nl := Estilo.etiqueta("NIVEL %02d" % nivel, 40, Estilo.NARANJA)
		nl.anchor_left = 0.05
		nl.anchor_top = 0.04
		nl.position = Vector2(420, 26)
		add_child(nl)
	for i in 3:
		slots.append({"disp": "", "raza": i % 3, "nave": 0, "fila": 0, "listo": false})
		_hueco(i)


func _dispositivos() -> Array:
	var d := ["teclado"]
	for p in Entrada.pads():
		d.append("pad:%d" % p)
	return d


func _estado(disp: String) -> Dictionary:
	var e := Entrada.leer(disp)
	var mv: Vector2 = e["mover"]
	var cancelar := bool(e["furia"])
	if disp == "teclado":
		cancelar = cancelar or Input.is_physical_key_pressed(KEY_ESCAPE)
	return {"arriba": mv.y < -0.5, "abajo": mv.y > 0.5, "izq": mv.x < -0.5, "der": mv.x > 0.5,
		"ok": bool(e["disparo"]) or (disp == "teclado" and Input.is_physical_key_pressed(KEY_ENTER)), "no": cancelar}


func _slot_de(disp: String) -> int:
	for i in slots.size():
		if slots[i]["disp"] == disp:
			return i
	return -1


func _entrar(disp: String) -> void:
	for i in slots.size():
		if slots[i]["disp"] == "":
			slots[i]["disp"] = disp
			slots[i]["fila"] = 0
			slots[i]["listo"] = false
			_crear_panel(i)
			Sfx.play("ui_ok")
			return


func _filas(i: int) -> Array:
	return ["raza", "nave", "dif", "listo"] if i == 0 else ["raza", "nave", "listo"]


func _process(dt: float) -> void:
	_t += dt
	_espera -= dt
	for d in _dispositivos():
		var e := _estado(d)
		var antes: Dictionary = _prev.get(d, {})
		_prev[d] = e
		if _espera > 0.0:
			continue
		var pulso := func(k: String) -> bool: return e[k] and not antes.get(k, true)
		var i := _slot_de(d)
		if i < 0:
			# un gamepad (o el teclado) que no está dentro entra con disparo; con un solo jugador el
			# gamepad 0 también controla al jugador 1
			if pulso.call("ok"):
				_entrar(d)
			elif pulso.call("no") and _contar() == 0:
				volver.emit()
				return
			continue
		var s: Dictionary = slots[i]
		var filas := _filas(i)
		if pulso.call("no"):
			if s["listo"]:
				s["listo"] = false
			elif int(s["fila"]) > 0:
				s["fila"] = int(s["fila"]) - 1
			elif i == 0:
				volver.emit()
				return
			else:
				_salir(i)
			Sfx.play("ui_mover")
			_refrescar()
			continue
		if s["listo"]:
			continue
		if pulso.call("arriba"):
			s["fila"] = maxi(0, int(s["fila"]) - 1)
			Sfx.play("ui_mover")
		if pulso.call("abajo"):
			s["fila"] = mini(filas.size() - 1, int(s["fila"]) + 1)
			Sfx.play("ui_mover")
		var paso := 0
		if pulso.call("izq"):
			paso = -1
		if pulso.call("der"):
			paso = 1
		if paso != 0:
			match filas[int(s["fila"])]:
				"raza":
					s["raza"] = posmod(int(s["raza"]) + paso, 3)
					_cambiar_modelo(i)
				"nave":
					s["nave"] = posmod(int(s["nave"]) + paso, 2)
					_cambiar_modelo(i)
				"dif":
					dif = posmod(dif + paso, 3)
			Sfx.play("ui_mover")
		if pulso.call("ok"):
			if filas[int(s["fila"])] == "listo":
				s["listo"] = true
				Sfx.play("ui_ok")
				_quizas_empezar()
			else:
				s["fila"] = int(s["fila"]) + 1
				Sfx.play("ui_mover")
		_refrescar()
	for s in slots:
		if s.has("modelo") and is_instance_valid(s["modelo"]):
			(s["modelo"] as Node3D).rotation.y = _t * 0.8


func _contar() -> int:
	var n := 0
	for s in slots:
		if s["disp"] != "":
			n += 1
	return n


func _salir(i: int) -> void:
	if slots[i].has("panel") and is_instance_valid(slots[i]["panel"]):
		slots[i]["panel"].queue_free()
	slots[i] = {"disp": "", "raza": i % 3, "nave": 0, "fila": 0, "listo": false}
	_hueco(i)


## Recuadro vacío de un jugador que aún no entró
func _hueco(i: int) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Estilo.bloque(Color(0, 0, 0, 0.35), Color(Estilo.TINTA, 0.12), 2))
	p.anchor_left = 0.05 + i * 0.31
	p.anchor_right = p.anchor_left + 0.29
	p.anchor_top = 0.18
	p.anchor_bottom = 0.94
	add_child(p)
	var cab := Estilo.etiqueta("J%d" % (i + 1), 44, Color(Estilo.TINTA, 0.25))
	cab.position = Vector2(18, 10)
	p.add_child(cab)
	slots[i]["hueco"] = p


func _quizas_empezar() -> void:
	var naves: Array = []
	var disps: Array = []
	for s in slots:
		if s["disp"] == "":
			continue
		if not s["listo"]:
			return
		naves.append(_nave(s))
		disps.append(s["disp"])
	if naves.is_empty():
		return
	set_process(false)
	listo.emit(naves, disps, DIFS[dif])


func _nave(s: Dictionary) -> String:
	return Jugador.POR_RAZA[GR.RAZAS[int(s["raza"])]][int(s["nave"])]


# ---------------------------------------------------------------- dibujo

func _crear_panel(i: int) -> void:
	var s: Dictionary = slots[i]
	if s.has("hueco") and is_instance_valid(s["hueco"]):
		s["hueco"].queue_free()
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Estilo.panel(GR.UI_COLOR[GR.RAZAS[int(s["raza"])]]))
	p.anchor_left = 0.05 + i * 0.31
	p.anchor_right = p.anchor_left + 0.29
	p.anchor_top = 0.18
	p.anchor_bottom = 0.94
	add_child(p)
	s["panel"] = p
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.anchor_right = 1.0
	cont.anchor_bottom = 0.5
	cont.offset_top = 60
	p.add_child(cont)
	var vista := SubViewport.new()
	vista.own_world_3d = true
	vista.transparent_bg = true
	cont.add_child(vista)
	var mundo := Node3D.new()
	vista.add_child(mundo)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-45, -30, 0)
	luz.light_energy = 1.5
	mundo.add_child(luz)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.36, 0.42)
	var we := WorldEnvironment.new()
	we.environment = env
	mundo.add_child(we)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 3.2, 4.2)
	cam.rotation_degrees = Vector3(-37, 0, 0)
	cam.fov = 40
	mundo.add_child(cam)
	s["mundo"] = mundo
	var caja := VBoxContainer.new()
	caja.anchor_top = 0.52
	caja.anchor_right = 1.0
	caja.anchor_bottom = 1.0
	caja.offset_left = 18
	caja.offset_right = -18
	caja.add_theme_constant_override("separation", 6)
	p.add_child(caja)
	s["filas"] = []
	for f in _filas(i):
		var l := Estilo.etiqueta("", 34)
		l.custom_minimum_size.y = 50
		caja.add_child(l)
		s["filas"].append(l)
	var cab := Estilo.etiqueta("J%d" % (i + 1), 44)
	cab.position = Vector2(18, 10)
	p.add_child(cab)
	s["cab"] = cab
	_cambiar_modelo(i)
	_refrescar()


func _cambiar_modelo(i: int) -> void:
	var s: Dictionary = slots[i]
	if not s.has("mundo"):
		return
	if s.has("modelo") and is_instance_valid(s["modelo"]):
		s["modelo"].queue_free()
	var nave := _nave(s)
	var m := Modelos.instancia(nave, float(Jugador.NAVES[nave]["tam"]) * 1.25)
	(s["mundo"] as Node3D).add_child(m)
	s["modelo"] = m
	var p: Panel = s["panel"]
	p.add_theme_stylebox_override("panel", Estilo.panel(GR.UI_COLOR[GR.RAZAS[int(s["raza"])]]))


func _refrescar() -> void:
	for i in slots.size():
		var s: Dictionary = slots[i]
		if s["disp"] == "" or not s.has("filas"):
			continue
		var filas := _filas(i)
		var raza: String = GR.RAZAS[int(s["raza"])]
		for k in filas.size():
			var l: Label = s["filas"][k]
			var activo: bool = k == int(s["fila"]) and not s["listo"]
			var txt := ""
			match filas[k]:
				"raza": txt = GR.NOMBRE_RAZA[raza]
				"nave": txt = Jugador.NOMBRES[_nave(s)]
				"dif": txt = String(DIFS[dif]).to_upper()
				"listo": txt = "LISTO" if s["listo"] else "ACEPTAR"
			l.text = ("◀  %s  ▶" % txt) if activo and filas[k] != "listo" else txt
			var col := Estilo.TINTA if activo else Estilo.TENUE
			if filas[k] == "listo" and s["listo"]:
				col = GR.UI_COLOR[raza]
			elif filas[k] == "raza":
				col = GR.UI_COLOR[raza] if activo else Color(GR.UI_COLOR[raza], 0.7)
			l.add_theme_color_override("font_color", col)
