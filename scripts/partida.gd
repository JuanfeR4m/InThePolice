extends Node

enum Estado { JUGANDO, GANO, PERDIO }

const PANTALLA_FIN := preload("res://escenas/hud/fin_partida.tscn")
const ESCENA_MENU := "res://escenas/main.tscn"

const MINIMO_SALVADOS := 3
const TOTAL_ADMINISTRATIVOS := 6


# El tiempo y las fases (día, noche, amanecer) los lleva SOLO el nodo Juego.
# Partida decide cuándo se gana o se pierde y avisa al HUD.
@export var metas = 0

@export var sistema_sol: SistemaSol
@export var hora_inicio = 9.0
@export var hora_atardecer = 18.0
@export var hora_fin = 21.0

static var intentos = 1
static var mejor = 0.0

var estado = Estado.JUGANDO
var hechas = 0
var _juego_conectado = false
var motivo_fin := ""
var hud = null
var generador_incidentes = null


func _ready():
	print("intento ", intentos, " · mejor tiempo ", snappedf(mejor, 0.01))


func _physics_process(delta):
	if estado != Estado.JUGANDO:
		return

	conectar_juego()
	actualizar_sol()
	sincronizar_hud()
	conectar_ira()
	revisar_administrativos()
	revisar_jugadores()
	if estado != Estado.JUGANDO:
		return


# Cuando Juego se queda sin tiempo (terminó el amanecer) se gana
func conectar_juego():
	if _juego_conectado:
		return
	var j = _juego()
	if j == null:
		return
	_juego_conectado = true
	j.tiempo_agotado.connect(ganar)


func actualizar_sol():
	var j = _juego()
	if sistema_sol == null or j == null:
		return
	var t = j.transcurrido
	var hora
	if j.fase == Juego.Fase.DIA:
		hora = lerpf(hora_inicio, hora_atardecer, t / j.duracion_dia)
	elif j.fase == Juego.Fase.NOCHE:
		hora = lerpf(hora_atardecer, hora_fin, (t - j.duracion_dia) / j.duracion_noche)
	else:
		hora = hora_fin   # amanecer: el cielo se queda como al final de la noche
	sistema_sol.ciclo.hora = hora


func avisar_meta():
	if estado != Estado.JUGANDO:
		return
	hechas += 1
	print("meta ", hechas, " de ", metas)
	if metas > 0 and hechas >= metas:
		ganar()


func ganar():
	var j = _juego()
	if j != null and j.administrativos < MINIMO_SALVADOS:
		perder("Se perdieron demasiados administrativos")
		return
	terminar(Estado.GANO, "Llegaron al amanecer con el edificio a salvo")



func perder(motivo: String):
	terminar(Estado.PERDIO, motivo)



func sincronizar_hud():
	var j = _juego()
	if hud == null:
		hud = get_tree().get_first_node_in_group("hud")
		if hud == null:
			return
		if j != null:
			hud.tiempo_total = j.duracion_dia + j.duracion_noche + j.duracion_amanecer
	if j != null:
		hud.tiempo = j.tiempo_restante


func conectar_ira():
	if generador_incidentes != null:
		return
	generador_incidentes = get_parent().get_node_or_null("GeneradorIncidentes")
	if generador_incidentes != null:
		generador_incidentes.ira_cambio.connect(_al_cambiar_ira)


func _al_cambiar_ira(valor):
	if hud != null:
		hud.poner_ira(valor)
	# Juego.ira es la que leen otros sistemas (ambiente de noche, etc.): la mantenemos igual
	var j = _juego()
	if j != null:
		j.ira = float(valor)


func revisar_administrativos():
	var j = _juego()
	if j != null and j.administrativos < MINIMO_SALVADOS:
		perder("Se perdieron demasiados administrativos")


func revisar_jugadores():
	var jugadores = get_tree().get_nodes_in_group("jugador")
	if jugadores.size() < 2:
		return
	for j in jugadores:
		if not j.desmayado:
			return
	perder("Los dos policías se desmayaron")


func _juego():
	return get_tree().get_first_node_in_group("juego")


func _tiempo_usado() -> float:
	var j = _juego()
	return j.transcurrido if j != null else 0.0


func terminar(nuevo, texto):
	if estado != Estado.JUGANDO:
		return
	estado = nuevo
	motivo_fin = texto
	print("fin: ", Estado.keys()[estado], " cuadro ",
		Engine.get_physics_frames(), " (", texto, ")")
	get_tree().paused = true
	var usado = _tiempo_usado()
	if estado == Estado.GANO and (mejor == 0.0 or usado < mejor):
		mejor = usado
	_sonido_fin()
	_mostrar_pantalla(usado)


func _sonido_fin():
	var hud_actual = get_tree().get_first_node_in_group("hud")
	if hud_actual != null and hud_actual.has_method("detener_tiempo"):
		hud_actual.detener_tiempo()
	var audio = get_parent().get_node_or_null("AudioPartida")
	if audio == null or audio.get("p_inicio") == null:
		return
	audio.process_mode = Node.PROCESS_MODE_ALWAYS
	if estado == Estado.GANO:
		audio.victoria()
	else:
		audio.derrota()


func _mostrar_pantalla(usado):
	var j = _juego()
	var pantalla = PANTALLA_FIN.instantiate()
	pantalla.configurar({
		"gano": estado == Estado.GANO,
		"motivo": motivo_fin,
		"salvados": j.administrativos if j != null else -1,
		"total_administrativos": TOTAL_ADMINISTRATIVOS,
		"tiempo_usado": usado,
		"mejor_tiempo": mejor,
		"resueltos": generador_incidentes.resueltos if generador_incidentes != null else 0,
		"escalados": generador_incidentes.escalados if generador_incidentes != null else 0,
		"intentos": intentos,
	})
	pantalla.reintentar.connect(reiniciar)
	pantalla.ir_al_menu.connect(volver_al_menu)
	get_parent().add_child(pantalla)


func reiniciar():
	intentos += 1
	get_tree().paused = false
	get_tree().reload_current_scene()


func volver_al_menu():
	get_tree().paused = false
	get_tree().change_scene_to_file(ESCENA_MENU)
