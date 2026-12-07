extends CanvasLayer

signal reintentar
signal ir_al_menu

const FUENTE_TITULO := preload("res://assets/fuentes/RubikSprayPaint-Regular.ttf")
const FUENTE_GRAFITI := preload("res://assets/fuentes/SedgwickAveDisplay-Regular.ttf")

const AZUL_OSCURO := Color("0d2a5c")
const AMARILLO := Color("f5b700")
const AMARILLO_OSCURO := Color("c98f00")
const ROJO := Color("e62e2e")
const ROJO_OSCURO := Color("5a1414")
const AZUL := Color("1e88e5")
const GRIS := Color(0.62, 0.62, 0.68)
const PAPEL_DERROTA := Color("fbefee")
const VELO_DERROTA := Color(0.16, 0.02, 0.04, 0.88)
const NOTA_DERROTA := Color("ffd6d6")

const ANCHO_DISENO := 1280.0
const ALTO_DISENO := 720.0
const ESPERA_BOTONES := 1.2
const SACUDIDA := 1.6
const POSICION_RANGO_DERROTA := 376.0
const RANGOS := ["NOVATO", "OFICIAL", "SARGENTO", "COMISARIO"]
const MENSAJES := [
	"Se salvaron por poco. A entrenar más, agentes.",
	"Buen trabajo. Las calles respiran más tranquilas.",
	"Gran equipo. Casi perfecto.",
	"¡Perfecto! Ni un administrativo perdido.",
]
const CONSEJO_DESMAYO := "Si tu compañero cae, quédate a su lado y mantén E o ENTER: lo levantas en 3 segundos."
const CONSEJO_ADMIN := "De noche los atacantes van por los administrativos. Empújalos antes de que lleguen."
const CONSEJO_GENERAL := "Resuelve los incidentes rápido: cada uno que se ignora sube la Ira."

var gano := false
var motivo := ""
var salvados := -1
var total_administrativos := 10
var tiempo_usado := 0.0
var mejor_tiempo := 0.0
var resueltos := 0
var escalados := 0
var intentos := 1

var escala_base := 1.0
var botones_activos := false

@onready var velo: ColorRect = %Velo
@onready var carta: Control = %Carta
@onready var papel: Panel = %Papel
@onready var pancarta: Panel = %Pancarta
@onready var titulo: Label = %Titulo
@onready var subtitulo: Label = %Subtitulo
@onready var placa: Panel = %Placa
@onready var simbolo: Label = %Simbolo
@onready var estrellas: HBoxContainer = %Estrellas
@onready var rango: Label = %Rango
@onready var filas: VBoxContainer = %Filas
@onready var nota: Panel = %Nota
@onready var texto_nota: Label = %TextoNota
@onready var sello: Label = %Sello
@onready var confeti: Node2D = %Confeti
@onready var boton_reintentar: Button = %BotonReintentar
@onready var boton_menu: Button = %BotonMenu

func configurar(datos: Dictionary) -> void:
	gano = datos.get("gano", false)
	motivo = datos.get("motivo", "")
	salvados = datos.get("salvados", -1)
	total_administrativos = datos.get("total_administrativos", 10)
	tiempo_usado = datos.get("tiempo_usado", 0.0)
	mejor_tiempo = datos.get("mejor_tiempo", 0.0)
	resueltos = datos.get("resueltos", 0)
	escalados = datos.get("escalados", 0)
	intentos = datos.get("intentos", 1)

static func estrellas_por_salvados(n: int, total := 10) -> int:
	var parte := float(n) / float(maxi(total, 1))
	if parte >= 0.9:
		return 3
	if parte >= 0.7:
		return 2
	if parte >= 0.5:
		return 1
	return 0

func _ready() -> void:
	ajustar_escala()
	get_viewport().size_changed.connect(ajustar_escala)
	boton_reintentar.pressed.connect(reintentar.emit)
	boton_menu.pressed.connect(ir_al_menu.emit)
	if gano:
		llenar_victoria()
	else:
		llenar_derrota()
	animar()
	await get_tree().create_timer(ESPERA_BOTONES, true).timeout
	botones_activos = true
	boton_reintentar.disabled = false
	boton_menu.disabled = false
	boton_reintentar.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if botones_activos and event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_R:
		reintentar.emit()

func ajustar_escala() -> void:
	var pantalla := get_viewport().get_visible_rect().size
	escala_base = minf(pantalla.x / ANCHO_DISENO, pantalla.y / ALTO_DISENO)
	carta.scale = Vector2(escala_base, escala_base)
	confeti.scale = Vector2(escala_base, escala_base)

func llenar_victoria() -> void:
	var n := estrellas_por_salvados(salvados, total_administrativos)
	titulo.text = "¡VICTORIA!"
	subtitulo.text = motivo
	rango.text = RANGOS[n]
	texto_nota.text = MENSAJES[n]
	for i in 3:
		if i >= n:
			estrellas.get_child(i).modulate = GRIS
	agregar_fila("SALVADOS", "%d de %d" % [salvados, total_administrativos])
	agregar_fila("INCIDENTES RESUELTOS", str(resueltos))
	agregar_fila("TIEMPO", formato_tiempo(tiempo_usado))
	agregar_fila("MEJOR TIEMPO", formato_tiempo(mejor_tiempo))
	sello.visible = mejor_tiempo > 0.0 and absf(tiempo_usado - mejor_tiempo) < 0.01

