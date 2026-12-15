class_name Entrada
extends RefCounted
## Lectura de controles por jugador. Dispositivos: "teclado" (y, con un solo jugador, también el
## gamepad 0), "pad:N" (gamepad N). Teclado: flechas o WASD mover · Z o Espacio disparar ·
## X o C furia · Shift foco. Gamepad: stick o cruceta mover · A disparar · B o X furia ·
## gatillos u hombros foco · Start pausa.

const MUERTA := 0.25


static func pads() -> Array:
	return Input.get_connected_joypads()


static func _tecla(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)


static func leer(disp: String, tambien_pad0 := false) -> Dictionary:
	var mv := Vector2.ZERO
	var disparo := false
	var foco := false
	var furia := false
	if disp == "teclado":
		if _tecla(KEY_LEFT) or _tecla(KEY_A): mv.x -= 1
		if _tecla(KEY_RIGHT) or _tecla(KEY_D): mv.x += 1
		if _tecla(KEY_UP) or _tecla(KEY_W): mv.y -= 1
		if _tecla(KEY_DOWN) or _tecla(KEY_S): mv.y += 1
		disparo = _tecla(KEY_Z) or _tecla(KEY_SPACE)
		foco = _tecla(KEY_SHIFT)
		furia = _tecla(KEY_X) or _tecla(KEY_C)
		if tambien_pad0 and 0 in pads():
			var p := _pad(0)
			if p["mover"].length() > mv.length():
				mv = p["mover"]
			disparo = disparo or p["disparo"]
			foco = foco or p["foco"]
			furia = furia or p["furia"]
	elif disp.begins_with("pad:"):
		return _pad(int(disp.substr(4)))
	return {"mover": mv, "disparo": disparo, "foco": foco, "furia": furia}


static func _pad(d: int) -> Dictionary:
	var mv := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
	if mv.length() < MUERTA:
		mv = Vector2.ZERO
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT): mv.x = -1
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT): mv.x = 1
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP): mv.y = -1
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN): mv.y = 1
	var foco := Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.5 or Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.5 \
		or Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_SHOULDER) or Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER)
	return {"mover": mv, "disparo": Input.is_joy_button_pressed(d, JOY_BUTTON_A), "foco": foco,
		"furia": Input.is_joy_button_pressed(d, JOY_BUTTON_B) or Input.is_joy_button_pressed(d, JOY_BUTTON_X)}


## ¿Se pidió pausa? (Esc o Start de cualquier gamepad)
static func pausa() -> bool:
	if Input.is_physical_key_pressed(KEY_ESCAPE):
		return true
	for d in pads():
		if Input.is_joy_button_pressed(d, JOY_BUTTON_START):
			return true
	return false


## Disparo pulsado en este dispositivo (para entrar en la selección)
static func disparo(disp: String) -> bool:
	return bool(leer(disp)["disparo"])


## Añade gamepad y teclas a las acciones de interfaz (navegar menús con todo)
static func preparar_acciones() -> void:
	var extra := {
		"ui_accept": [_k(KEY_Z), _b(JOY_BUTTON_A)],
		"ui_cancel": [_k(KEY_X), _b(JOY_BUTTON_B)],
		"ui_up": [_k(KEY_W), _b(JOY_BUTTON_DPAD_UP), _ax(JOY_AXIS_LEFT_Y, -1.0)],
		"ui_down": [_k(KEY_S), _b(JOY_BUTTON_DPAD_DOWN), _ax(JOY_AXIS_LEFT_Y, 1.0)],
		"ui_left": [_k(KEY_A), _b(JOY_BUTTON_DPAD_LEFT), _ax(JOY_AXIS_LEFT_X, -1.0)],
		"ui_right": [_k(KEY_D), _b(JOY_BUTTON_DPAD_RIGHT), _ax(JOY_AXIS_LEFT_X, 1.0)],
	}
	for accion in extra:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)
		for ev in extra[accion]:
			if not InputMap.action_has_event(accion, ev):
				InputMap.action_add_event(accion, ev)


static func _k(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e


static func _b(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.device = -1
	return e


static func _ax(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	e.device = -1
	return e
