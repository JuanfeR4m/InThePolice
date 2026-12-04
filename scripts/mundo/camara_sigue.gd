extends Camera3D
## Cámara que sigue a los dos policías y se aleja/acerca para que quepan ambos.
## Muestra la feria + un margen de calle (ver LimitesFeria), ahora con una vista más amplia.

@export var objetivos: Array[Node3D] = []
@export var direccion = Vector3(0, 9, 4)
@export var suavizado = 5.0

## Cuánto se deja ver más allá de la cerca (calle y casas de alrededor)
@export var margen_vista := LimitesFeria.MARGEN_CAMARA
## Extra a los lados y arriba
@export var margen_extra_bordes := 5.0
## Extra solo en la parte inferior de la pantalla
@export var margen_extra_inferior := 8.0

## Zoom mínimo: más alto = la cámara siempre está más lejos y se ve más escenario
@export var zoom_min = 1.6
@export var zoom_max = 7.0

@export_range(0.0, 0.5) var margen_pantalla = 0.22

@export var velocidad_alejar = 5.0
@export var velocidad_acercar = 1.5

var zoom_actual = 1.0
var foco_actual = Vector3.ZERO
var zoom_tope = 5.0
# Zona del suelo que la cámara puede mostrar (x, z)
var _zona := Rect2()


func _ready():
	top_level = true
	var mitad := LimitesFeria.MITAD_LADO + margen_vista + margen_extra_bordes
	_zona = Rect2(
		Vector2(LimitesFeria.CENTRO.x - mitad, LimitesFeria.CENTRO.z - mitad),
		Vector2(mitad * 2.0, mitad * 2.0 + margen_extra_inferior))
	if objetivos.is_empty():
		for nombre in ["Personaje", "Personaje2"]:
			var p = get_parent().get_node_or_null(nombre)
			if p is Node3D:
				objetivos.append(p)
	if objetivos.is_empty():
		push_warning("Camara: no se encontraron los jugadores")
		set_physics_process(false)
		return
	_recalcular_tope()
	# Si cambia el tamaño de la ventana, cambia cuánto suelo se ve: se recalcula el tope
	get_viewport().size_changed.connect(_recalcular_tope)
	foco_actual = _limitar_foco(_calcular_foco())
	zoom_actual = minf(_zoom_necesario(foco_actual), zoom_tope)
	var foco = _foco_visible(foco_actual, zoom_actual)
	look_at_from_position(foco + direccion * zoom_actual, foco)


func _calcular_foco() -> Vector3:
	var suma = Vector3.ZERO
	var n = 0
	for o in objetivos:
		if o != null:
			suma += o.global_position
			n += 1
	return suma / n if n > 0 else Vector3.ZERO


# El foco (punto al que mira la cámara) nunca sale de la cerca
func _limitar_foco(foco: Vector3) -> Vector3:
	return LimitesFeria.limitar(foco)


func _vista(foco: Vector3, zoom: float) -> Transform3D:
	var vista = Transform3D.IDENTITY.looking_at(-direccion, Vector3.UP)
	vista.origin = foco + direccion * zoom
	return vista


# tan(medio fov) horizontal y vertical, según cómo esté configurado el fov de la cámara
func _tangentes() -> Vector2:
	var vp = get_viewport().get_visible_rect().size
	var aspecto = vp.x / vp.y
	var t = tan(deg_to_rad(fov) * 0.5)
	if keep_aspect == Camera3D.KEEP_WIDTH:
		return Vector2(t, t / aspecto)
	return Vector2(t * aspecto, t)


func _en_pantalla(punto: Vector3, foco: Vector3, zoom: float) -> Vector2:
	var local = _vista(foco, zoom).affine_inverse() * punto
	if local.z >= -0.01:
		return Vector2(INF, INF)
	var tg = _tangentes()
	var prof = -local.z
	return Vector2(local.x / prof / tg.x, local.y / prof / tg.y)


# Rectángulo del suelo (x, z) que abarca la vista con ese foco y ese zoom
func _rect_suelo(foco: Vector3, zoom: float) -> Rect2:
	var vista = _vista(foco, zoom)
	var tg = _tangentes()
	var minimo = Vector2(INF, INF)
	var maximo = Vector2(-INF, -INF)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var dir = (vista.basis * Vector3(sx * tg.x, sy * tg.y, -1.0)).normalized()
			var largo = 400.0
			if dir.y < -0.05:
				largo = minf(-vista.origin.y / dir.y, 400.0)
			var p = vista.origin + dir * largo
			minimo = Vector2(minf(minimo.x, p.x), minf(minimo.y, p.z))
			maximo = Vector2(maxf(maximo.x, p.x), maxf(maximo.y, p.z))
	return Rect2(minimo, maximo - minimo)


