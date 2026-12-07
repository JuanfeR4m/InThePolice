class_name SistemaSol
extends Node

signal cambio_noche(es_noche: bool)

@export var sol: DirectionalLight3D
@export var entorno: WorldEnvironment
@export var energia_sol := 1.0
@export var azimut := -30.0
@export var ambiente_dia := 1.0
@export var ambiente_noche := 0.2
# false: la hora la manda la Partida. true: el sol avanza solo.
@export var automatico := false

@export_group("Iluminación de día")
@export var mejorar_dia := true
@export var distancia_sombras := 50.0
@export var suavidad_sombras := 1.5
@export var apagar_lamparas_de_dia := true

@onready var ciclo: CicloDia = $CicloDia

var era_noche := false

static var _colores_cielo: Array[Color] = []

var _lamparas: Array[Light3D] = []
var _lamparas_buscadas := false
var _lamparas_encendidas := -1


func _ready() -> void:
	add_to_group("sistema_sol")
	if mejorar_dia:
		_estilo_dia()
	aplicar_hora()
	era_noche = CicloDia.factor_sol(ciclo.hora) <= 0.0


func _process(delta: float) -> void:
	if automatico:
		ciclo.avanzar(delta)
	aplicar_hora()
	_actualizar_lamparas()
	var es_noche := CicloDia.factor_sol(ciclo.hora) <= 0.0
	if es_noche != era_noche:
		era_noche = es_noche
		cambio_noche.emit(es_noche)


## 0 de día, 1 de noche; el atardecer lo sube poco a poco. Sin SistemaSol (o con la noche activa) devuelve 1
static func luz_de_noche(arbol: SceneTree) -> float:
	var ambiente := arbol.get_first_node_in_group("ambiente_noche")
	if ambiente != null and ambiente.get("activa") == true:
		return 1.0
	var sistema := arbol.get_first_node_in_group("sistema_sol") as SistemaSol
	if sistema == null:
		return 1.0
	return 1.0 - smoothstep(0.0, 0.35, CicloDia.factor_sol(sistema.ciclo.hora))


func _estilo_dia() -> void:
	var env := entorno.environment
	env.fog_enabled = false
	env.fog_density = 0.0
	if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
		var cielo := env.sky.sky_material as ProceduralSkyMaterial
		if _colores_cielo.is_empty():
			_colores_cielo = [cielo.sky_top_color, cielo.sky_horizon_color, cielo.ground_horizon_color, cielo.ground_bottom_color]
		else:
			cielo.sky_top_color = _colores_cielo[0]
			cielo.sky_horizon_color = _colores_cielo[1]
			cielo.ground_horizon_color = _colores_cielo[2]
			cielo.ground_bottom_color = _colores_cielo[3]
	sol.directional_shadow_max_distance = distancia_sombras
	sol.shadow_blur = suavidad_sombras


func _actualizar_lamparas() -> void:
	if not apagar_lamparas_de_dia:
		return
	if not _lamparas_buscadas:
		_lamparas_buscadas = true
		var escena := get_tree().current_scene
		var parque := escena.find_child("Parque", true, false) if escena != null else null
		if parque != null:
			for luz in parque.find_children("*", "OmniLight3D", true, false):
				_lamparas.append(luz)
		for foco in get_tree().get_nodes_in_group("focos"):
			for luz in foco.find_children("*", "OmniLight3D", true, false):
				_lamparas.append(luz)
	var encendidas := 1 if luz_de_noche(get_tree()) > 0.5 else 0
	if encendidas == _lamparas_encendidas:
		return
	_lamparas_encendidas = encendidas
	for luz in _lamparas:
		if is_instance_valid(luz):
			luz.visible = encendidas == 1


func aplicar_hora() -> void:
	var h := ciclo.hora
	var f := CicloDia.factor_sol(h)
	sol.rotation_degrees = Vector3(-CicloDia.elevacion(h), azimut, 0.0)
	sol.light_energy = energia_sol * f
	sol.light_color = CicloDia.color_sol(h)
	entorno.environment.ambient_light_energy = lerpf(ambiente_noche, ambiente_dia, f)


static func lambert(normal: Vector3, hacia_luz: Vector3) -> float:
	var n := normal.normalized()
	var l := hacia_luz.normalized()
	return maxf(0.0, n.dot(l))


func prediccion_piso() -> float:
	var hacia_luz := sol.global_transform.basis.z
	var lmb := lambert(Vector3(0, 1, 0), hacia_luz)
	return sol.light_energy * sol.light_color.r * lmb
