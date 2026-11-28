extends CharacterBody3D

enum Estado { PATRULLAR, ESPERAR, PERSEGUIR, ATACAR, BUSCAR }

@export var rapidez = 2.0
@export var espera = 0.5
@export var rango_vision = 6.0
@export var rango_ataque = 1.5
@export var rango_perder = 9.0
@export var tiempo_busqueda = 2.0
@export var ruta: Array[Vector3] = [Vector3.ZERO, Vector3(6, 0, 0), Vector3(6, 0, -5)]

var estado = Estado.PATRULLAR
var puntos: Array[Vector3] = []
var indice = 0
var reloj = 0.0
var jugador = null
var ultimo_visto = Vector3.ZERO
var busca = 0.0
var reglas: ReglasEnemigoDia

@onready var anim = $Modelo/AnimationPlayer
@onready var vision = $Vision


func _ready():
	add_to_group("enemigos_de_dia")   # se van al caer la noche (AmbienteNoche)
	# Sigue las mismas reglas que los ciudadanos: Ira, empujón y noche
	reglas = ReglasEnemigoDia.new()
	add_child(reglas)
	jugador = get_tree().get_first_node_in_group("jugador")
	for d in ruta:
		puntos.append(global_position + d)


func _physics_process(delta):
	velocity += get_gravity() * delta
	if reglas.volando:
		# El empujón de un policía lo tiene volando: ni persigue ni ataca
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return
	reloj = maxf(reloj - delta, 0.0)
	busca = maxf(busca - delta, 0.0)

	actualizar_jugador()
	var d = distancia_a(jugador.global_position)
	var ve = lo_ve()
	if ve:
		ultimo_visto = jugador.global_position

	var nuevo = decidir(d, ve)
	if nuevo != estado:
		estado = nuevo
		print(name, " -> ", Estado.keys()[estado], " cuadro ",
			Engine.get_physics_frames(), " a ", snappedf(d, 0.01), " m")

	match estado:
		Estado.PATRULLAR:
			patrullar()
		Estado.ESPERAR:
			frenar()
		Estado.PERSEGUIR:
			ir_a(jugador.global_position)
		Estado.ATACAR:
			frenar()
			anim.play("attack-melee-right")
		Estado.BUSCAR:
			if distancia_a(ultimo_visto) > 0.1:
				ir_a(ultimo_visto)
			else:
				frenar()

	move_and_slide()
	LimitesFeria.encerrar(self)


## Persigue al policía de pie más cercano (antes era siempre el jugador 1)
func actualizar_jugador():
	var mejor = null
	var menor = INF
	for p in get_tree().get_nodes_in_group("jugador"):
		if p.desmayado:
			continue
		var dist = distancia_a(p.global_position)
		if dist < menor:
			menor = dist
			mejor = p
	if mejor != null:
		jugador = mejor


func decidir(d, ve):
	var alerta = estado == Estado.PERSEGUIR or estado == Estado.ATACAR
	var limite = rango_perder if alerta else rango_vision

	if ve and d <= rango_ataque:
		return Estado.ATACAR
	if ve and d <= limite:
		return Estado.PERSEGUIR
	if alerta:
		busca = tiempo_busqueda
		return Estado.BUSCAR
	if busca > 0.001:
		return Estado.BUSCAR
	if reloj > 0.001:
		return Estado.ESPERAR
	return Estado.PATRULLAR


func lo_ve():
	var pecho = jugador.global_position + Vector3(0, 0.9, 0)
	vision.target_position = vision.to_local(pecho)
	vision.force_raycast_update()
	if vision.is_colliding():
		return vision.get_collider() == jugador
	return true


func patrullar():
	var destino = puntos[indice]
	if distancia_a(destino) < 0.1:
		indice = (indice + 1) % puntos.size()
		reloj = espera
		frenar()
		return
	ir_a(destino)


func ir_a(destino):
	var hacia = destino - global_position
	hacia.y = 0.0
	var dir = hacia.normalized()
	var rapido = rapidez * reglas.factor_velocidad()   # más Ira, más rápido
	velocity.x = dir.x * rapido
	velocity.z = dir.z * rapido
	basis = Basis.looking_at(dir)
	anim.play("walk")


func frenar():
	velocity.x = 0.0
	velocity.z = 0.0
	anim.play("idle")


func distancia_a(p):
	var o = global_position
	return Vector2(p.x - o.x, p.z - o.z).length()
