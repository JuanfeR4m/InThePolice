extends Node3D
# tutorial_nivel.gd — Mini nivel de tutorial de InThePolice (Godot 4.x)
# Va en la raíz de tutorial_nivel.tscn. Usa tus escenas y mecánicas reales
# (Personaje, ciudadanos, IncidentePresionado) en un espacio pequeño.
# Se genera UN SOLO incidente real (paso "incidente").
#
# Guárdalo como res://scripts/tutorial_nivel.gd (la ruta que usa la escena).

signal tutorial_terminado

# Escenas que se generan (ya vienen asignadas en tutorial_nivel.tscn)
@export var escena_ciudadano: PackedScene     # ciudadano normal (empujar, agarrar, peleadores)
@export var escena_conflictivo: PackedScene   # el agresor del paso "defender"
@export var escena_victima: PackedScene       # ciudadano que el agresor ataca
# Opcional: si lo dejas vacío se toma del GeneradorIncidentes que ya está en la escena
@export var escena_incidente: PackedScene
# Escena a cargar al terminar (por ejemplo tu nivel_1.tscn). Vacío = solo emite la señal.
@export_file("*.tscn") var siguiente_escena := "res://escenas/menu/menu_principal.tscn"
# Pasa solo al siguiente paso unos instantes después de completar la misión
@export var auto_avanzar := true
@export_file("*.png") var ruta_logo := "res://assets/tutorial/logo_inthepolice.png"
@export_file("*.png") var ruta_policia := "res://assets/tutorial/policia.png"
@export_file("*.ttf", "*.otf") var ruta_fuente := "res://assets/fonts/fuente_juego.ttf"

const AZUL := Color("1e88e5")
const AZUL_OSCURO := Color("0d2a5c")
const AMARILLO := Color("f5b700")
const PAPEL := Color("fbf8ee")
const VERDE := Color("2eb85c")
const NEGRO_CINTA := Color("151515")

# Límites del espacio jugable (coinciden con el suelo de la escena)
const X_MIN := -8.0
const X_MAX := 8.0
const Z_MIN := -7.0
const Z_MAX := 5.0

# Valor de Estado.CORRER en personaje.gd (QUIETO=0, CAMINAR=1, CORRER=2 ...)
const ESTADO_CORRER := 2

# Acciones del Mapa de entrada por jugador: [Jugador 1, Jugador 2]
const CONTROLES := {
	"izq": ["move_left1", "move_left2"],
	"der": ["move_right1", "move_right2"],
	"arr": ["move_up1", "move_up2"],
	"aba": ["move_down1", "move_down2"],
	"correr": ["correr", "correr2"],
	"inter": ["interactuar1", "interactuar2"],
	"fuerza": ["fuerza", "fuerza2"],
}

const NOMBRES_TECLA := {
	"Left": "←", "Right": "→", "Up": "↑", "Down": "↓",
	"Semicolon": "Ñ", "Kp Enter": "Enter (num)", "Space": "Espacio",
}

const T_MOVER := ["Mover", ["move_up1", "move_left1", "move_down1", "move_right1"], ["move_up2", "move_left2", "move_down2", "move_right2"]]
const T_CORRER := ["Correr", ["correr"], ["correr2"]]
const T_EMPUJAR := ["Empujar", ["fuerza"], ["fuerza2"]]
const T_INTERACTUAR := ["Interactuar", ["interactuar1"], ["interactuar2"]]

