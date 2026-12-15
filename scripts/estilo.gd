class_name Estilo
extends RefCounted
## Interfaz moderna y limpia: letra fina con mucho aire, acentos de color de facción, sin cajas
## pesadas. Fuentes del sistema con respaldo para Mac, Windows y Android.

const TINTA := Color(0.93, 0.91, 0.86)
const TENUE := Color(0.56, 0.55, 0.52)
const NEGRO := Color(0.015, 0.015, 0.02)
const NARANJA := Color(1.0, 0.36, 0.08)
const VIDRIO := Color(0.02, 0.02, 0.025, 0.92)

static var _titulo: FontVariation
static var _mono: FontVariation
static var _texto: FontVariation
static var _fino: FontVariation


static func _sistema(nombres: Array, peso: int, esp := 0) -> FontVariation:
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(nombres)
	sf.font_weight = peso
	sf.allow_system_fallback = true
	var fv := FontVariation.new()
	fv.base_font = sf
	fv.spacing_glyph = esp
	return fv


static func titulo() -> FontVariation:
	if _titulo == null:
		_titulo = _sistema(["Avenir Next Condensed", "Bahnschrift", "Roboto Condensed", "Arial Narrow", "sans-serif"], 600, 2)
	return _titulo


static func mono() -> FontVariation:
	if _mono == null:
		_mono = _sistema(["Menlo", "Consolas", "Roboto Mono", "DejaVu Sans Mono", "monospace"], 600)
	return _mono


## Letra fina para cifras grandes (puntos) y rótulos con aire
static func fino() -> FontVariation:
	if _fino == null:
		_fino = _sistema(["Avenir Next", "Helvetica Neue", "Segoe UI", "Roboto", "Arial", "sans-serif"], 300, 2)
	return _fino


static func texto() -> FontVariation:
	if _texto == null:
		_texto = _sistema(["Avenir Next", "Segoe UI", "Roboto", "Helvetica Neue", "Arial", "sans-serif"], 600)
	return _texto


static func bloque(fondo: Color, borde := Color(0, 0, 0, 0), ancho := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fondo
	sb.border_color = borde
	sb.set_border_width_all(ancho)
	sb.set_corner_radius_all(0)
	sb.anti_aliasing = false
	return sb


static func etiqueta(txt: String, tam: int, col := TINTA, fuente: Font = null) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", fuente if fuente != null else titulo())
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Botón brutalista: texto grande, subrayado fino; con foco o al pasar el mouse se llena del color.
static func boton(txt: String, tam := 40, acento := NARANJA, alto := 64.0) -> Button:
	var b := Button.new()
	b.text = txt
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(320, alto)
	b.add_theme_font_override("font", titulo())
	b.add_theme_font_size_override("font_size", tam)
	b.add_theme_color_override("font_color", TINTA)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(TINTA.r, TINTA.g, TINTA.b, 0.25))
	# sin cajas: texto sobre la escena; con foco, barra de acento a la izquierda y un velo del color
	var normal := bloque(Color(0, 0, 0, 0))
	normal.content_margin_left = 22
	normal.content_margin_top = 4
	var lleno := bloque(Color(acento.r, acento.g, acento.b, 0.16))
	lleno.border_color = acento
	lleno.border_width_left = 6
	lleno.content_margin_left = 40
	lleno.content_margin_top = 4
	var apretado := bloque(Color(acento.r, acento.g, acento.b, 0.35))
	apretado.border_color = acento
	apretado.border_width_left = 6
	apretado.content_margin_left = 40
	apretado.content_margin_top = 4
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("focus", lleno)
	b.add_theme_stylebox_override("disabled", normal)
	b.add_theme_stylebox_override("hover", lleno)
	b.add_theme_stylebox_override("pressed", apretado)
	b.add_theme_stylebox_override("hover_pressed", apretado)
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	b.focus_entered.connect(func() -> void: Sfx.play("ui_mover"))
	b.pressed.connect(func() -> void: Sfx.play("ui_ok"))
	return b


static func panel(acento := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb := bloque(VIDRIO, Color(TINTA.r, TINTA.g, TINTA.b, 0.16), 2)
	if acento.a > 0.0:
		sb.border_color = acento
		sb.border_width_top = 6
	sb.set_content_margin_all(14)
	return sb


static func tema() -> Theme:
	var t := Theme.new()
	t.default_font = texto()
	t.default_font_size = 18
	t.set_color("font_color", "Label", TINTA)
	var grab := bloque(NARANJA)
	t.set_stylebox("grabber_area", "HSlider", grab)
	t.set_stylebox("grabber_area_highlight", "HSlider", grab)
	t.set_stylebox("slider", "HSlider", bloque(Color(1, 1, 1, 0.14)))
	t.set_stylebox("focus", "HSlider", bloque(Color(0, 0, 0, 0), NARANJA, 2))
	return t
