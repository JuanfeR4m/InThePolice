class_name FlechaEntrega
extends Node3D

const DISTANCIA := 2.6
const ESCALA := 2.0
const ALTURA := 0.15
const COLOR_J1 := Color(0.98, 0.63, 0.05)
const COLOR_J2 := Color(0.55, 0.92, 0.12)
const COLOR_BORDE := Color("1B2240")

var jugador2 := false

var _policia: Node3D
var _interactuar = null
var _tiempo := 0.0


func _ready() -> void:
	top_level = true
	scale = Vector3.ONE * ESCALA
	_policia = get_parent()
	_interactuar = _policia.get_node_or_null("Interactuar")
	add_child(_crear(0.07, COLOR_BORDE, 1))
	add_child(_crear(0.0, COLOR_J2 if jugador2 else COLOR_J1, 2))
	visible = false


func _process(delta: float) -> void:
	var punto := _punto_entrega()
	var dir := Vector3.ZERO
	if punto != null:
		dir = punto.global_position - _policia.global_position
		dir.y = 0.0
	visible = dir.length() > 0.01
	if not visible:
		return
	dir = dir.normalized()
	_tiempo += delta
	var salto := sin(_tiempo * 6.0) * 0.12
	global_position = _policia.global_position + dir * (DISTANCIA + salto) + Vector3.UP * ALTURA
	rotation.y = atan2(-dir.x, -dir.z)


func _punto_entrega() -> Node3D:
	if _interactuar == null:
		return null
	var c = _interactuar.agarrado
	if not is_instance_valid(c) or not c.es_administrativo:
		return null
	return c.punto_entrega()


func _crear(extra: float, color: Color, prioridad: int) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for v in _triangulos(extra):
		st.add_vertex(Vector3(v.x, 0.0, v.y))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true
	material.render_priority = prioridad
	material.albedo_color = color
	var malla := MeshInstance3D.new()
	malla.mesh = st.commit()
	malla.material_override = material
	return malla


func _triangulos(e: float) -> PackedVector2Array:
	var punta := Vector2(0.0, -1.0 - 1.4 * e)
	var base_izq := Vector2(-0.34 - e, -0.45 + e)
	var base_der := Vector2(0.34 + e, -0.45 + e)
	var a := Vector2(-0.1 - e, -0.45 + e)
	var b := Vector2(0.1 + e, -0.45 + e)
	var c := Vector2(0.1 + e, 0.05 + e)
	var d := Vector2(-0.1 - e, 0.05 + e)
	return PackedVector2Array([punta, base_der, base_izq, a, b, c, a, c, d])
