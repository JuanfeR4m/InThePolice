extends Node

const PRESIONES := 20
const CAIDA_REANIMAR := 0.1
const TIEMPO_AYUDA := 3.0
const INVULNERABLE_REANIMADO := 2.0
const ALTURA_TEXTO := 4.1    # encima de la barra de vida (que está a 3.7)
const ALTURA_AVISO := 5.0    # solo se usa si el aviso se crea por código
const TAMANO_TEXTO := 48
const COLOR_TEXTO := Color(0.8, 0.8, 0.8)
const COLOR_TEXTO_LISTO := Color("5FB88B")
const MODO_PRESIONAR := 1     # "PRESIONA" en AvisoTecla.ACCIONES
const RADIO_AVISO := 5.0     # a esta distancia el compañero ve aparecer su tecla
const VEL_ANIM := 14.0       # rapidez de las animaciones del aviso
const PULSO := 1.35          # tamaño del saltito al pulsar
const COLOR_PROPIA := Color("F2B632")
const COLOR_AYUDA := Color("5FB88B")

@export var vida = 6
@export var invulnerable = 0.3
## Opcional: solo si NO pones el AvisoTecla como hijo del personaje
@export var escena_aviso: PackedScene

@onready var pj = get_parent()
@onready var vida_maxima = vida

var reloj = 0.0
var progreso = 0.0
var texto: Label3D = null
var aviso: AvisoTecla = null
var aviso_en_escena := false   # true si el aviso ya está puesto en la escena del personaje
var escala_tecla := [0.0, 0.0]
var x_tecla := []              # posiciones originales de las teclas [E, ENTER]


func _ready():
	# Si pusiste un AvisoTecla como hijo del personaje, lo escondemos hasta que se desmaye
	for hijo in pj.get_children():
		if hijo is AvisoTecla:
			aviso = hijo
			aviso_en_escena = true
			aviso.visible = false
			break


func _physics_process(delta):
	reloj = maxf(reloj - delta, 0.0)
	if pj.desmayado:
		reanimar(delta)


func recibir_golpe(danio):
	if pj.desmayado:
		return
	if reloj > 0.001:
		print(pj.name, " golpe ignorado (invulnerable %.2f s)" % reloj)
		return
	vida = maxi(vida - danio, 0)
	reloj = invulnerable
	print(pj.name, " vida: ", vida)
	if vida == 0:
		desmayar()


func desmayar():
	pj.desmayado = true
	progreso = 0.0
	pj.poner_gris(true)
	texto = Label3D.new()
	texto.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	texto.no_depth_test = true
	texto.pixel_size = 0.008
	texto.font_size = TAMANO_TEXTO
	texto.outline_size = 12
	texto.modulate = COLOR_TEXTO
	texto.outline_modulate = Color(0.1, 0.1, 0.1)
	texto.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	texto.position = Vector3(0.0, ALTURA_TEXTO, 0.0)
	pj.add_child(texto)
	if aviso_en_escena:
		aviso.visible = true
	elif escena_aviso != null:
		aviso = escena_aviso.instantiate() as AvisoTecla
		if aviso != null:
			# La posición se pone antes de add_child: AvisoTecla guarda su altura en _ready
			aviso.position = Vector3(0.0, ALTURA_AVISO, 0.0)
			pj.add_child(aviso)
	if is_instance_valid(aviso):
		aviso.configurar(MODO_PRESIONAR, false)
		# Cada tecla con su color: la propia amarilla, la del compañero verde
		var es_j2 = pj.sufijo == "2"
		aviso.material_j1.set_shader_parameter("color_resalte", COLOR_AYUDA if es_j2 else COLOR_PROPIA)  # E
		aviso.material_j2.set_shader_parameter("color_resalte", COLOR_PROPIA if es_j2 else COLOR_AYUDA)  # ENTER
		aviso.accion.text = "PRESIONA"
		aviso.simbolo.text = ""
		# Las teclas arrancan encogidas para que "salten" al aparecer
		if x_tecla.is_empty():
			x_tecla = [aviso.tecla_j1.position.x, aviso.tecla_j2.position.x]
		escala_tecla = [0.0, 0.0]
		aviso.tecla_j1.scale = Vector3.ZERO
		aviso.tecla_j2.scale = Vector3.ZERO


