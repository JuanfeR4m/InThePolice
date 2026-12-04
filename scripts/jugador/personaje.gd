extends CharacterBody3D

enum Estado { QUIETO, CAMINAR, CORRER, RESOLVIENDO, ARRASTRANDO }
const RAPIDEZ = [0.0, 4.0, 7.0, 0.5, 2.5]
const RAPIDEZ_ARRASTRE_VERDE := 3.0
const RADIO_AYUDA := 2.0
const COLOR_GRIS := Color(0.5, 0.5, 0.5, 0.85)
const COLOR_BRILLO := Color(1.0, 0.85, 0.3, 0.3)

@export var camara: Camera3D
@export var speed_caminar: float = 4.0
@export var speed_correr: float = 7.0
@export var tiempo_arranque: float = 0.25
@export var sufijo: String = ""
@export var color_uniforme: Color = Color(1, 1, 1)
@onready var anim = $Modelo/AnimationPlayer

var multiplicador: float = 1.0
var empuje = Vector3.ZERO
var accion = ""
var avance = Vector3.ZERO
var estado = Estado.QUIETO
var ruido = 0.0
var aturdido = 0.0
var agarrando = false
var desmayado = false
var animacion_desmayo = false
var animacion_aturdido = false
var material_gris := StandardMaterial3D.new()
var material_brillo := StandardMaterial3D.new()
var gris_activo := false
var brillo_activo := false


func _ready():
	material_gris.albedo_color = COLOR_GRIS
	material_gris.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_brillo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_brillo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material_brillo.albedo_color = COLOR_BRILLO
	if name == "Personaje2":
		sufijo = "2"
	if sufijo == "2":
		# nivel_1 instancia personaje.tscn como "Personaje2": viene en el grupo jugador1
		remove_from_group("jugador1")
		add_to_group("jugador2")
		_poner_tecla("Interactuar", "interactuar2")
		_poner_tecla("Fuerza", "fuerza2")
		_poner_tecla("Apuntar", "disparar2")
	if camara == null:
		camara = get_viewport().get_camera_3d()
	if color_uniforme != Color(0.153, 1.0, 0.0, 1.0):
		aplicar_color(color_uniforme)
	# Barra de vida visible sobre el policía (se crea por código)
	var barra = BarraVidaJugador.new()
	barra.name = "BarraVida"
	add_child(barra)
	var flecha = FlechaEntrega.new()
	flecha.name = "FlechaEntrega"
	flecha.jugador2 = sufijo == "2"
	add_child(flecha)


func _accion(base: String) -> String:
	if sufijo == "2":
		return base + "2"
	if base == "correr":
		return base
	return base + "1"


func _poner_tecla(nodo: String, nombre_accion: String):
	var n = get_node_or_null(nodo)
	if n != null:
		n.tecla = nombre_accion


func aplicar_color(color: Color):
	for malla in find_children("*", "MeshInstance3D", true, false):
		for i in malla.get_surface_override_material_count():
			var mat = malla.get_active_material(i)
			if mat is StandardMaterial3D:
				var nuevo = mat.duplicate()
				nuevo.albedo_color = color
				malla.set_surface_override_material(i, nuevo)