# ====== EDITA AQUÍ EL CONTENIDO ======
const PASOS := [
	{
		"id": "bienvenida",
		"titulo": "¡BIENVENIDO, AGENTE!",
		"texto": "Este es tu campo de entrenamiento. Muévete para calentar y pulsa SIGUIENTE cuando estés listo.",
		"teclas": [T_MOVER, T_CORRER, T_EMPUJAR, T_INTERACTUAR],
		"objetivos": []
	},
	{
		"id": "mover",
		"titulo": "MOVIMIENTO",
		"texto": "Camina hasta cada círculo amarillo. Mantén correr para ir más rápido.",
		"teclas": [T_MOVER, T_CORRER],
		"objetivos": [
			{"etiqueta": "Marcas", "veces": 3},
			{"etiqueta": "Correr", "veces": 1},
		]
	},
	{
		"id": "empujar",
		"titulo": "EMPUJAR",
		"texto": "Acércate al ciudadano y usa la Fuerza para empujarlo.",
		"teclas": [T_EMPUJAR],
		"objetivos": [
			{"etiqueta": "Empujar ciudadano", "veces": 1},
		]
	},
	{
		"id": "agarrar",
		"titulo": "AGARRAR CIUDADANOS",
		"texto": "Pulsa Interactuar junto al ciudadano para agarrarlo y llévalo arrastrando hasta el círculo verde.",
		"teclas": [T_INTERACTUAR],
		"objetivos": [
			{"etiqueta": "Agarrar ciudadano", "veces": 1},
			{"etiqueta": "Llevarlo a zona segura", "veces": 1},
		]
	},
	{
		"id": "incidente",
		"titulo": "¡INCIDENTE!",
		"texto": "Hay una pelea. Acércate al incidente y mantén Interactuar hasta resolverlo.",
		"teclas": [T_INTERACTUAR],
		"objetivos": [
			{"etiqueta": "Resolver conflicto", "veces": 1},
		]
	},
	{
		"id": "defender",
		"titulo": "DEFENDER CIUDADANOS",
		"texto": "¡Un agresor ataca! Ponte en medio y usa la Fuerza para apartarlo y defender al ciudadano.",
		"teclas": [T_EMPUJAR],
		"objetivos": [
			{"etiqueta": "Apartar al agresor", "veces": 1},
		]
	},
	{
		"id": "fin",
		"titulo": "¡LISTO PARA PATRULLAR!",
		"texto": "Entrenamiento completado. La ciudad te necesita, agente.",
		"teclas": [],
		"objetivos": []
	},
]
# =====================================

# --- Interfaz ---
var _capa: CanvasLayer
var _panel: PanelContainer
var _titulo: Label
var _texto: Label
var _rejilla: GridContainer
var _chips: HBoxContainer
var _aviso: Label
var _contador: Label
var _btn_siguiente: Button
var _btn_saltar: Button
var _fuente: Font = null
var _estados: Array[Label] = []
var _progreso: Array[int] = []
var _paso_completo := false
var _paso_id := ""
var _pagina := 0
var _esc := 1.0
var _terminado := false

# --- Mundo ---
var _jugadores: Array = []
var _generador: Node = null
var _temporales: Array = []
var _marca_i := 0
var _marca_vis: MeshInstance3D = null
var _zona_vis: MeshInstance3D = null
var _ciud: Node3D = null
var _agresor: Node3D = null
var _corre_t := [0.0, 0.0]


func _ready() -> void:
	_jugadores = [get_node_or_null("Personaje") as Node3D, get_node_or_null("Personaje2") as Node3D]
	_generador = get_node_or_null("GeneradorIncidentes")
	if _generador != null:
		# Solo lo usamos para leer su escena de incidente: que NO genere nada por su cuenta
		_generador.process_mode = Node.PROCESS_MODE_DISABLED
		for t in _generador.find_children("*", "Timer", true, false):
			(t as Timer).stop()
	if ResourceLoader.exists(ruta_fuente):
		_fuente = load(ruta_fuente)
	_crear_limites()
	_construir_hud()
	_mostrar_pagina(0, false)


func _exit_tree() -> void:
	_terminado = true


# ---------- Utilidades de mundo ----------

func _acc(p: int, clave: String) -> String:
	return CONTROLES[clave][p]


func _pos_jug(p: int) -> Vector3:
	var n: Node3D = _jugadores[p]
	if is_instance_valid(n):
		return n.global_position
	return Vector3(9999, 9999, 9999)


func _dist_xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _punto(nombre: String) -> Vector3:
	var m := get_node_or_null("Puntos/" + nombre) as Node3D
	return m.global_position if m else Vector3.ZERO