# Zoom más grande con el que la vista todavía cabe dentro de la zona permitida
func _recalcular_tope() -> void:
	var foco = Vector3(LimitesFeria.CENTRO.x, 0.0, LimitesFeria.CENTRO.z)
	# Nunca menos de lo necesario para ver a los dos policías en esquinas opuestas de la feria
	var minimo_jugadores = _zoom_esquinas(foco)
	var tope = zoom_max
	if not _cabe_en_zona(foco, zoom_max):
		if not _cabe_en_zona(foco, zoom_min):
			tope = zoom_min
		else:
			var bajo = zoom_min
			var alto = zoom_max
			for i in 14:
				var medio = (bajo + alto) * 0.5
				if _cabe_en_zona(foco, medio):
					bajo = medio
				else:
					alto = medio
			tope = bajo
	zoom_tope = clampf(maxf(tope, minimo_jugadores), zoom_min, zoom_max)


# Zoom con el que caben dos policías parados en esquinas opuestas de la feria (con el margen de pantalla)
func _zoom_esquinas(foco: Vector3) -> float:
	var l = LimitesFeria.MITAD_LADO - LimitesFeria.MARGEN_JUGADOR
	var puntos = [Vector3(-l, 1.0, -l), Vector3(l, 1.0, l), Vector3(-l, 1.0, l), Vector3(l, 1.0, -l)]
	var limite = 1.0 - margen_pantalla
	var bajo = zoom_min
	var alto = zoom_max
	for i in 14:
		var medio = (bajo + alto) * 0.5
		var caben = true
		for p in puntos:
			var q = _en_pantalla(p, foco, medio)
			if absf(q.x) > limite or absf(q.y) > limite:
				caben = false
				break
		if caben:
			alto = medio
		else:
			bajo = medio
	return alto


func _cabe_en_zona(foco: Vector3, zoom: float) -> bool:
	var r = _rect_suelo(foco, zoom)
	return r.size.x <= _zona.size.x and r.size.y <= _zona.size.y


# Cuánto hay que mover [a_min, a_max] para que quede dentro de [z_min, z_max]
# (si no cabe, lo centra)
static func _desplazar(a_min: float, a_max: float, z_min: float, z_max: float) -> float:
	if a_max - a_min >= z_max - z_min:
		return (z_min + z_max) * 0.5 - (a_min + a_max) * 0.5
	return clampf(0.0, z_min - a_min, z_max - a_max)


# Mueve el foco lo justo para que la vista no se salga de la zona permitida
func _corregir_foco(foco: Vector3, zoom: float) -> Vector3:
	var r = _rect_suelo(foco, zoom)
	var dx = _desplazar(r.position.x, r.end.x, _zona.position.x, _zona.end.x)
	var dz = _desplazar(r.position.y, r.end.y, _zona.position.y, _zona.end.y)
	return foco + Vector3(dx, 0.0, dz)


# Foco final: respeta la zona permitida, pero NUNCA a costa de perder de vista a un policía
func _foco_visible(foco: Vector3, zoom: float) -> Vector3:
	var corregido = _corregir_foco(foco, zoom)
	if _caben_todos(corregido, zoom):
		return corregido
	if not _caben_todos(foco, zoom):
		return foco
	var bajo = 0.0
	var alto = 1.0
	for i in 8:
		var medio = (bajo + alto) * 0.5
		if _caben_todos(foco.lerp(corregido, medio), zoom):
			bajo = medio
		else:
			alto = medio
	return foco.lerp(corregido, bajo)


func _caben_todos(foco: Vector3, zoom: float) -> bool:
	var limite = 1.0 - margen_pantalla
	for o in objetivos:
		if o == null:
			continue
		var p = _en_pantalla(o.global_position + Vector3(0, 1.0, 0), foco, zoom)
		if abs(p.x) > limite or abs(p.y) > limite:
			return false
	return true


func _zoom_necesario(foco: Vector3) -> float:
	if _caben_todos(foco, zoom_min):
		return zoom_min
	if not _caben_todos(foco, zoom_tope):
		return zoom_tope
	var bajo = zoom_min
	var alto = zoom_tope
	for i in 14:
		var medio = (bajo + alto) * 0.5
		if _caben_todos(foco, medio):
			alto = medio
		else:
			bajo = medio
	return alto


func _physics_process(delta):
	var foco_objetivo = _limitar_foco(_calcular_foco())
	foco_actual = foco_actual.lerp(foco_objetivo, clamp(suavizado * delta, 0.0, 1.0))

	var zoom_objetivo = _zoom_necesario(foco_actual)
	var velocidad = velocidad_alejar if zoom_objetivo > zoom_actual else velocidad_acercar
	zoom_actual = lerp(zoom_actual, zoom_objetivo, clamp(velocidad * delta, 0.0, 1.0))
	zoom_actual = minf(zoom_actual, zoom_tope)

	if not _caben_todos(foco_actual, zoom_actual):
		zoom_actual = minf(max(zoom_actual, zoom_objetivo), zoom_tope)

	global_position = _foco_visible(foco_actual, zoom_actual) + direccion * zoom_actual
