extends CanvasLayer
# Pantalla de VICTORIA / DERROTA con el diseño de la carta policial.
# Misma interfaz que el script anterior, así que Partida sigue funcionando sin cambios:
#   configurar(datos), señales reintentar e ir_al_menu, estrellas_por_salvados(), tecla R.

signal reintentar
signal ir_al_menu

# Imágenes (si no existen, la pantalla se ve igual, solo sin ellas)
const RUTA_POLICIA := "res://assets/tutorial/policia.png"
const RUTA_LOGO := "res://assets/tutorial/logo_inthepolice.png"

# Colores del logo
const AZUL := Color("1e88e5")
const AZUL_OSCURO := Color("0d2a5c")
const AMARILLO := Color("f5b700")
const AMARILLO_OSCURO := Color("c98f00")
const ROJO := Color("e62e2e")
const ROJO_OSCURO := Color("5a1414")
const PAPEL := Color("fbf8ee")
const MARCO := Color("2b5d70")

const ESPERA_BOTONES := 1.2

var gano := false
var motivo := ""
var salvados := -1
var total_administrativos := 10
var tiempo_usado := 0.0
var mejor_tiempo := 0.0

var boton_reintentar: Button
var boton_menu: Button
var botones_activos := false

var _esc := 1.0
var _fondo: ColorRect
var _carta: Control


func configurar(datos: Dictionary) -> void:
	gano = datos.get("gano", false)
	motivo = datos.get("motivo", "")
	salvados = datos.get("salvados", -1)
	total_administrativos = datos.get("total_administrativos", 10)
	tiempo_usado = datos.get("tiempo_usado", 0.0)
	mejor_tiempo = datos.get("mejor_tiempo", 0.0)


static func estrellas_por_salvados(n: int) -> int:
	if n >= 9:
		return 3
	if n >= 7:
		return 2
	if n >= 5:
		return 1
	return 0


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir()
	_animar_entrada()
	await get_tree().create_timer(ESPERA_BOTONES, true).timeout
	if not is_inside_tree():
		return
	botones_activos = true
	boton_reintentar.disabled = false
	boton_menu.disabled = false
	boton_reintentar.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if botones_activos and event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_R:
		reintentar.emit()


# ---------- Construcción ----------

func _caja(color: Color, radio: float, borde := 0.0, color_borde := Color.BLACK) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radio * _esc))
	if borde > 0.0:
		sb.border_color = color_borde
		sb.set_border_width_all(int(borde * _esc))
	return sb


