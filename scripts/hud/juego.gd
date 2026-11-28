class_name Juego
extends Node

signal tiempo_agotado
signal ira_llena

enum Fase { DIA, NOCHE, AMANECER }

@export var duracion_dia := 100.0
@export var duracion_noche := 80.0
@export var duracion_amanecer := 15.0
## Solo para probar: con esto activo, I sube la Ira y U la baja. Apagado en el juego normal
## (antes la K bajaba la Ira, y K es también el disparo del jugador 2).
@export var teclas_de_prueba := false

var fase: Fase = Fase.DIA
var tiempo_restante := 195.0
var ira := 0.0
var administrativos := 10
var mensaje := ""

## Segundos que lleva la partida (único reloj del juego)
var transcurrido := 0.0
var _terminada := false


func _ready() -> void:
	add_to_group("juego")
	tiempo_restante = _duracion_total()


## ¿Ya cayó la noche? (la noche dura hasta que termina la partida, el amanecer incluido).
## Es la ÚNICA regla de noche: generadores, ambiente y Partida le preguntan a Juego.
func es_noche() -> bool:
	return fase != Fase.DIA and not _terminada


func _duracion_total() -> float:
	return maxf(duracion_dia + duracion_noche + duracion_amanecer, 0.0)


func _physics_process(delta: float) -> void:
	if _terminada:
		return

	transcurrido += delta
	tiempo_restante = maxf(_duracion_total() - transcurrido, 0.0)

	var antes := fase
	if transcurrido < duracion_dia:
		fase = Fase.DIA
	elif transcurrido < duracion_dia + duracion_noche:
		fase = Fase.NOCHE
	else:
		fase = Fase.AMANECER

	if fase != antes:
		mensaje = "Cae la noche" if fase == Fase.NOCHE else "Amanece"

	_procesar_teclas_prueba(delta)
	_evaluar_condiciones_fin()


func _procesar_teclas_prueba(delta: float) -> void:
	if not teclas_de_prueba:
		return
	if Input.is_key_pressed(KEY_I):
		ira = minf(ira + 30.0 * delta, 100.0)
	if Input.is_key_pressed(KEY_U):
		ira = maxf(ira - 30.0 * delta, 0.0)


func _evaluar_condiciones_fin() -> void:
	if tiempo_restante <= 0.0:
		_terminada = true
		tiempo_agotado.emit()
