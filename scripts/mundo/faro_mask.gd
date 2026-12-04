class_name FaroMask
extends Node3D

const COLOR := Color(0.37, 0.72, 0.55)

var usos := 0
var refugio := false

var _disco: MeshInstance3D
var _luz: OmniLight3D
var _tiempo := 0.0
var _ambiente: Node = null


func _ready() -> void:
	_disco = MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = PuntosMask.RADIO_LLEGADA
	cilindro.bottom_radius = PuntosMask.RADIO_LLEGADA
	cilindro.height = 0.06
	_disco.mesh = cilindro
	_disco.material_override = _material(0.4)
	_disco.position.y = 0.05
	add_child(_disco)

	var haz := MeshInstance3D.new()
	var columna := CylinderMesh.new()
	columna.top_radius = 0.3
	columna.bottom_radius = 0.3
	columna.height = 7.0
	haz.mesh = columna
	haz.material_override = _material(0.22)
	haz.position.y = 3.5
	add_child(haz)

	_luz = OmniLight3D.new()
	_luz.light_color = COLOR
	_luz.omni_range = 9.0
	_luz.position.y = 1.5
	add_child(_luz)
	visible = false


func _material(alfa: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(COLOR.r, COLOR.g, COLOR.b, alfa)
	return material


func _es_de_noche() -> bool:
	if not is_instance_valid(_ambiente):
		_ambiente = get_tree().get_first_node_in_group("ambiente_noche")
	return _ambiente != null and _ambiente.get("activa") == true


func _process(delta: float) -> void:
	visible = (usos > 0 or refugio) and _es_de_noche()
	if not visible:
		return
	_tiempo += delta
	var latido := sin(_tiempo * 4.0)
	_disco.scale = Vector3(1.0 + 0.05 * latido, 1.0, 1.0 + 0.05 * latido)
	var base := 2.2 if usos > 0 else 1.2
	_luz.light_energy = base + 0.5 * latido