func _crear_limites() -> void:
	# Paredes invisibles para que nadie se salga del espacio pequeño
	var cx := (X_MIN + X_MAX) / 2.0
	var cz := (Z_MIN + Z_MAX) / 2.0
	var ancho := X_MAX - X_MIN
	var fondo := Z_MAX - Z_MIN
	var datos := [
		[Vector3(cx, 2, Z_MIN - 0.5), Vector3(ancho + 2, 4, 1)],
		[Vector3(cx, 2, Z_MAX + 0.5), Vector3(ancho + 2, 4, 1)],
		[Vector3(X_MIN - 0.5, 2, cz), Vector3(1, 4, fondo + 2)],
		[Vector3(X_MAX + 0.5, 2, cz), Vector3(1, 4, fondo + 2)],
	]
	for d in datos:
		var cuerpo := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = d[1]
		col.shape = forma
		cuerpo.add_child(col)
		cuerpo.position = d[0]
		add_child(cuerpo)


func _crear_marcador(color: Color, radio: float, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = radio
	cil.bottom_radius = radio
	cil.height = 0.08
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = color
	cil.material = mat
	mi.mesh = cil
	mi.position = pos + Vector3(0, 0.05, 0)
	add_child(mi)
	_temporales.append(mi)
	return mi


func _spawn(escena: PackedScene, pos: Vector3) -> Node3D:
	if escena == null:
		push_warning("tutorial_nivel: falta asignar una escena en el inspector.")
		return null
	var n := escena.instantiate()
	if n is Node3D:
		(n as Node3D).position = pos
	add_child(n)
	_temporales.append(n)
	return n as Node3D


func _limpiar_temporales() -> void:
	for n in _temporales:
		if is_instance_valid(n):
			n.queue_free()
	_temporales.clear()
	_marca_vis = null
	_zona_vis = null
	_ciud = null
	_agresor = null


func _preparar_mundo(id: String) -> void:
	_paso_id = id            # se fija primero: así los avisos de nodos liberados se ignoran
	_limpiar_temporales()
	_marca_i = 0
	_corre_t = [0.0, 0.0]
	match id:
		"mover":
			_marca_vis = _crear_marcador(AMARILLO, 0.9, _punto("Marca1"))
		"empujar":
			_ciud = _spawn(escena_ciudadano, _punto("PuntoEmpujar"))
		"agarrar":
			_ciud = _spawn(escena_ciudadano, _punto("PuntoCiudadano"))
			_zona_vis = _crear_marcador(VERDE, 1.9, _punto("ZonaSegura"))
		"incidente":
			_generar_incidente()
		"defender":
			_generar_agresion()


# ---------- Incidente real (solo uno activo) ----------

func _generar_incidente() -> void:
	var esc: PackedScene = escena_incidente
	if esc == null and is_instance_valid(_generador):
		esc = _generador.get("escena_incidente") as PackedScene
	if esc == null:
		push_warning("tutorial_nivel: no hay escena de incidente (asigna escena_incidente).")
		return
	# Los dos ciudadanos de la pelea, como cuando el generador elige una pareja
	_spawn(escena_ciudadano, _punto("PuntoPeleador1"))
	_spawn(escena_ciudadano, _punto("PuntoPeleador2"))
	var inc := esc.instantiate()
	inc.set("modo", IncidentePresionado.Modo.MANTENER)   # el más sencillo: mantener Interactuar
	if inc.has_signal("resuelto"):
		inc.connect("resuelto", _on_incidente_resuelto)
	if inc.has_signal("escalado"):
		inc.connect("escalado", _on_incidente_escalado)
	add_child(inc)
	if inc is Node3D:
		(inc as Node3D).global_position = _punto("PuntoIncidente")
	_temporales.append(inc)


func _on_incidente_resuelto(_incidente = null) -> void:
	if _terminado or _paso_id != "incidente":
		return
	_sumar(0)


func _on_incidente_escalado(_incidente = null) -> void:
	# Se les acabó el tiempo: se vuelve a plantear el mismo incidente (sigue habiendo solo uno)
	if _terminado or _paso_id != "incidente":
		return
	get_tree().create_timer(1.5).timeout.connect(_reintentar_incidente)


func _reintentar_incidente() -> void:
	if _terminado or _paso_id != "incidente" or _paso_completo:
		return
	_limpiar_temporales()
	_generar_incidente()


# ---------- Agresión (defender) ----------

func _generar_agresion() -> void:
	var victima := _spawn(escena_victima, _punto("PuntoVictima"))
	_agresor = _spawn(escena_conflictivo, _punto("PuntoAgresor"))
	if _agresor != null and victima != null:
		_atacar_victima(_agresor, victima)


func _atacar_victima(agresor: Node3D, victima: Node3D) -> void:
	await get_tree().process_frame     # deja que ambos terminen su _ready
	if is_instance_valid(agresor) and is_instance_valid(victima) \
			and agresor.has_method("atacar_administrativo"):
		agresor.call("atacar_administrativo", victima)


# ---------- Detección de misiones ----------

func _input(event: InputEvent) -> void:
	# Respaldo: solo si el ciudadano no tiene la propiedad "empujado" para detectar el empujón
	if _terminado:
		return
	for p in 2:
		var af := _acc(p, "fuerza")
		if InputMap.has_action(af) and event.is_action_pressed(af):
			var objetivo: Node3D = _ciud if _paso_id == "empujar" else (_agresor if _paso_id == "defender" else null)
			if is_instance_valid(objetivo) and objetivo.get("empujado") == null \
					and _dist_xz(objetivo.global_position, _pos_jug(p)) < 3.4:
				_sumar(0)


func _fue_empujado(n: Node3D) -> bool:
	return is_instance_valid(n) and n.get("empujado") == true


func _physics_process(delta: float) -> void:
	if _terminado:
		return
	match _paso_id:
		"mover": _proc_mover(delta)
		"empujar":
			if _fue_empujado(_ciud):
				_sumar(0)
		"agarrar": _proc_agarrar()
		"defender":
			if _fue_empujado(_agresor):
				_sumar(0)


func _process(_delta: float) -> void:
	# Pulso suave en los círculos de las zonas
	var s := 1.0 + 0.07 * sin(Time.get_ticks_msec() / 160.0)
	if is_instance_valid(_marca_vis):
		_marca_vis.scale = Vector3(s, 1, s)
	if is_instance_valid(_zona_vis):
		_zona_vis.scale = Vector3(s, 1, s)


func _proc_mover(delta: float) -> void:
	if _marca_i < 3:
		var m := _punto("Marca%d" % (_marca_i + 1))
		for p in 2:
			if _dist_xz(_pos_jug(p), m) < 1.1:
				_marca_i += 1
				_sumar(0)
				if is_instance_valid(_marca_vis):
					if _marca_i < 3:
						_marca_vis.position = _punto("Marca%d" % (_marca_i + 1)) + Vector3(0, 0.05, 0)
					else:
						_marca_vis.visible = false
				break
	for p in 2:
		var j: Node3D = _jugadores[p]
		if is_instance_valid(j) and int(j.get("estado")) == ESTADO_CORRER:
			_corre_t[p] += delta
			if _corre_t[p] >= 1.0:
				_sumar(1)


func _proc_agarrar() -> void:
	# "agarrando" es la variable real del Personaje cuando arrastra a alguien
	for p in 2:
		var j: Node3D = _jugadores[p]
		if is_instance_valid(j) and j.get("agarrando") == true:
			_sumar(0)
	if _progreso.size() > 1 and _progreso[0] >= 1 and is_instance_valid(_ciud) \
			and _dist_xz(_ciud.global_position, _punto("ZonaSegura")) < 1.9:
		_sumar(1)


func _sumar(i: int) -> void:
	if i >= _progreso.size():
		return
	var necesarias := int(PASOS[_pagina]["objetivos"][i]["veces"])
	if _progreso[i] >= necesarias:
		return
	_progreso[i] += 1
	_actualizar_estados()


# ---------- Interfaz (panel compacto arriba; el juego sigue corriendo) ----------

func _tw() -> Tween:
	return create_tween()


func _caja_estilo(color: Color, radio: float, borde := 0.0, color_borde := Color.BLACK) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radio * _esc))
	if borde > 0.0:
		sb.border_color = color_borde
		sb.set_border_width_all(int(borde * _esc))
	return sb


