class_name ReglasEnemigoDia
extends Node
## Hace que el Guardia y el Manifestante sigan las MISMAS reglas que los ciudadanos:
##  - Ira: se ponen rojos y se mueven más rápido cuando sube la Ira (Juego.ira).
##  - Empujón: la patada del policía los echa para atrás un momento (de día).
##  - Noche: no desaparecen de golpe; se van corriendo, como los ciudadanos.
## Se agrega solo como hijo desde guardia.gd y manifestante.gd (no hay que ponerlo en la escena).

# Mismos valores que ciudadano.gd (tinte rojo según la Ira)
const IRA_TINTE_MIN := 20.0
const TINTE_MAX := 0.45
## Con la Ira al máximo se mueven así de rápido más (0.35 = 35 %)
const BONO_VELOCIDAD_IRA := 0.35
const FUERZA_EMPUJON := 9.0
const FRENADO_EMPUJON := 14.0
const RAPIDEZ_HUIDA := 5.5
const TIEMPO_HUIDA := 3.0

var cuerpo: CharacterBody3D
var _material: StandardMaterial3D
var _prox_tinte := 0.0
var _empuje := Vector3.ZERO
var _huyendo := false
var _tiempo_huida := 0.0
var _anim: AnimationPlayer


func _ready() -> void:
	cuerpo = get_parent() as CharacterBody3D
	_anim = cuerpo.get_node_or_null("Modelo/AnimationPlayer") as AnimationPlayer


## true mientras el empujón lo tiene volando: el dueño no debe moverse ni atacar
var volando: bool:
	get:
		return _empuje.length() > 1.0

## true cuando ya cayó la noche y se está yendo
var se_va: bool:
	get:
		return _huyendo


## Multiplicador de velocidad según la Ira (1.0 sin Ira)
func factor_velocidad() -> float:
	return 1.0 + BONO_VELOCIDAD_IRA * _rabia()


func empujar(desde: Vector3) -> void:
	if _huyendo:
		return
	var dir := cuerpo.global_position - desde
	dir.y = 0.0
	if dir.length() < 0.1:
		dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	_empuje = dir.normalized() * FUERZA_EMPUJON


## Cae la noche: deja de hacer lo suyo y sale corriendo (luego desaparece)
func despedirse() -> void:
	if _huyendo:
		return
	_huyendo = true
	_tiempo_huida = TIEMPO_HUIDA
	cuerpo.set_physics_process(false)   # ya no persigue ni ataca
	cuerpo.velocity = Vector3.ZERO
	if _anim != null:
		if _anim.has_animation("sprint"):
			_anim.play("sprint")
		elif _anim.has_animation("walk"):
			_anim.play("walk")


func _physics_process(delta: float) -> void:
	if cuerpo == null:
		return
	_actualizar_tinte()
	if _huyendo:
		_correr(delta)
		return
	if _empuje.length() > 0.05:
		cuerpo.move_and_collide(Vector3(_empuje.x, 0.0, _empuje.z) * delta)
		LimitesFeria.encerrar(cuerpo)
		_empuje = _empuje.move_toward(Vector3.ZERO, FRENADO_EMPUJON * delta)
	else:
		_empuje = Vector3.ZERO


func _correr(delta: float) -> void:
	_tiempo_huida -= delta
	if _tiempo_huida <= 0.0:
		cuerpo.queue_free()
		return
	# Se aleja del policía más cercano, sin salirse de la feria
	var lejos := Vector3.ZERO
	var menor := INF
	for p in get_tree().get_nodes_in_group("jugador"):
		var d: float = p.global_position.distance_to(cuerpo.global_position)
		if d < menor:
			menor = d
			lejos = cuerpo.global_position - p.global_position
	lejos.y = 0.0
	if lejos.length() < 0.1:
		lejos = Vector3.RIGHT
	var dir := lejos.normalized()
	cuerpo.look_at(cuerpo.global_position + dir, Vector3.UP)
	cuerpo.move_and_collide(dir * RAPIDEZ_HUIDA * delta)
	LimitesFeria.encerrar(cuerpo)


func _rabia() -> float:
	var juego := get_tree().get_first_node_in_group("juego")
	if juego == null or not ("ira" in juego):
		return 0.0
	return clampf((float(juego.ira) - IRA_TINTE_MIN) / (100.0 - IRA_TINTE_MIN), 0.0, 1.0)


func _actualizar_tinte() -> void:
	var ahora := Time.get_ticks_msec() / 1000.0
	if ahora < _prox_tinte:
		return
	_prox_tinte = ahora + 0.5
	var rabia := _rabia()
	if _material == null:
		if rabia <= 0.0:
			return
		var modelo := cuerpo.get_node_or_null("Modelo")
		if modelo == null:
			return
		_material = StandardMaterial3D.new()
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for malla in modelo.find_children("*", "MeshInstance3D", true, false):
			(malla as MeshInstance3D).material_overlay = _material
	_material.albedo_color = Color(1.0, 0.1, 0.1, rabia * TINTE_MAX)
