class_name PuntosMask
extends RefCounted
## Puntos de rescate nocturnos: los Marker3D de generación (PuntosIncidentes) o, si existe, el grupo "mask".

const RADIO_LLEGADA := 3.0
const RADIO_PASEO := 3.5
const GRUPO := "mask"

static var _cache: Array[Node3D] = []
static var _avisado := false


static func todos(arbol: SceneTree) -> Array[Node3D]:
	_cache = _cache.filter(func(n): return is_instance_valid(n) and n.is_inside_tree())
	if not _cache.is_empty():
		return _cache
	var lista: Array[Node3D] = []
	for n in arbol.get_nodes_in_group(GRUPO):
		if n is Node3D:
			lista.append(n)
	if lista.is_empty():
		_agregar_puntos_de_generacion(arbol, lista)
	_cache = lista
	return _cache


static func _agregar_puntos_de_generacion(arbol: SceneTree, lista: Array[Node3D]) -> void:
	var escena := arbol.current_scene
	if escena == null:
		return
	var padre: Node = null
	var generador := escena.find_child("GeneradorIncidentes", true, false)
	if generador != null and generador.get("puntos") is Node:
		padre = generador.get("puntos")
	if padre == null:
		padre = escena.find_child("PuntosIncidentes", true, false)
	if padre == null:
		return
	for hijo in padre.get_children():
		if hijo is Marker3D:
			lista.append(hijo)


static func mas_lejano(arbol: SceneTree, desde: Vector3) -> Node3D:
	var mejor: Node3D = null
	var mayor := -1.0
	for punto in todos(arbol):
		var d := Vector2(punto.global_position.x - desde.x, punto.global_position.z - desde.z).length()
		if d > mayor:
			mayor = d
			mejor = punto
	if mejor == null and not _avisado:
		_avisado = true
		push_warning("PuntosMask: no se encontraron puntos de generación (PuntosIncidentes) ni nodos del grupo \"mask\".")
	return mejor


static func prender_mas_lejano(arbol: SceneTree, desde: Vector3) -> Node3D:
	var punto := mas_lejano(arbol, desde)
	if punto != null:
		_faro(punto).usos += 1
	return punto


static func apagar(punto: Node3D) -> void:
	if not is_instance_valid(punto):
		return
	var faro := _faro(punto)
	faro.usos = maxi(faro.usos - 1, 0)


static func marcar_refugio(punto: Node3D) -> void:
	if not is_instance_valid(punto):
		return
	var faro := _faro(punto)
	faro.usos = maxi(faro.usos - 1, 0)
	faro.refugio = true


static func _faro(punto: Node3D) -> FaroMask:
	var faro := punto.get_node_or_null("FaroMask") as FaroMask
	if faro == null:
		faro = FaroMask.new()
		faro.name = "FaroMask"
		punto.add_child(faro)
	return faro
