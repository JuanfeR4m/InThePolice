class_name TransicionNoche
extends CanvasLayer
## Al caer la noche: el video entra como un cambio de cámara, el juego se pausa (menos el
## ambiente, que se arma de noche detrás del video), y al terminar el video sale y se reanuda
## (la música de la noche empieza con la señal "terminada").

signal terminada

## Arrastra aquí transicion_noche.ogv
@export var video: VideoStream
## Opcional: recursos de la noche que se cargan en segundo plano mientras suena el video
@export var rutas_precarga: Array[String] = []
## Segundos que corre TODO el juego tapado por el video antes de pausar (debe ser mayor
## que duracion_entrada). Después se pausa todo menos el ambiente de la noche.
@export var segundos_de_carga := 1.5
## Extra de invulnerabilidad de los policías al reanudar (s)
@export var margen_invulnerable := 1.0
@export_group("Animación")
@export var duracion_entrada := 0.6
@export var duracion_salida := 0.6
## Cuánto de la pantalla recorre al entrar/salir (1.0 = un ancho completo)
@export var recorrido := 0.4
@export var inclinacion_grados := 2.5
@export var zoom_inicial := 1.12
@export_group("Sonidos")
@export var sonido_entrada := "res://assets/sonidos/quick_wind_transition_smooth.wav"
@export var sonido_salida := "res://assets/sonidos/wind_transition_departure.wav"
@export var volumen_sonidos_db := 0.0

var reproduciendo := false
var fondo: ColorRect
var vista: Control            # contiene el video; es lo que se desliza
var reproductor: VideoStreamPlayer
var p_entrada: AudioStreamPlayer
var p_salida: AudioStreamPlayer
var fin_video := false


func _ready():
	# El audio de la partida busca este grupo para cambiar de canción al terminar
	add_to_group("transicion_noche")
	# Sigue funcionando con el juego en pausa
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	visible = false

	fondo = ColorRect.new()
	fondo.color = Color(0, 0, 0, 0)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fondo)

	vista = Control.new()
	vista.set_anchors_preset(Control.PRESET_FULL_RECT)
	vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vista)

	reproductor = VideoStreamPlayer.new()
	reproductor.stream = video
	reproductor.expand = true
	reproductor.set_anchors_preset(Control.PRESET_FULL_RECT)
	reproductor.finished.connect(func(): fin_video = true)
	vista.add_child(reproductor)

	p_entrada = _crear_sonido(sonido_entrada)
	p_salida = _crear_sonido(sonido_salida)

	# Juego puede estar más abajo en el árbol: se conecta cuando ya existe
	await get_tree().process_frame
	var juego = get_tree().get_first_node_in_group("juego")
	if juego != null:
		juego.fase_cambio.connect(_al_cambiar_fase)


func _crear_sonido(ruta: String) -> AudioStreamPlayer:
	var p = AudioStreamPlayer.new()
	if ResourceLoader.exists(ruta):
		p.stream = load(ruta)
	else:
		push_warning("No se encontró el sonido: " + ruta)
	p.volume_db = volumen_sonidos_db
	add_child(p)
	return p


func _al_cambiar_fase(fase: int):
	if fase == Juego.Fase.NOCHE:
		reproducir()


## También puedes llamarla tú: $TransicionNoche.reproducir()
func reproducir():
	if reproduciendo or video == null:
		return
	reproduciendo = true
	fin_video = false
	for ruta in rutas_precarga:
		ResourceLoader.load_threaded_request(ruta)

	# El ambiente de la noche (cielo, caídas, fuego, basura) usa tweens largos:
	# debe seguir corriendo aunque el resto del juego esté en pausa
	var ambiente = get_tree().get_first_node_in_group("ambiente_noche")
	if ambiente != null:
		ambiente.process_mode = Node.PROCESS_MODE_ALWAYS

	# Los policías no reciben daño mientras la noche se prepara ni al volver
	_hacer_inmortales(segundos_de_carga + margen_invulnerable)

	# Entrada: el video "se pone" como un cambio de cámara
	_preparar_entrada()
	visible = true
	if p_entrada.stream != null:
		p_entrada.play()
	reproductor.play()
	_animar_entrada()

	# El juego sigue corriendo tapado por el video: aquí arranca el montaje de la noche
	await get_tree().create_timer(maxf(segundos_de_carga, duracion_entrada + 0.1)).timeout
	get_tree().paused = true   # nada se mueve (menos el ambiente); el reloj de Juego se detiene

	while not fin_video:
		await get_tree().process_frame
	# Si la carga tarda más que el video, queda en negro hasta que termine
	for ruta in rutas_precarga:
		while ResourceLoader.load_threaded_get_status(ruta) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame

	# Salida: el video se va y aparece el juego
	if p_salida.stream != null:
		p_salida.play()
	var salida := _animar_salida()
	await salida.finished

	visible = false
	# Si la partida terminó mientras tanto, no se quita la pausa de la pantalla final
	var partida = get_tree().current_scene.get_node_or_null("Partida")
	if partida == null or partida.get("estado") == 0:   # 0 = JUGANDO
		get_tree().paused = false
	# El ambiente vuelve a pausarse con el juego como siempre
	if is_instance_valid(ambiente):
		ambiente.process_mode = Node.PROCESS_MODE_INHERIT
	reproduciendo = false
	terminada.emit()   # el audio cambia a la música de la noche


## Pone la invulnerabilidad de Salud en `segundos` (el golpe se ignora mientras reloj > 0)
func _hacer_inmortales(segundos: float):
	for jugador in get_tree().get_nodes_in_group("jugador"):
		var salud = jugador.get_node_or_null("Salud")
		if salud != null:
			salud.reloj = maxf(salud.reloj, segundos)


func _preparar_entrada():
	var tam = get_viewport().get_visible_rect().size
	vista.pivot_offset = tam * 0.5
	vista.position = Vector2(tam.x * recorrido, 0.0)
	vista.scale = Vector2.ONE * zoom_inicial
	vista.rotation_degrees = inclinacion_grados
	vista.modulate.a = 0.0
	fondo.color.a = 0.0


func _nuevo_tween() -> Tween:
	var t := create_tween().set_parallel(true)
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)   # sigue con el juego en pausa
	return t


func _animar_entrada() -> Tween:
	var t := _nuevo_tween()
	# Se desliza rápido y frena suave al llegar
	t.tween_property(vista, "position", Vector2.ZERO, duracion_entrada) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(vista, "scale", Vector2.ONE, duracion_entrada) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(vista, "rotation_degrees", 0.0, duracion_entrada) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(vista, "modulate:a", 1.0, duracion_entrada * 0.5)
	t.tween_property(fondo, "color:a", 1.0, duracion_entrada)
	return t


func _animar_salida() -> Tween:
	var tam = get_viewport().get_visible_rect().size
	var t := _nuevo_tween()
	# Arranca despacio y sale disparado hacia la izquierda
	t.tween_property(vista, "position", Vector2(-tam.x * recorrido, 0.0), duracion_salida) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_property(vista, "scale", Vector2.ONE * 0.92, duracion_salida) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(vista, "rotation_degrees", -inclinacion_grados, duracion_salida) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(vista, "modulate:a", 0.0, duracion_salida * 0.6) \
		.set_delay(duracion_salida * 0.4)
	t.tween_property(fondo, "color:a", 0.0, duracion_salida)
	return t
