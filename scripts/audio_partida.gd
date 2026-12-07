extends Node

## Ruta de la carpeta de sonidos
@export var carpeta: String = "res://assets/sonidos/"
## Canción que suena después del video de la noche
@export var archivo_musica_noche: String = "audio_3min_bajo_resuelto_inicio_acoplado.mp3"
@export var volumen_musica_db: float = -8.0
@export var volumen_efectos_db: float = 0.0

var p_inicio: AudioStreamPlayer
var p_musica: AudioStreamPlayer
var p_noche: AudioStreamPlayer
var p_fin: AudioStreamPlayer
var terminada: bool = false


func _ready():
	await get_tree().process_frame
	var menu = get_tree().get_first_node_in_group("menu_inicio")
	if menu != null:
		await menu.iniciar

	p_inicio = _crear_player("inicio_partida.mp3", volumen_efectos_db)
	p_musica = _crear_player("instrumental.mp3", volumen_musica_db)
	p_noche = _crear_player(archivo_musica_noche, volumen_musica_db)
	p_fin = _crear_player("fin_partida.mp3", volumen_efectos_db)

	if p_musica.stream is AudioStreamMP3:
		p_musica.stream.loop = true
	if p_noche.stream is AudioStreamMP3:
		p_noche.stream.loop = true

	p_inicio.finished.connect(_empezar_musica)
	if p_inicio.stream != null:
		p_inicio.play()
	else:
		_empezar_musica()

	# Al terminar el video de la noche, cambia la canción
	var transicion = get_tree().get_first_node_in_group("transicion_noche")
	if transicion != null:
		transicion.terminada.connect(_empezar_musica_noche)


func _crear_player(archivo: String, volumen: float) -> AudioStreamPlayer:
	var p = AudioStreamPlayer.new()
	var ruta = carpeta + archivo
	if ResourceLoader.exists(ruta):
		p.stream = load(ruta)
	else:
		push_warning("No se encontró el sonido: " + ruta)
	p.volume_db = volumen
	add_child(p)
	return p


func _empezar_musica():
	if terminada or p_musica.stream == null:
		return
	p_musica.play()


## Corta la primera canción y pone la de la noche
func _empezar_musica_noche():
	if terminada:
		return
	p_inicio.stop()
	p_musica.stop()
	if p_noche.stream != null:
		p_noche.play()
	else:
		push_warning("No hay música de noche: se queda la de día")
		_empezar_musica()


func derrota():
	_terminar("fin_partida.mp3")


func victoria():
	_terminar("fin_partida2.mp3")


func _terminar(archivo: String):
	if terminada:
		return
	terminada = true
	p_inicio.stop()
	p_musica.stop()
	p_noche.stop()
	var ruta = carpeta + archivo
	if ResourceLoader.exists(ruta):
		p_fin.stream = load(ruta)
		p_fin.play()
	var hud = get_tree().get_first_node_in_group("hud")
	if hud != null:
		if hud.has_method("detener_tiempo"):
			hud.detener_tiempo()