func _construir() -> void:
	var vp := get_viewport().get_visible_rect().size
	var alto := vp.y * 0.82
	var ancho := minf(alto * 1.3, vp.x * 0.95)
	_esc = alto / 560.0

	var color_marco := MARCO if gano else ROJO_OSCURO
	var color_titulo := AMARILLO if gano else ROJO
	var borde_titulo := AZUL_OSCURO if gano else Color("2a0a0a")

	# Velo oscuro
	_fondo = ColorRect.new()
	_fondo.color = Color(0, 0, 0, 0.8)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	_fondo.modulate.a = 0.0
	add_child(_fondo)

	# Carta centrada
	_carta = Control.new()
	_carta.anchor_left = 0.5
	_carta.anchor_right = 0.5
	_carta.anchor_top = 0.5
	_carta.anchor_bottom = 0.5
	_carta.offset_left = -ancho / 2.0
	_carta.offset_right = ancho / 2.0
	_carta.offset_top = -alto / 2.0
	_carta.offset_bottom = alto / 2.0
	_carta.pivot_offset = Vector2(ancho, alto) / 2.0
	_carta.modulate.a = 0.0
	_carta.scale = Vector2(0.8, 0.8)
	add_child(_carta)

	var marco := Panel.new()
	marco.set_anchors_preset(Control.PRESET_FULL_RECT)
	marco.add_theme_stylebox_override("panel", _caja(color_marco, 18, 4, AZUL_OSCURO))
	_carta.add_child(marco)

	var papel := Panel.new()
	papel.anchor_left = 0.04
	papel.anchor_right = 0.96
	papel.anchor_top = 0.07
	papel.anchor_bottom = 0.95
	papel.add_theme_stylebox_override("panel", _caja(PAPEL, 6))
	_carta.add_child(papel)

	var clip := Panel.new()
	clip.anchor_left = 0.4
	clip.anchor_right = 0.6
	clip.offset_top = -16 * _esc
	clip.offset_bottom = 34 * _esc
	clip.add_theme_stylebox_override("panel", _caja(AMARILLO, 14, 3, AMARILLO_OSCURO))
	_carta.add_child(clip)

	var agujero := Panel.new()
	agujero.anchor_left = 0.5
	agujero.anchor_right = 0.5
	agujero.offset_left = -7 * _esc
	agujero.offset_right = 7 * _esc
	agujero.offset_top = -4 * _esc
	agujero.offset_bottom = 10 * _esc
	agujero.add_theme_stylebox_override("panel", _caja(color_marco, 7))
	clip.add_child(agujero)

	var margen := MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", int(20 * _esc))
	margen.add_theme_constant_override("margin_right", int(20 * _esc))
	margen.add_theme_constant_override("margin_top", int(40 * _esc))
	margen.add_theme_constant_override("margin_bottom", int(18 * _esc))
	papel.add_child(margen)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", int(20 * _esc))
	margen.add_child(fila)

	fila.add_child(_marco_foto())

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", int(10 * _esc))
	fila.add_child(col)

	# Logo y placa
	var cabecera := HBoxContainer.new()
	col.add_child(cabecera)
	if ResourceLoader.exists(RUTA_LOGO):
		var logo := TextureRect.new()
		logo.texture = load(RUTA_LOGO)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(0, 54 * _esc)
		logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cabecera.add_child(logo)
	else:
		var espacio_logo := Control.new()
		espacio_logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cabecera.add_child(espacio_logo)
	cabecera.add_child(_insignia())

	# Título
	var titulo := _etiqueta("¡VICTORIA!" if gano else "DERROTA", 46, color_titulo)
	titulo.add_theme_color_override("font_outline_color", borde_titulo)
	titulo.add_theme_constant_override("outline_size", int(10 * _esc))
	col.add_child(titulo)

	# Estrellas (solo en victoria)
	if gano and salvados >= 0:
		var n := estrellas_por_salvados(salvados)
		var texto := ""
		for i in 3:
			texto += "★ " if i < n else "☆ "
		var est := _etiqueta(texto.strip_edges(), 30, AMARILLO)
		est.add_theme_color_override("font_outline_color", AZUL_OSCURO)
		est.add_theme_constant_override("outline_size", int(5 * _esc))
		col.add_child(est)

	# Motivo
	if motivo != "":
		var m := _etiqueta(motivo, 16, AZUL_OSCURO)
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(m)

	# Datos de la partida
	var rejilla := GridContainer.new()
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", int(10 * _esc))
	rejilla.add_theme_constant_override("v_separation", int(8 * _esc))
	col.add_child(rejilla)
	if salvados >= 0:
		rejilla.add_child(_fila_etiqueta("Administrativos salvados"))
		rejilla.add_child(_dato("%d de %d" % [salvados, total_administrativos]))
	rejilla.add_child(_fila_etiqueta("Tiempo"))
	rejilla.add_child(_dato(_formato_tiempo(tiempo_usado)))
	if gano and mejor_tiempo > 0.0:
		rejilla.add_child(_fila_etiqueta("Mejor tiempo"))
		rejilla.add_child(_dato(_formato_tiempo(mejor_tiempo)))

	var espacio := Control.new()
	espacio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(espacio)

	# Botones
	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", int(12 * _esc))
	col.add_child(botones)

	boton_reintentar = _boton("Jugar de nuevo (R)", AMARILLO, AZUL_OSCURO)
	boton_reintentar.pressed.connect(func(): reintentar.emit())
	botones.add_child(boton_reintentar)
	boton_menu = _boton("Menú principal", AZUL, Color.WHITE)
	boton_menu.pressed.connect(func(): ir_al_menu.emit())
	botones.add_child(boton_menu)


