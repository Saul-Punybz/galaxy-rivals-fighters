class_name Sfx
extends RefCounted
## Sonido hecho por código (estilo sfxr, adaptado de Frontera): cada efecto se sintetiza la
## primera vez que se pide (corto, 22 kHz, mono) y se guarda. Tope de voces y separación mínima
## entre repeticiones. Música: una pista corta por nivel (bajo + arpegio) que se genera en la
## pantalla de carga y se repite en bucle a volumen bajo.

const RATE := 22050
const MAX_VOCES := 16
const MIN_GAP := {"tiro_imperio": 0.07, "tiro_marchitos": 0.09, "tiro_brotes": 0.06, "tiro_enemigo": 0.09,
	"impacto": 0.045, "boom": 0.06, "boom_grande": 0.2, "recoger": 0.05, "roce": 0.05, "furia": 0.5, "aviso": 0.8,
	"golpe": 0.3, "injerto": 0.2, "ui_mover": 0.04, "ui_ok": 0.06, "rayo": 0.2, "fase": 0.5, "escudo": 0.3, "alarma": 1.0}
const VOL := {"tiro_imperio": -22.0, "tiro_marchitos": -22.0, "tiro_brotes": -24.0, "tiro_enemigo": -25.0,
	"impacto": -24.0, "boom": -13.0, "boom_grande": -6.0, "recoger": -16.0, "roce": -22.0, "furia": -6.0, "aviso": -9.0,
	"golpe": -6.0, "injerto": -10.0, "ui_mover": -22.0, "ui_ok": -14.0, "rayo": -18.0, "fase": -8.0, "escudo": -10.0, "alarma": -14.0}

static var _cache := {}
static var _ultimo := {}
static var _voces: Array = []
static var activo := true
static var volumen_efectos := 0.8
static var volumen_musica := 0.5
static var _musica: AudioStreamPlayer
static var _pistas := {}


static func _stream(nombre: String) -> AudioStreamWAV:
	if _cache.has(nombre):
		return _cache[nombre]
	var s := PackedFloat32Array()
	match nombre:
		"tiro_imperio": s = _barrido(0.09, 1100.0, 380.0, "cuadrada")
		"tiro_marchitos": s = _barrido(0.12, 520.0, 260.0, "seno", 30.0)
		"tiro_brotes": s = _barrido(0.05, 1800.0, 900.0, "cuadrada")
		"tiro_enemigo": s = _barrido(0.08, 700.0, 300.0, "seno")
		"impacto": s = _ruido(0.05, 0.9)
		"boom": s = _ruido(0.5, 0.6)
		"boom_grande": s = _ruido(1.4, 0.85)
		"recoger": s = _barrido(0.12, 600.0, 1500.0, "seno")
		"roce": s = _barrido(0.04, 2600.0, 2200.0, "seno")
		"furia": s = _barrido(0.9, 90.0, 900.0, "cuadrada", 12.0)
		"aviso": s = _pitidos([520.0, 390.0, 520.0, 390.0], 0.16)
		"golpe": s = _ruido(0.6, 0.4)
		"injerto": s = _pitidos([660.0, 880.0, 1320.0], 0.07)
		"ui_mover": s = _barrido(0.03, 2000.0, 1700.0, "seno")
		"ui_ok": s = _barrido(0.09, 700.0, 1500.0, "cuadrada")
		"rayo": s = _barrido(0.35, 300.0, 120.0, "cuadrada", 40.0)
		"fase": s = _barrido(0.7, 1400.0, 200.0, "seno", 8.0)
		"escudo": s = _pitidos([1200.0, 800.0], 0.06)
		"alarma": s = _barrido(0.28, 150.0, 105.0, "cuadrada", 10.0)
	var w := _wav(s, RATE)
	_cache[nombre] = w
	return w


