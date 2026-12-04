class_name CiudadanoConflictivo
extends Ciudadano

@export var rango_ataque := 1.5
@export var cooldown_ataque := 2.0
@export_group("Huida tras empujón")
@export var distancia_huida := 14.0

var _proximo_ataque := 0.0


func _comportamiento_idle() -> void:
	_pasear()   # antes se quedaba quieto para siempre

func _reaccionar_al_jugador() -> void:
	estado = Estado.ATACANDO
	var dist := _distancia_plana(jugador.global_position)
	if dist > rango_ataque:
		mover_hacia(jugador.global_position, velocidad_correr)
	else:
		mirar(jugador.global_position)
		if _ahora() >= _proximo_ataque:
			_proximo_ataque = _ahora() + cooldown_ataque
			_atacar()

## Misma firma que la base. Si el empujón fue efectivo, en vez de atacar se aleja corriendo.
func recibir_empujon(desde: Vector3, tiempo: float = TIEMPO_CAIDO, fuerza: float = FUERZA_VUELO,
		conservar_rol: bool = false) -> bool:
	var fue_empujado := super(desde, tiempo, fuerza, conservar_rol)
	if fue_empujado and not es_administrativo and not es_ladron:
		_salir_de_incidente()
		alejarse_de(desde, distancia_huida)
	return fue_empujado

## Golpea al policía más cercano (jugador 1 o 2): lo empuja y le quita vida
func _atacar() -> void:
	if not is_instance_valid(jugador) or jugador.desmayado:
		return
	_golpear_policia(jugador)

func reaccionar_a_evento(evento: EventoTipo, punto_evento: Vector3) -> void:
	if empujado or _rol == Rol.ALEJANDOSE:
		return
	if evento == EventoTipo.PELEA and _evento_cerca(punto_evento):
		mover_hacia(punto_evento, velocidad_correr)

func _animacion_por_estado() -> String:
	if estado == Estado.ATACANDO and _velocidad_horizontal() < 0.1:
		return "attack-melee-right"
	return ""
