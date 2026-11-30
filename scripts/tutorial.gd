extends Node
# Funciona con cualquier tipo de nodo raíz (Node, Control o CanvasLayer).
# tutorial.gd — Tutorial de InThePolice (Godot 4.x)
# Flujo: pantalla negra -> aparece la carta policial -> páginas con botón Siguiente.

signal tutorial_terminado

# Logo del juego (opcional: si no existe, se muestra el nombre en texto)
@export_file("*.png") var ruta_logo := "res://assets/tutorial/logo_inthepolice.png"
# Imagen del policía (va en el recuadro de foto de la carta)
@export_file("*.png") var ruta_policia := "res://assets/tutorial/policia.png"
# Escena a cargar al terminar. Déjalo VACÍO si el tutorial se muestra encima del juego:
# entonces el juego queda en pausa y arranca en cuanto se pulsa "¡A jugar!".
@export_file("*.tscn") var siguiente_escena := ""
# Detiene el tiempo del juego mientras el tutorial está abierto
@export var pausar_juego := true

# Colores tomados del logo
const AZUL := Color("1e88e5")
const AZUL_OSCURO := Color("0d2a5c")
const AMARILLO := Color("f5b700")
const AMARILLO_OSCURO := Color("c98f00")
const PAPEL := Color("fbf8ee")
const MARCO := Color("2b5d70")

# ====== EDITA AQUÍ EL CONTENIDO ======
# Cada control: [acción, tecla Jugador 1, tecla Jugador 2]
const PAGINAS := [
	{
		"titulo": "¡Bienvenido, agente!",
		"texto": "Esta carta te explica cómo moverte y actuar en las calles. Usa el botón Siguiente para avanzar.",
		"controles": []
	},
	{
		"titulo": "Movimiento",
		"texto": "Cada jugador se mueve con su propio grupo de teclas.",
		"controles": [
			["Arriba", "W", "↑"],
			["Abajo", "S", "↓"],
			["Izquierda", "A", "←"],
			["Derecha", "D", "→"],
		]
	},
	{
		"titulo": "Acciones",
		"texto": "Corre para alcanzar a los sospechosos, rueda para esquivar e interactúa con objetos y personas.",
		"controles": [
			["Correr", "Shift", "+"],
			["Rodar", "Ctrl", "?"],
			["Interactuar", "E", "Enter"],
		]
	},
	{
		"titulo": "Poderes",
		"texto": "Usa la Fuerza y dispara para atrapar a los sospechosos.",
		"controles": [
			["Fuerza", "F", "?"],
			["Disparar", "F", "?"],
		]
	},
	{
		"titulo": "¡Listo para patrullar!",
		"texto": "Ya conoces los controles. La ciudad te espera, agente.",
		"controles": []
	},
]
# =====================================

var _raiz: Control
var _fondo: ColorRect
var _carta: Control
var _contenido: VBoxContainer
var _titulo: Label
var _texto: Label
var _rejilla: GridContainer
var _contador: Label
var _btn_anterior: Button
var _btn_siguiente: Button
var _btn_saltar: Button
var _pagina := 0
var _esc := 1.0
var _listo := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # sigue funcionando con el juego en pausa
	var capa := CanvasLayer.new()                # capa propia, siempre por encima del juego
	capa.layer = 100
	add_child(capa)
	_raiz = Control.new()
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_raiz)

	if pausar_juego:
		get_tree().paused = true                 # se detiene el tiempo

	var vp := get_viewport().get_visible_rect().size
	var alto := vp.y * 0.9
	var ancho := minf(alto * 0.74, vp.x * 0.95)
	_esc = alto / 640.0

	_construir_fondo()
	_construir_carta(ancho, alto)
	_mostrar_pagina(0, false)
	_animar_entrada()


func _tw() -> Tween:
	# Tween que corre aunque el juego esté en pausa
	return create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)


func _input(event: InputEvent) -> void:
	if not _listo:
		return
	if event.is_action_pressed("ui_right"):
		_on_siguiente()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left") and _pagina > 0:
		_on_anterior()
		get_viewport().set_input_as_handled()


# ---------- Construcción de la interfaz ----------

func _construir_fondo() -> void:
	_fondo = ColorRect.new()
	_fondo.color = Color.BLACK
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	_fondo.modulate.a = 0.0
	_raiz.add_child(_fondo)


func _caja(color: Color, radio: float, borde := 0.0, color_borde := Color.BLACK) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radio * _esc))
	if borde > 0.0:
		sb.border_color = color_borde
		sb.set_border_width_all(int(borde * _esc))
	return sb