func _marco_foto() -> Control:
	var marco := PanelContainer.new()
	marco.custom_minimum_size = Vector2(230 * _esc, 0)
	var fondo := Color("dcecfb") if gano else Color("f3d6d6")
	marco.add_theme_stylebox_override("panel", _caja(fondo, 8, 4, AZUL_OSCURO))
	var m := MarginContainer.new()
	for lado in ["left", "top", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + lado, int(8 * _esc))
	marco.add_child(m)
	if ResourceLoader.exists(RUTA_POLICIA):
		var foto := TextureRect.new()
		foto.texture = load(RUTA_POLICIA)
		foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		foto.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if not gano:
			foto.modulate = Color(0.8, 0.7, 0.7)   # el policía se ve apagado al perder
		m.add_child(foto)
	return marco


func _insignia() -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(52 * _esc, 60 * _esc)
	p.add_theme_stylebox_override("panel", _caja(Color("1b1b1b"), 12, 3, AMARILLO))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var l1 := _etiqueta("POLICE", 8, Color.WHITE)
	v.add_child(l1)
	var l2 := _etiqueta("★", 26, AMARILLO)
	v.add_child(l2)
	return p


func _etiqueta(texto: String, tamano: int, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", int(tamano * _esc))
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _fila_etiqueta(texto: String) -> Label:
	var l := _etiqueta(texto, 16, AZUL_OSCURO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _dato(texto: String) -> Control:
	var p := PanelContainer.new()
	var sb := _caja(Color.WHITE, 6, 2, AZUL_OSCURO)
	sb.border_width_bottom = int(4 * _esc)
	sb.set_content_margin_all(6 * _esc)
	sb.content_margin_left = 14 * _esc
	sb.content_margin_right = 14 * _esc
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(_etiqueta(texto, 18, AZUL_OSCURO))
	return p


func _boton(texto: String, base: Color, color_texto: Color) -> Button:
	var b := Button.new()
	b.text = texto
	b.disabled = true
	b.add_theme_font_size_override("font_size", int(16 * _esc))
	b.add_theme_color_override("font_color", color_texto)
	b.add_theme_color_override("font_hover_color", color_texto)
	b.add_theme_color_override("font_pressed_color", color_texto)
	b.add_theme_color_override("font_focus_color", color_texto)
	b.add_theme_color_override("font_disabled_color", Color("8a8a8a"))
	for estado in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = base
		match estado:
			"hover", "focus": sb.bg_color = base.lightened(0.15)
			"pressed": sb.bg_color = base.darkened(0.15)
			"disabled": sb.bg_color = Color("c9c9c9")
		sb.border_color = AZUL_OSCURO
		sb.set_border_width_all(int(3 * _esc))
		sb.set_corner_radius_all(int(10 * _esc))
		sb.content_margin_left = 14 * _esc
		sb.content_margin_right = 14 * _esc
		sb.content_margin_top = 7 * _esc
		sb.content_margin_bottom = 7 * _esc
		b.add_theme_stylebox_override(estado, sb)
	return b


func _animar_entrada() -> void:
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(_fondo, "modulate:a", 1.0, 0.4)
	t.tween_callback(func():
		var t2 := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel()
		t2.tween_property(_carta, "modulate:a", 1.0, 0.3)
		t2.tween_property(_carta, "scale", Vector2.ONE, 0.5) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)


static func _formato_tiempo(segundos: float) -> String:
	var s := int(round(segundos))
	return "%02d:%02d" % [floori(s / 60.0), s % 60]