func _physics_process(delta):
	# El brillo palpita mientras el empujón está listo
	if brillo_activo:
		material_brillo.albedo_color.a = 0.25 + 0.2 * sin(Time.get_ticks_msec() / 1000.0 * 8.0)

	velocity += get_gravity() * delta

	var input_dir = Input.get_vector(_accion("move_left"), _accion("move_right"),
		_accion("move_up"), _accion("move_down"))
	var entrada = Vector3(input_dir.x, 0.0, input_dir.y)
	var giro_cam = camara.global_rotation.y
	var direction = entrada.rotated(Vector3.UP, giro_cam).normalized()

	var corre = Input.is_action_pressed(_accion("correr"))
	var speed = speed_correr if corre else speed_caminar
	var objetivo = direction * speed * multiplicador
	var paso = speed / tiempo_arranque * delta

	# Empujón de un atacante: no controla el movimiento mientras está aturdido
	if aturdido > 0.0 or desmayado:
		aturdido = maxf(aturdido - delta, 0.0)
		objetivo = Vector3.ZERO
		direction = Vector3.ZERO
	empuje = empuje.move_toward(Vector3.ZERO, 25.0 * delta)

	avance = avance.move_toward(objetivo, paso)

	velocity.x = avance.x + empuje.x
	velocity.z = avance.z + empuje.z

	if direction.length() > 0:
		basis = Basis.looking_at(direction)

	move_and_slide()
	# Las puertas de la cerca están abiertas para los ciudadanos, pero el policía nunca sale de la feria
	if LimitesFeria.encerrar(self):
		# Se frenó contra la cerca: que no siga acumulando velocidad hacia afuera
		if velocity.x == 0.0:
			avance.x = 0.0
			empuje.x = 0.0
		if velocity.z == 0.0:
			avance.z = 0.0
			empuje.z = 0.0
	var antes = estado
	estado = elegir_estado()
	if estado == Estado.RESOLVIENDO or estado == Estado.ARRASTRANDO:
		multiplicador = _rapidez_maxima() / speed
	else:
		multiplicador = 1.0
	if estado != antes:
		print(name, " estado ", Estado.keys()[estado], " · rapidez máxima ", RAPIDEZ[estado], " m/s")
	animar()


func _rapidez_maxima() -> float:
	if estado == Estado.ARRASTRANDO:
		var inter = get_node_or_null("Interactuar")
		if inter != null and is_instance_valid(inter.agarrado) and inter.agarrado.es_administrativo:
			return RAPIDEZ_ARRASTRE_VERDE
	return RAPIDEZ[estado]


## Un atacante empuja al policía (lo llama ciudadano.gd)
func empujar(direccion: Vector3, fuerza: float = 8.0, tiempo: float = 0.5):
	empuje = direccion.normalized() * fuerza
	aturdido = tiempo


## Gris (desmayado) y brillo (empujón listo) comparten el mismo overlay:
## se coordinan aquí para no pisarse. El gris tiene prioridad.
func poner_gris(activo: bool):
	gris_activo = activo
	_actualizar_overlay()


func poner_brillo(activo: bool):
	if activo == brillo_activo:
		return
	brillo_activo = activo
	_actualizar_overlay()


func _actualizar_overlay():
	var capa = null
	if gris_activo:
		capa = material_gris
	elif brillo_activo:
		capa = material_brillo
	for malla in find_children("*", "MeshInstance3D", true, false):
		malla.material_overlay = capa


func elegir_estado():
	if agarrando:
		return Estado.ARRASTRANDO
	if Input.is_action_pressed(_accion("interactuar")):
		return Estado.RESOLVIENDO
	var rapidez = Vector2(velocity.x, velocity.z).length()
	if rapidez < 0.1:
		return Estado.QUIETO
	if rapidez > speed_caminar + 0.1:
		return Estado.CORRER
	return Estado.CAMINAR


func animar():
	if desmayado:
		if not animacion_desmayo:
			animacion_desmayo = true
			anim.play("die", 0.15)
		return
	animacion_desmayo = false
	# Empujado (por un ciudadano o por el compañero): cae mientras dura el aturdimiento
	if aturdido > 0.0 and anim.has_animation("fall"):
		if not animacion_aturdido:
			animacion_aturdido = true
			anim.play("fall", 0.1)
		return
	animacion_aturdido = false
	if accion != "":
		anim.play(accion)
		return
	match estado:
		Estado.QUIETO:
			anim.play("idle")
		Estado.CAMINAR:
			anim.play("walk")
		Estado.RESOLVIENDO:
			anim.play("idle")
		Estado.CORRER:
			anim.play("sprint")
		Estado.ARRASTRANDO:
			anim.play("holding-both")