func _construir_carta(ancho: float, alto: float) -> void:
	# Contenedor de la carta (centrado, con animación de zoom)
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
	_carta.scale = Vector2(0.85, 0.85)
	_raiz.add_child(_carta)

	# Marco del portapapeles
	var marco := Panel.new()
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marco.add_theme_stylebox_override("panel", _caja(MARCO, 18, 4, AZUL_OSCURO))
	_carta.add_child(marco)

	# Hoja de papel
	var papel := Panel.new()
	papel.anchor_left = 0.06
	papel.anchor_right = 0.94
	papel.anchor_top = 0.05
	papel.anchor_bottom = 0.96
	papel.add_theme_stylebox_override("panel", _caja(PAPEL, 6))
	_carta.add_child(papel)

	# Gancho amarillo del portapapeles
	var clip := Panel.new()
	clip.anchor_left = 0.3
	clip.anchor_right = 0.7
	clip.anchor_top = 0.0
	clip.anchor_bottom = 0.0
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
	agujero.add_theme_stylebox_override("panel", _caja(MARCO, 7))
	clip.add_child(agujero)

	# Contenido dentro del papel
	var margen := MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", int(14 * _esc))
	margen.add_theme_constant_override("margin_right", int(14 * _esc))
	margen.add_theme_constant_override("margin_top", int(40 * _esc))
	margen.add_theme_constant_override("margin_bottom", int(12 * _esc))
	papel.add_child(margen)

	_contenido = VBoxContainer.new()
	_contenido.add_theme_constant_override("separation", int(8 * _esc))
	margen.add_child(_contenido)

	# Cabecera: logo + insignia
	var cabecera := HBoxContainer.new()
	cabecera.add_theme_constant_override("separation", int(8 * _esc))
	_contenido.add_child(cabecera)

	if ResourceLoader.exists(ruta_logo):
		var logo := TextureRect.new()
		logo.texture = load(ruta_logo)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(0, 62 * _esc)
		logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cabecera.add_child(logo)
	else:
		var nombre := Label.new()
		nombre.text = "InThePolice"
		nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nombre.add_theme_font_size_override("font_size", int(30 * _esc))
		nombre.add_theme_color_override("font_color", AZUL)
		nombre.add_theme_color_override("font_outline_color", AZUL_OSCURO)
		nombre.add_theme_constant_override("outline_size", int(6 * _esc))
		cabecera.add_child(nombre)

	cabecera.add_child(_insignia())

	# Fila de información: foto del policía a la izquierda, título y texto a la derecha
	var info := HBoxContainer.new()
	info.add_theme_constant_override("separation", int(12 * _esc))
	_contenido.add_child(info)

	info.add_child(_marco_foto())

	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_theme_constant_override("separation", int(6 * _esc))
	info.add_child(columna)

	_titulo = Label.new()
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_titulo.add_theme_font_size_override("font_size", int(22 * _esc))
	_titulo.add_theme_color_override("font_color", AZUL)
	_titulo.add_theme_color_override("font_outline_color", AZUL_OSCURO)
	_titulo.add_theme_constant_override("outline_size", int(5 * _esc))
	columna.add_child(_titulo)

	_texto = Label.new()
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.add_theme_font_size_override("font_size", int(14 * _esc))
	_texto.add_theme_color_override("font_color", AZUL_OSCURO)
	columna.add_child(_texto)

	# Tabla de controles
	_rejilla = GridContainer.new()
	_rejilla.columns = 3
	_rejilla.add_theme_constant_override("h_separation", int(6 * _esc))
	_rejilla.add_theme_constant_override("v_separation", int(6 * _esc))
	_rejilla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contenido.add_child(_rejilla)

	# Espacio flexible
	var espacio := Control.new()
	espacio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_contenido.add_child(espacio)

	# Botones
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", int(8 * _esc))
	_contenido.add_child(fila)

	_btn_anterior = Button.new()
	_btn_anterior.text = "Anterior"
	_estilizar(_btn_anterior, AZUL, Color.WHITE)
	_btn_anterior.pressed.connect(_on_anterior)
	fila.add_child(_btn_anterior)

	_contador = Label.new()
	_contador.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contador.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_contador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contador.add_theme_font_size_override("font_size", int(14 * _esc))
	_contador.add_theme_color_override("font_color", AZUL_OSCURO)
	fila.add_child(_contador)

	_btn_siguiente = Button.new()
	_estilizar(_btn_siguiente, AMARILLO, AZUL_OSCURO)
	_btn_siguiente.pressed.connect(_on_siguiente)
	fila.add_child(_btn_siguiente)

	_btn_saltar = Button.new()
	_btn_saltar.text = "Saltar tutorial"
	_btn_saltar.flat = true
	_btn_saltar.add_theme_font_size_override("font_size", int(12 * _esc))
	_btn_saltar.add_theme_color_override("font_color", AZUL)
	_btn_saltar.add_theme_color_override("font_hover_color", AZUL_OSCURO)
	_btn_saltar.pressed.connect(_terminar)
	_contenido.add_child(_btn_saltar)


func _marco_foto() -> Control:
	# Recuadro de foto estilo expediente: borde oscuro, esquinas amarillas y la imagen del policía
	var marco := PanelContainer.new()
	marco.custom_minimum_size = Vector2(120 * _esc, 120 * _esc)
	marco.add_theme_stylebox_override("panel", _caja(Color("dcecfb"), 8, 4, AZUL_OSCURO))
	var m := MarginContainer.new()
	for lado in ["left", "top", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + lado, int(4 * _esc))
	marco.add_child(m)
	if ResourceLoader.exists(ruta_policia):
		var foto := TextureRect.new()
		foto.texture = load(ruta_policia)
		foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		foto.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		m.add_child(foto)
	else:
		var vacio := ColorRect.new()
		vacio.color = Color("ddd6c6")
		m.add_child(vacio)
	return marco


