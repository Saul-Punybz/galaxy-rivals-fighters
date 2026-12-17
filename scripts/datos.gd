class_name Datos
extends RefCounted
## Lo que se guarda en user://: opciones, récords (top 10 con nave, raza y dificultad) y progreso
## (nivel más alto alcanzado por dificultad).

const OPCIONES := "user://opciones.cfg"
const RECORDS := "user://records.json"
const PROGRESO := "user://progreso.json"

const BAJA := 0
const MEDIA := 1
const ALTA := 2

static var calidad := MEDIA
static var pantalla_completa := false
static var vol_efectos := 0.8
static var vol_musica := 0.5
static var ultima_nave := "heraldo"
static var ultima_dificultad := "normal"
static var ruta_records := RECORDS       # las pruebas usan otra ruta
static var solo_lectura := false         # --auto, --captura y vitrinas: no se escribe nada en user://


static func cargar_opciones() -> void:
	var c := ConfigFile.new()
	calidad = BAJA if GR.es_movil() else ALTA
	if OS.has_feature("web"):
		calidad = MEDIA                  # el navegador rinde menos
	if c.load(OPCIONES) == OK:
		# opciones de antes de la vista nativa (v2): en escritorio pasan a ALTA
		if int(c.get_value("video", "version", 1)) >= 2:
			calidad = int(c.get_value("video", "calidad", calidad))
		pantalla_completa = bool(c.get_value("video", "pantalla_completa", false))
		vol_efectos = float(c.get_value("audio", "efectos", 0.8))
		vol_musica = float(c.get_value("audio", "musica", 0.5))
		ultima_nave = String(c.get_value("juego", "nave", "heraldo"))
		ultima_dificultad = String(c.get_value("juego", "dificultad", "normal"))
	Sfx.volumen_efectos = vol_efectos
	Sfx.volumen_musica = vol_musica


static func guardar_opciones() -> void:
	if DisplayServer.get_name() == "headless" or solo_lectura:
		return                           # las pruebas no tocan los ajustes del jugador
	var c := ConfigFile.new()
	c.set_value("video", "calidad", calidad)
	c.set_value("video", "version", 2)
	c.set_value("video", "pantalla_completa", pantalla_completa)
	c.set_value("audio", "efectos", vol_efectos)
	c.set_value("audio", "musica", vol_musica)
	c.set_value("juego", "nave", ultima_nave)
	c.set_value("juego", "dificultad", ultima_dificultad)
	c.save(OPCIONES)


static func _leer(ruta: String, defecto):
	if not FileAccess.file_exists(ruta):
		return defecto
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		return defecto
	var d = JSON.parse_string(f.get_as_text())
	return d if d != null else defecto


static func _escribir(ruta: String, dato) -> bool:
	if solo_lectura:
		return false
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(dato))
	return true


# ---------------------------------------------------------------- récords

static func records() -> Array:
	var r = _leer(ruta_records, [])
	return r if r is Array else []


## Añade una entrada; devuelve el puesto (1..10) o 0 si no entra.
static func agregar_record(puntos: int, nave: String, raza: String, dificultad: String, nivel: int, jugadores: int) -> int:
	var lista := records()
	var e := {"puntos": puntos, "nave": nave, "raza": raza, "dificultad": dificultad, "nivel": nivel, "jugadores": jugadores,
		"fecha": Time.get_date_string_from_system()}
	lista.append(e)
	lista.sort_custom(func(a, b) -> bool: return int(a["puntos"]) > int(b["puntos"]))
	if lista.size() > 10:
		lista.resize(10)
	_escribir(ruta_records, lista)
	var i := lista.find(e)
	return i + 1


# ---------------------------------------------------------------- progreso

static func progreso() -> Dictionary:
	var p = _leer(PROGRESO, {})
	return p if p is Dictionary else {}


static func nivel_alcanzado(dificultad: String) -> int:
	return int(progreso().get(dificultad, 1))


static func marcar_nivel(dificultad: String, nivel: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var p := progreso()
	if nivel > int(p.get(dificultad, 1)):
		p[dificultad] = nivel
		_escribir(PROGRESO, p)
