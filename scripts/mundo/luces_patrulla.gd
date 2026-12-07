extends Node3D

const TIEMPO := 0.3
const ENERGIA := 4.0

@export var barra_roja: MeshInstance3D
@export var barra_azul: MeshInstance3D

var reloj := 0.0
var rojo_prendido := true
var material_rojo: StandardMaterial3D
var material_azul: StandardMaterial3D

func _ready() -> void:
	reloj = randf() * TIEMPO
	rojo_prendido = randf() < 0.5
	material_rojo = barra_roja.mesh.material.duplicate()
	material_azul = barra_azul.mesh.material.duplicate()
	barra_roja.material_override = material_rojo
	barra_azul.material_override = material_azul
	actualizar()

func _process(delta: float) -> void:
	reloj += delta
	if reloj >= TIEMPO:
		reloj = 0.0
		rojo_prendido = not rojo_prendido
		actualizar()

func actualizar() -> void:
	material_rojo.emission_energy_multiplier = ENERGIA if rojo_prendido else 0.0
	material_azul.emission_energy_multiplier = 0.0 if rojo_prendido else ENERGIA