func _insignia() -> Control:
	# Placa de policía dibujada con nodos (estrella amarilla sobre fondo oscuro)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(58 * _esc, 66 * _esc)
	p.add_theme_stylebox_override("panel", _caja(Color("1b1b1b"), 12, 3, AMARILLO))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var l1 := Label.new()
	l1.text = "POLICE"
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l1.add_theme_font_size_override("font_size", int(9 * _esc))
	l1.add_theme_color_override("font_color", Color.WHITE)
	v.add_child(l1)
	var l2 := Label.new()
	l2.text = "★"
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l2.add_theme_font_size_override("font_size", int(30 * _esc))
	l2.add_theme_color_override("font_color", AMARILLO)
	v.add_child(l2)
	return p


func _estilizar(btn: Button, base: Color, color_texto: Color) -> void:
	btn.add_theme_font_size_override("font_size", int(15 * _esc))
	btn.add_theme_color_override("font_color", color_texto)
	btn.add_theme_color_override("font_hover_color", color_texto)
	btn.add_theme_color_override("font_pressed_color", color_texto)
	btn.add_theme_color_override("font_focus_color", color_texto)
	btn.add_theme_color_override("font_disabled_color", Color("8a8a8a"))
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
		sb.content_margin_left = 12 * _esc
		sb.content_margin_right = 12 * _esc
		sb.content_margin_top = 6 * _esc
		sb.content_margin_bottom = 6 * _esc
		btn.add_theme_stylebox_override(estado, sb)


func _tecla(t: String) -> Control:
	var p := PanelContainer.new()
	var sb := _caja(Color.WHITE, 6, 2, AZUL_OSCURO)
	sb.border_width_bottom = int(4 * _esc)
	sb.set_content_margin_all(4 * _esc)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", int(14 * _esc))
	l.add_theme_color_override("font_color", AZUL_OSCURO)
	p.add_child(l)
	return p


func _etiqueta(t: String, encabezado := false) -> Label:
	var l := Label.new()
	l.text = t
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if encabezado else HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_font_size_override("font_size", int((12 if encabezado else 14) * _esc))
	l.add_theme_color_override("font_color", AZUL if encabezado else AZUL_OSCURO)
	return l


# ---------- Páginas ----------

func _mostrar_pagina(i: int, animar: bool) -> void:
	_pagina = clampi(i, 0, PAGINAS.size() - 1)
	var p: Dictionary = PAGINAS[_pagina]
	_titulo.text = p["titulo"]
	_texto.text = p["texto"]

	for h in _rejilla.get_children():
		_rejilla.remove_child(h)
		h.queue_free()

	var filas: Array = p["controles"]
	_rejilla.visible = not filas.is_empty()
	if not filas.is_empty():
		for c in ["Acción", "Jugador 1", "Jugador 2"]:
			_rejilla.add_child(_etiqueta(c, true))
		for f in filas:
			_rejilla.add_child(_etiqueta(f[0]))
			_rejilla.add_child(_tecla(f[1]))
			_rejilla.add_child(_tecla(f[2]))

	_contador.text = "%d / %d" % [_pagina + 1, PAGINAS.size()]
	_btn_anterior.disabled = _pagina == 0
	_btn_siguiente.text = "¡A jugar!" if _pagina == PAGINAS.size() - 1 else "Siguiente"

	if animar:
		_contenido.modulate.a = 0.0
		_tw().tween_property(_contenido, "modulate:a", 1.0, 0.2)


func _on_siguiente() -> void:
	if _pagina < PAGINAS.size() - 1:
		_mostrar_pagina(_pagina + 1, true)
	else:
		_terminar()


func _on_anterior() -> void:
	_mostrar_pagina(_pagina - 1, true)


# ---------- Animaciones ----------

func _animar_entrada() -> void:
	# 1) Todo se pone negro
	var t := _tw()
	t.tween_property(_fondo, "modulate:a", 1.0, 0.8)
	t.tween_interval(0.2)
	# 2) Aparece la carta policial
	t.tween_callback(func():
		var t2 := _tw().set_parallel()
		t2.tween_property(_carta, "modulate:a", 1.0, 0.4)
		t2.tween_property(_carta, "scale", Vector2.ONE, 0.5) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_btn_siguiente.grab_focus()
		_listo = true
	)


func _terminar() -> void:
	_listo = false
	# El juego arranca YA: se quita la pausa antes de cualquier animación
	if pausar_juego:
		get_tree().paused = false
	tutorial_terminado.emit()

	if siguiente_escena != "":
		get_tree().change_scene_to_file(siguiente_escena)
		return

	# La carta y el fondo negro se desvanecen rápido, ya con el juego corriendo
	var t := _tw().set_parallel()
	t.tween_property(_carta, "modulate:a", 0.0, 0.2)
	t.tween_property(_fondo, "modulate:a", 0.0, 0.25)
	t.chain().tween_callback(queue_free)