func _estilo_texto(l: Control, tam: float, color: Color, color_borde := Color.TRANSPARENT, borde := 0.0) -> void:
	if _fuente:
		l.add_theme_font_override("font", _fuente)
	l.add_theme_font_size_override("font_size", int(tam * _esc))
	l.add_theme_color_override("font_color", color)
	if borde > 0.0:
		l.add_theme_color_override("font_outline_color", color_borde)
		l.add_theme_constant_override("outline_size", int(borde * _esc))


func _nombre_tecla(accion: String) -> String:
	if not InputMap.has_action(accion):
		return "—"
	for ev in InputMap.action_get_events(accion):
		if ev is InputEventKey:
			var k: Key = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
			var n := OS.get_keycode_string(k)
			return NOMBRES_TECLA.get(n, n)
	return "—"


func _nombres_teclas(acciones: Array) -> String:
	var partes: Array[String] = []
	for a in acciones:
		partes.append(_nombre_tecla(a))
	return " ".join(partes)


func _crear_cinta() -> Control:
	var c := Control.new()
	c.clip_contents = true
	c.custom_minimum_size = Vector2(0, 10 * _esc)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var h := c.size.y
		c.draw_rect(Rect2(Vector2.ZERO, c.size), AMARILLO)
		var paso := h * 1.4
		var x := -h
		while x < c.size.x:
			c.draw_colored_polygon(PackedVector2Array([
				Vector2(x, h), Vector2(x + paso * 0.5, h),
				Vector2(x + paso * 0.5 + h, 0), Vector2(x + h, 0)]), NEGRO_CINTA)
			x += paso
	)
	return c