func llenar_derrota() -> void:
	velo.color = VELO_DERROTA
	papel.add_theme_stylebox_override("panel", caja(PAPEL_DERROTA, 26, 6, ROJO_OSCURO))
	pancarta.add_theme_stylebox_override("panel", caja(ROJO_OSCURO, 18, 6, Color("2a0a0a")))
	titulo.add_theme_color_override("font_color", Color.WHITE)
	titulo.add_theme_color_override("font_outline_color", ROJO)
	nota.add_theme_stylebox_override("panel", caja(NOTA_DERROTA, 6, 3, ROJO))
	placa.add_theme_stylebox_override("panel", caja(Color("2a0a0a"), 105, 9, ROJO))
	simbolo.text = "✖"
	simbolo.add_theme_color_override("font_color", ROJO)
	estrellas.visible = false
	titulo.text = "DERROTA"
	subtitulo.text = motivo
	subtitulo.add_theme_color_override("font_color", ROJO_OSCURO)
	rango.add_theme_color_override("font_color", ROJO_OSCURO)
	rango.position.y = POSICION_RANGO_DERROTA
	rango.text = "FUERA DE SERVICIO"
	texto_nota.text = elegir_consejo()
	agregar_fila("SALVADOS", "%d de %d" % [salvados, total_administrativos])
	agregar_fila("INCIDENTES IGNORADOS", str(escalados))
	agregar_fila("AGUANTARON", formato_tiempo(tiempo_usado))
	agregar_fila("INTENTO", "#%d" % intentos)

func elegir_consejo() -> String:
	if motivo.contains("desmayaron"):
		return CONSEJO_DESMAYO
	if motivo.contains("administrativos"):
		return CONSEJO_ADMIN
	return CONSEJO_GENERAL

func caja(color: Color, radio: int, borde: int, color_borde: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radio)
	sb.border_color = color_borde
	sb.set_border_width_all(borde)
	return sb

func agregar_fila(nombre: String, valor: String) -> void:
	var color_texto := AZUL_OSCURO if gano else ROJO_OSCURO
	var fila := HBoxContainer.new()
	fila.custom_minimum_size = Vector2(0, 46)
	fila.add_theme_constant_override("separation", 14)
	var etiqueta := Label.new()
	etiqueta.text = nombre
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_override("font", FUENTE_GRAFITI)
	etiqueta.add_theme_font_size_override("font_size", 30)
	etiqueta.add_theme_color_override("font_color", color_texto)
	fila.add_child(etiqueta)
	var fondo := PanelContainer.new()
	fondo.custom_minimum_size = Vector2(190, 0)
	var estilo := caja(Color.WHITE, 10, 3, color_texto)
	estilo.border_width_bottom = 6
	estilo.content_margin_left = 12
	estilo.content_margin_right = 12
	fondo.add_theme_stylebox_override("panel", estilo)
	var dato := Label.new()
	dato.text = valor
	dato.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dato.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dato.add_theme_font_override("font", FUENTE_TITULO)
	dato.add_theme_font_size_override("font_size", 28)
	dato.add_theme_color_override("font_color", color_texto)
	fondo.add_child(dato)
	fila.add_child(fondo)
	filas.add_child(fila)

func animar() -> void:
	velo.modulate.a = 0.0
	carta.modulate.a = 0.0
	carta.scale = Vector2(escala_base * 0.6, escala_base * 0.6)
	pancarta.scale = Vector2(2.6, 2.6)
	pancarta.modulate.a = 0.0
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(velo, "modulate:a", 1.0, 0.35)
	t.tween_callback(entrar_carta)

func entrar_carta() -> void:
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel()
	t.tween_property(carta, "modulate:a", 1.0, 0.25)
	t.tween_property(carta, "scale", Vector2(escala_base, escala_base), 0.45) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(pancarta, "modulate:a", 1.0, 0.2).set_delay(0.3)
	t.tween_property(pancarta, "scale", Vector2.ONE, 0.4).set_delay(0.3) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var n := filas.get_child_count()
	for i in n:
		var fila: Control = filas.get_child(i)
		fila.modulate.a = 0.0
		t.tween_property(fila, "modulate:a", 1.0, 0.25).set_delay(0.7 + 0.18 * i)
	if gano:
		llenar_estrellas()
		for particulas in confeti.get_children():
			particulas.emitting = true
	else:
		temblar()

func llenar_estrellas() -> void:
	for i in estrellas.get_child_count():
		var e: Control = estrellas.get_child(i)
		e.pivot_offset = e.size / 2.0
		e.scale = Vector2.ZERO
		var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		t.tween_interval(1.0 + 0.25 * i)
		t.tween_property(e, "scale", Vector2.ONE, 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if sello.visible:
		sello.scale = Vector2(3.0, 3.0)
		var s := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		s.tween_interval(1.8)
		s.tween_property(sello, "scale", Vector2.ONE, 0.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func temblar() -> void:
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_interval(0.5)
	for i in 6:
		t.tween_property(carta, "rotation_degrees", SACUDIDA * (1 if i % 2 == 0 else -1), 0.06)
	t.tween_property(carta, "rotation_degrees", 0.0, 0.06)

static func formato_tiempo(segundos: float) -> String:
	var s := int(round(segundos))
	return "%02d:%02d" % [floori(s / 60.0), s % 60]
