class_name AvisoTecla
extends Node3D

const SALTO := 0.08
const VELOCIDAD := 5.0
const BAJADA := 0.12
const SIMBOLOS := ["o", "o", "+", "+", "/", ""]
const ACCIONES := ["MANTÉN", "PRESIONA x12", "MANTENGAN\nLOS DOS", "PRESIONEN\nLOS DOS x12", "ALTERNEN x12", ""]
# Índice 1 = jugador 1 (E), índice 2 = jugador 2 (ENTER)
const NOMBRES := ["", "E", "ENTER"]
const COLOR_MANTENER := Color("5FB88B")
const COLOR_PRESIONAR := Color("F2B632")

@onready var tecla_j1: MeshInstance3D = $Tecla2   # E (jugador 1)
@onready var tecla_j2: MeshInstance3D = $Tecla1   # ENTER (jugador 2)
@onready var simbolo: Label3D = $Simbolo
@onready var accion: Label3D = $Accion

var altura := 0.0
var material_j1: ShaderMaterial
var material_j2: ShaderMaterial

func _ready() -> void:
	altura = position.y
	material_j1 = tecla_j1.material_override.duplicate()
	tecla_j1.material_override = material_j1
	material_j2 = tecla_j2.material_override.duplicate()
	tecla_j2.material_override = material_j2

func _process(_delta: float) -> void:
	position.y = altura + sin(Time.get_ticks_msec() / 1000.0 * VELOCIDAD) * SALTO

func configurar(modo: int, mantener: bool) -> void:
	simbolo.text = SIMBOLOS[modo]
	accion.text = ACCIONES[modo]
	var color := COLOR_PRESIONAR
	if mantener:
		color = COLOR_MANTENER
	accion.modulate = color
	material_j1.set_shader_parameter("color_resalte", color)
	material_j2.set_shader_parameter("color_resalte", color)

## Elige qué teclas se ven: la del jugador 1 (E) y/o la del jugador 2 (ENTER)
func mostrar_teclas(jugador1: bool, jugador2: bool) -> void:
	tecla_j1.visible = jugador1
	tecla_j2.visible = jugador2

func mostrar_estado(presiona1: bool, presiona2: bool, siguiente: int) -> void:
	material_j1.set_shader_parameter("resaltada", siguiente != 2)
	material_j2.set_shader_parameter("resaltada", siguiente != 1)
	bajar(tecla_j1, presiona1)
	bajar(tecla_j2, presiona2)

func mostrar_secuencia(secuencia: Array, paso: int) -> void:
	var nombres := PackedStringArray()
	for i in range(paso, secuencia.size()):
		var tecla: int = secuencia[i]
		nombres.append(NOMBRES[tecla])
	accion.text = " ".join(nombres)

func bajar(tecla: MeshInstance3D, presionada: bool) -> void:
	tecla.position.y = 0.0
	if presionada:
		tecla.position.y = -BAJADA