func _construir_hud() -> void:
	var vp := get_viewport().get_visible_rect().size
	_esc = vp.y / 720.0
	var ancho := minf(vp.x * 0.62, 760.0 * _esc)

	_capa = CanvasLayer.new()
	_capa.layer = 90
	add_child(_capa)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.offset_left = -ancho / 2.0
	_panel.offset_right = ancho / 2.0
	_panel.offset_top = 10 * _esc
	_panel.add_theme_stylebox_override("panel", _caja_estilo(PAPEL, 10, 4, AZUL_OSCURO))
	_panel.modulate.a = 0.0
	_capa.add_child(_panel)

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", int(6 * _esc))
	_panel.add_child(raiz)
	raiz.add_child(_crear_cinta())

	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", int(12 * _esc))
	margen.add_theme_constant_override("margin_right", int(12 * _esc))
	margen.add_theme_constant_override("margin_bottom", int(8 * _esc))
	raiz.add_child(margen)

	var cont := VBoxContainer.new()
	cont.add_theme_constant_override("separation", int(6 * _esc))
	margen.add_child(cont)

	# Información: foto | título y texto | teclas
	var info := HBoxContainer.new()
	info.add_theme_constant_override("separation", int(12 * _esc))
	cont.add_child(info)
	info.add_child(_marco_foto())

	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_theme_constant_override("separation", int(2 * _esc))
	info.add_child(columna)

	_titulo = Label.new()
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_estilo_texto(_titulo, 24, AMARILLO, AZUL_OSCURO, 8)
	columna.add_child(_titulo)

	_texto = Label.new()
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(200 * _esc, 0)
	_estilo_texto(_texto, 15, AZUL_OSCURO)
	columna.add_child(_texto)

	_rejilla = GridContainer.new()
	_rejilla.columns = 3
	_rejilla.add_theme_constant_override("h_separation", int(5 * _esc))
	_rejilla.add_theme_constant_override("v_separation", int(3 * _esc))
	info.add_child(_rejilla)

	# Objetivos
	var fila_obj := HBoxContainer.new()
	fila_obj.add_theme_constant_override("separation", int(8 * _esc))
	cont.add_child(fila_obj)

	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", int(6 * _esc))
	_chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_obj.add_child(_chips)

	_aviso = Label.new()
	_aviso.text = "¡MISIÓN CUMPLIDA!"
	_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_estilo_texto(_aviso, 18, VERDE, AZUL_OSCURO, 6)
	_aviso.visible = false
	fila_obj.add_child(_aviso)

	# Botones (sin foco: Enter / Espacio no deben activarlos mientras se juega)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", int(8 * _esc))
	cont.add_child(fila)

	_btn_saltar = Button.new()
	_btn_saltar.text = "Saltar"
	_btn_saltar.flat = true
	_btn_saltar.focus_mode = Control.FOCUS_NONE
	_estilo_texto(_btn_saltar, 14, AZUL)
	_btn_saltar.add_theme_color_override("font_hover_color", AZUL_OSCURO)
	_btn_saltar.pressed.connect(func(): _terminar(false))   # Saltar NO cuenta como completado
	fila.add_child(_btn_saltar)

	_contador = Label.new()
	_contador.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contador.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_contador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_estilo_texto(_contador, 15, AZUL_OSCURO)
	fila.add_child(_contador)

	_btn_siguiente = Button.new()
	_btn_siguiente.focus_mode = Control.FOCUS_NONE
	_estilizar_boton(_btn_siguiente, AMARILLO, AZUL_OSCURO)
	_btn_siguiente.pressed.connect(_on_siguiente)
	fila.add_child(_btn_siguiente)

	_tw().tween_property(_panel, "modulate:a", 1.0, 0.4)


