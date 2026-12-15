class_name VistaNativa
extends TextureRect
## Vista 3D que se dibuja a la resolución real de la ventana (píxeles, no unidades lógicas) y se
## muestra con filtro lineal. Calidad ALTA = nativa con MSAA 4x · MEDIA ~0.8 · BAJA ~0.6.
## Se usa en los menús; el campo de juego hace lo mismo con su propio rectángulo.

var vista: SubViewport
var transparente := false


static func escala_pixeles(nodo: CanvasItem) -> float:
	var vis := nodo.get_viewport().get_visible_rect().size if nodo.is_inside_tree() else Vector2(1600, 900)
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 0.0 or vis.x <= 0.0 or DisplayServer.get_name() == "headless":
		return 1.0
	return win.x / vis.x


static func factor_calidad() -> float:
	return [0.6, 0.8, 1.0][clampi(Datos.calidad, 0, 2)]


static func msaa_calidad() -> int:
	return [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(Datos.calidad, 0, 2)]


func _init() -> void:
	vista = SubViewport.new()
	vista.own_world_3d = true
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vista)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	vista.transparent_bg = transparente
	vista.msaa_3d = msaa_calidad()
	texture = vista.get_texture()
	resized.connect(_ajustar)
	_ajustar()


func _ajustar() -> void:
	var s := size * escala_pixeles(self) * factor_calidad()
	vista.size = Vector2i(maxi(64, int(s.x)), maxi(64, int(s.y)))