func reanimar(delta):
	if hay_ayuda():
		progreso += delta / TIEMPO_AYUDA
	else:
		progreso = maxf(progreso - CAIDA_REANIMAR * delta, 0.0)
	var accion = pj._accion("interactuar")
	if Input.is_action_just_pressed(accion):
		progreso += 1.0 / PRESIONES
	_actualizar_mensaje(accion, delta)
	if progreso >= 1.0:
		levantar()


func _actualizar_mensaje(accion: String, delta: float):
	var pct = int(progreso * 100.0)
	texto.modulate = COLOR_TEXTO.lerp(COLOR_TEXTO_LISTO, clampf(progreso, 0.0, 1.0))
	if is_instance_valid(aviso):
		texto.text = "¡Desmayado! %d%%" % pct
		_actualizar_aviso(accion, delta)
	else:
		# Respaldo si no hay aviso
		texto.text = "¡Desmayado! [%s] x%d · %d%%" % [nombre_tecla(accion), PRESIONES, pct]


## Solo la tecla propia; la del compañero aparece cuando él está cerca
func _actualizar_aviso(accion: String, delta: float):
	aviso.global_basis = Basis.IDENTITY   # que no gire con el personaje
	var propia = 1 if pj.sufijo == "2" else 0   # 0 = E, 1 = ENTER
	var otra = 1 - propia
	var companero = _companero_cerca()
	var hay_companero = companero != null

	var pulsadas = [false, false]
	pulsadas[propia] = Input.is_action_pressed(accion)
	if hay_companero:
		pulsadas[otra] = Input.is_action_pressed(companero._accion("interactuar"))
	var ver = [false, false]
	ver[propia] = true
	ver[otra] = hay_companero

	# En la escena, tecla_j1 es la E y tecla_j2 es el ENTER
	# siguiente: 0 = las dos, 1 = solo E, 2 = solo ENTER
	aviso.mostrar_estado(pulsadas[0], pulsadas[1], 0 if hay_companero else propia + 1)
	aviso.accion.text = "PRESIONA o MANTÉN" if hay_companero else "PRESIONA"
	aviso.simbolo.text = "o" if hay_companero else ""

	var teclas = [aviso.tecla_j1, aviso.tecla_j2]   # [E, ENTER]
	var suave = 1.0 - exp(-VEL_ANIM * delta)
	var centro = (x_tecla[0] + x_tecla[1]) * 0.5
	for i in 2:
		escala_tecla[i] = lerpf(escala_tecla[i], 1.0 if ver[i] else 0.0, suave)
		if i == propia and Input.is_action_just_pressed(accion):
			escala_tecla[i] = PULSO   # saltito al pulsar
		teclas[i].scale = Vector3.ONE * escala_tecla[i]
		teclas[i].visible = escala_tecla[i] > 0.02
		# Sola, la tecla va centrada; con compañero cerca, las dos se separan
		var x_meta = x_tecla[i] if hay_companero else centro
		teclas[i].position.x = lerpf(teclas[i].position.x, x_meta, suave)


## Compañero de pie dentro de RADIO_AVISO (null si no hay)
func _companero_cerca():
	for nodo in get_tree().get_nodes_in_group("jugador"):
		if nodo == pj or nodo.desmayado:
			continue
		var d = Vector2(nodo.global_position.x - pj.global_position.x,
				nodo.global_position.z - pj.global_position.z).length()
		if d <= RADIO_AVISO:
			return nodo
	return null


## Nombre legible de la tecla (o botón del control) asignada a una acción
func nombre_tecla(accion: String) -> String:
	if not InputMap.has_action(accion):
		return "?"
	var eventos = InputMap.action_get_events(accion)
	for ev in eventos:
		if ev is InputEventKey:
			var codigo = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
			return OS.get_keycode_string(codigo)
	if not eventos.is_empty():
		return eventos[0].as_text()
	return "?"


func hay_ayuda():
	for nodo in get_tree().get_nodes_in_group("jugador"):
		if nodo == pj or nodo.desmayado:
			continue
		var distancia = Vector2(nodo.global_position.x - pj.global_position.x,
				nodo.global_position.z - pj.global_position.z).length()
		if distancia <= pj.RADIO_AYUDA and Input.is_action_pressed(nodo._accion("interactuar")):
			return true
	return false


func levantar():
	pj.desmayado = false
	pj.poner_gris(false)
	vida = vida_maxima
	progreso = 0.0
	reloj = INVULNERABLE_REANIMADO
	texto.queue_free()
	texto = null
	if is_instance_valid(aviso):
		if aviso_en_escena:
			aviso.visible = false   # se queda en la escena, solo se esconde
		else:
			aviso.queue_free()
			aviso = null