func _marco_foto() -> Control:
	var marco := PanelContainer.new()
	marco.custom_minimum_size = Vector2(78 * _esc, 78 * _esc)
	marco.add_theme_stylebox_override("panel", _caja_estilo(Color("dcecfb"), 8, 3, AZUL_OSCURO))
	var m := MarginContainer.new()
	for lado in ["left", "top", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + lado, int(3 * _esc))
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


func _estilizar_boton(btn: Button, base: Color, color_texto: Color) -> void:
	_estilo_texto(btn, 17, color_texto)
	btn.add_theme_color_override("font_hover_color", color_texto)
	btn.add_theme_color_override("font_pressed_color", color_texto)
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
		sb.border_width_bottom = int(5 * _esc)
		sb.set_corner_radius_all(int(9 * _esc))
		sb.content_margin_left = 18 * _esc
		sb.content_margin_right = 18 * _esc
		sb.content_margin_top = 4 * _esc
		sb.content_margin_bottom = 4 * _esc
		btn.add_theme_stylebox_override(estado, sb)


func _tecla(t: String) -> Control:
	var p := PanelContainer.new()
	var sb := _caja_estilo(Color.WHITE, 5, 2, AZUL_OSCURO)
	sb.border_width_bottom = int(3 * _esc)
	sb.set_content_margin_all(2 * _esc)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estilo_texto(l, 12, AZUL_OSCURO)
	p.add_child(l)
	return p


func _etiqueta(t: String, encabezado := false) -> Label:
	var l := Label.new()
	l.text = t
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if encabezado else HORIZONTAL_ALIGNMENT_LEFT
	_estilo_texto(l, 11 if encabezado else 13, AZUL if encabezado else AZUL_OSCURO)
	return l


func _chip(texto: String) -> Label:
	var pc := PanelContainer.new()
	var sb := _caja_estilo(Color.WHITE, 8, 2, AZUL_OSCURO)
	sb.content_margin_left = 10 * _esc
	sb.content_margin_right = 10 * _esc
	sb.content_margin_top = 2 * _esc
	sb.content_margin_bottom = 2 * _esc
	pc.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = texto
	_estilo_texto(l, 14, AZUL_OSCURO)
	pc.add_child(l)
	_chips.add_child(pc)
	return l


# ---------- Páginas ----------