static func _wav(s: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(s.size() * 2)
	for i in s.size():
		data.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


static func _barrido(dur: float, f0: float, f1: float, onda: String, tremolo := 0.0) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		ph += lerpf(f0, f1, t) / RATE
		var v := sin(ph * TAU)
		if onda == "cuadrada":
			v = 0.55 * signf(v) + 0.45 * v
		var env := (1.0 - t) * minf(1.0, float(i) / 40.0)
		if tremolo > 0.0:
			env *= 0.65 + 0.35 * sin(t * dur * tremolo * TAU)
		out[i] = v * env * 0.7
	return out


static func _ruido(dur: float, prof: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(dur * 1000.0 + prof * 100.0)
	for i in n:
		var t := float(i) / n
		lp += (rng.randf_range(-1.0, 1.0) - lp) * lerpf(0.5, 0.02, sqrt(t)) * prof
		var golpe := sin(float(i) / RATE * TAU * lerpf(90.0, 35.0, t)) * (1.0 - t) * 0.6
		out[i] = (lp * 1.8 + golpe) * pow(1.0 - t, 2.2) * minf(1.0, float(i) / 30.0)
	return out


static func _pitidos(fs: Array, cada: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for f in fs:
		var n := int(cada * RATE)
		for i in n:
			var t := float(i) / n
			out.append(sin(float(i) / RATE * TAU * float(f)) * minf(1.0, t * 20.0) * minf(1.0, (1.0 - t) * 10.0) * 0.5)
	return out


static func play(nombre: String) -> void:
	if not activo or volumen_efectos <= 0.01 or DisplayServer.get_name() == "headless":
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var ahora := Time.get_ticks_msec() / 1000.0
	if ahora - float(_ultimo.get(nombre, -10.0)) < float(MIN_GAP.get(nombre, 0.05)):
		return
	_ultimo[nombre] = ahora
	_voces = _voces.filter(func(v) -> bool: return is_instance_valid(v) and v.playing)
	if _voces.size() >= MAX_VOCES:
		return
	var p := AudioStreamPlayer.new()
	p.stream = _stream(nombre)
	p.volume_db = float(VOL.get(nombre, -12.0)) + linear_to_db(volumen_efectos)
	p.pitch_scale = randf_range(0.94, 1.06)
	# si la raíz está armando sus hijos (arranque), se agrega diferido y suena al entrar
	p.autoplay = true
	p.finished.connect(p.queue_free)
	tree.root.add_child.call_deferred(p)
	_voces.append(p)


# ---------------------------------------------------------------- música

## Pista simple por nivel: bajo pulsante + arpegio, 8 compases a 16 kHz. Semilla = número de nivel.
static func pista(semilla: int) -> AudioStreamWAV:
	if _pistas.has(semilla):
		return _pistas[semilla]
	var rate := 16000
	var escalas := [[0, 3, 5, 7, 10], [0, 2, 3, 7, 8], [0, 3, 7, 8, 10], [0, 2, 5, 7, 9]]
	var esc: Array = escalas[semilla % escalas.size()]
	var raiz := 41.2 * pow(2.0, float(semilla % 5) / 12.0)      # Mi grave y vecinos
	var bpm := 112.0 + float(semilla % 4) * 8.0
	var paso := 60.0 / bpm / 4.0                                   # semicorchea
	var progresion := [0, 0, 5, 3] if semilla % 2 == 0 else [0, 3, 0, 7]
	var pasos := 16 * 8
	var n := int(pasos * paso * rate)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla * 977 + 13
	var arp: Array = []
	for i in 16:
		arp.append(esc[rng.randi() % esc.size()] + 12 * (1 + rng.randi() % 2))
	var ph_b := 0.0
	var ph_a := 0.0
	for i in n:
		var t := float(i) / rate
		var s := int(t / paso)
		var en_paso := fmod(t, paso) / paso
		var comp := (s / 16) % 4
		var grado: int = progresion[comp]
		var fb := raiz * pow(2.0, float(grado) / 12.0)
		ph_b += fb / rate
		var bajo := (fmod(ph_b, 1.0) * 2.0 - 1.0) * 0.5 + sin(ph_b * TAU) * 0.5
		var env_b := (1.0 - en_paso * 0.7) if s % 2 == 0 else 0.35
		var nota: int = arp[s % 16]
		var fa := raiz * 4.0 * pow(2.0, float(nota + grado) / 12.0)
		ph_a += fa / rate
		var arpegio := (0.6 * signf(sin(ph_a * TAU)) + 0.4 * sin(ph_a * TAU)) * pow(1.0 - en_paso, 3.0)
		var bombo := sin(TAU * 55.0 * fmod(t, paso * 4.0) * (1.0 - fmod(t, paso * 4.0))) * pow(maxf(0.0, 1.0 - fmod(t, paso * 4.0) * 8.0), 2.0)
		out[i] = bajo * env_b * 0.28 + arpegio * 0.09 + bombo * 0.25
	var w := _wav(out, rate)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	_pistas[semilla] = w
	return w


static func musica(semilla: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if _musica == null or not is_instance_valid(_musica):
		_musica = AudioStreamPlayer.new()
		tree.root.add_child.call_deferred(_musica)
	if semilla < 0:
		_musica.stop()
		return
	_musica.stream = pista(semilla)
	_musica.volume_db = -14.0 + linear_to_db(maxf(volumen_musica, 0.001))
	if _musica.is_inside_tree():
		_musica.play()
	else:
		_musica.autoplay = true


static func ajustar_musica() -> void:
	if _musica != null and is_instance_valid(_musica):
		_musica.volume_db = -14.0 + linear_to_db(maxf(volumen_musica, 0.001))


static func parar_musica() -> void:
	if _musica != null and is_instance_valid(_musica):
		_musica.stop()
