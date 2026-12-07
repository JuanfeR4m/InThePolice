class_name BarraVidaJugador
extends Node3D
## Barra de vida progresiva sobre el policía, siempre de frente a la cámara.

const ALTO := 3.7   # por encima del texto "Reanimar %" (que está a 3.0)
const ANCHO := 1.0
const ALTO_BARRA := 0.1
const MARGEN := 0.05
const VEL_RELLENO := 10.0   # qué tan rápido sigue la barra a la vida real
const VEL_ESTELA := 1.2     # la estela baja más despacio (fracción por segundo)
const COLOR_FONDO := Color("1B2240")
const COLOR_LLENA := Color("5FB88B")
const COLOR_BAJA := Color("D63A3A")
const COLOR_ESTELA := Color(1.0, 0.85, 0.85, 0.9)

## Nombres de las variables en salud.gd
@export var prop_vida := "vida"
@export var prop_maxima := "vida_maxima"

var pj
var fondo: MeshInstance3D
var estela: MeshInstance3D
var relleno: MeshInstance3D
var frac_relleno := 1.0
var frac_estela := 1.0


func _ready():
	pj = get_parent()
	position = Vector3(0.0, ALTO, 0.0)
	fondo = _cuadro(Vector2(ANCHO + MARGEN * 2.0, ALTO_BARRA + MARGEN * 2.0), COLOR_FONDO, 1)
	estela = _cuadro(Vector2(ANCHO, ALTO_BARRA), COLOR_ESTELA, 2)
	relleno = _cuadro(Vector2(ANCHO, ALTO_BARRA), COLOR_LLENA, 3)
	estela.position.z = 0.005
	relleno.position.z = 0.01
	add_child(fondo)
	add_child(estela)
	add_child(relleno)


func _process(delta):
	var salud = pj.get_node_or_null("Salud")
	if salud == null:
		return
	var maximo := float(salud.get(prop_maxima))
	if maximo <= 0.0:
		return
	var camara = get_viewport().get_camera_3d()
	if camara != null:
		global_basis = camara.global_basis

	var objetivo := clampf(float(salud.get(prop_vida)) / maximo, 0.0, 1.0)
	# El relleno sigue a la vida real con suavizado; la estela solo baja, y despacio
	frac_relleno = lerpf(frac_relleno, objetivo, 1.0 - exp(-VEL_RELLENO * delta))
	if objetivo > frac_estela:
		frac_estela = objetivo   # al curarse, la estela no se queda atrás
	else:
		frac_estela = maxf(move_toward(frac_estela, objetivo, VEL_ESTELA * delta), frac_relleno)

	_ajustar(relleno, frac_relleno)
	_ajustar(estela, frac_estela)
	var mat := relleno.material_override as StandardMaterial3D
	# Verde con vida llena, rojo cuando queda poca
	mat.albedo_color = COLOR_BAJA.lerp(COLOR_LLENA, clampf(frac_relleno * 1.6 - 0.3, 0.0, 1.0))


## La barra crece desde la izquierda: se escala en X y se corre para que el borde izquierdo quede fijo
func _ajustar(cuadro: MeshInstance3D, frac: float):
	cuadro.visible = frac > 0.002
	cuadro.scale.x = maxf(frac, 0.001)
	cuadro.position.x = -ANCHO * 0.5 + ANCHO * frac * 0.5


func _cuadro(tam: Vector2, color: Color, prioridad: int) -> MeshInstance3D:
	var cuadro := MeshInstance3D.new()
	var malla := QuadMesh.new()
	malla.size = tam
	cuadro.mesh = malla
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	mat.render_priority = prioridad
	cuadro.material_override = mat
	cuadro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cuadro