func _mostrar_pagina(i: int, animar: bool) -> void:
	_pagina = clampi(i, 0, PASOS.size() - 1)
	var p: Dictionary = PASOS[_pagina]
	_titulo.text = p["titulo"]
	_texto.text = p["texto"]

	for h in _rejilla.get_children():
		_rejilla.remove_child(h)
		h.queue_free()
	var teclas: Array = p["teclas"]
	_rejilla.visible = not teclas.is_empty()
	if not teclas.is_empty():
		for c in ["ACCIÓN", "JUGADOR 1", "JUGADOR 2"]:
			_rejilla.add_child(_etiqueta(c, true))
		for f in teclas:
			_rejilla.add_child(_etiqueta(f[0]))
			_rejilla.add_child(_tecla(_nombres_teclas(f[1])))
			_rejilla.add_child(_tecla(_nombres_teclas(f[2])))

	for h in _chips.get_children():
		_chips.remove_child(h)
		h.queue_free()
	_estados.clear()
	_progreso.clear()
	for obj in p["objetivos"]:
		_estados.append(_chip(obj["etiqueta"]))
		_progreso.append(0)

	_contador.text = "%d / %d" % [_pagina + 1, PASOS.size()]
	var es_ultima := _pagina == PASOS.size() - 1
	_btn_siguiente.text = "VOLVER AL MENÚ" if es_ultima else "SIGUIENTE"
	_btn_saltar.visible = not es_ultima
	_aviso.visible = false
	_paso_completo = false

	_preparar_mundo(p["id"])
	_actualizar_estados()

	if animar:
		_panel.modulate.a = 0.0
		_tw().tween_property(_panel, "modulate:a", 1.0, 0.25)


func _actualizar_estados() -> void:
	var objetivos: Array = PASOS[_pagina]["objetivos"]
	var todo := true
	for i in objetivos.size():
		var necesarias := int(objetivos[i]["veces"])
		var hechas := mini(_progreso[i], necesarias)
		var etiqueta: String = objetivos[i]["etiqueta"]
		if is_instance_valid(_estados[i]):
			if hechas >= necesarias:
				_estados[i].text = "✔ " + etiqueta
				_estados[i].add_theme_color_override("font_color", VERDE)
			else:
				_estados[i].text = etiqueta if necesarias == 1 else "%s  %d/%d" % [etiqueta, hechas, necesarias]
				_estados[i].add_theme_color_override("font_color", AZUL_OSCURO)
		if hechas < necesarias:
			todo = false

	var estaba_completo := _paso_completo
	_paso_completo = todo
	_btn_siguiente.disabled = not todo
	_aviso.visible = todo and not objetivos.is_empty()
	if todo and not estaba_completo and not objetivos.is_empty():
		_aviso.modulate.a = 0.0
		_tw().tween_property(_aviso, "modulate:a", 1.0, 0.25)
		if auto_avanzar:
			var pag := _pagina
			get_tree().create_timer(1.8).timeout.connect(func():
				if pag == _pagina and _paso_completo and not _terminado:
					_on_siguiente()
			)


func _on_siguiente() -> void:
	if not _paso_completo:
		return
	if _pagina < PASOS.size() - 1:
		_mostrar_pagina(_pagina + 1, true)
	else:
		_terminar(true)   # llegó al final: el tutorial cuenta como completado


func _terminar(completado := false) -> void:
	if _terminado:
		return
	_terminado = true
	if completado:
		Progreso.marcar_tutorial_completado()
	_limpiar_temporales()
	tutorial_terminado.emit()
	if siguiente_escena == "":
		push_error("tutorial_nivel: 'Siguiente Escena' está vacía. Asígnale la escena del menú en el inspector.")
		_capa.visible = false
	elif not ResourceLoader.exists(siguiente_escena):
		push_error("tutorial_nivel: no existe la escena '%s'. Revisa la ruta en 'Siguiente Escena'." % siguiente_escena)
		_capa.visible = false
	else:
		get_tree().change_scene_to_file(siguiente_escena)
