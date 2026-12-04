extends Node3D

@export var lado := 18.5
@export var radio_esquina := 3.0
@export var velocidad := 6.0
@export var sentido := 1

var distancia := 0.0
var recto := 0.0
var arco := 0.0
var perimetro := 0.0

func _ready() -> void:
	recto = 2.0 * (lado - radio_esquina)
	arco = PI / 2.0 * radio_esquina
	perimetro = 4.0 * (recto + arco)
	distancia = randf() * perimetro

func _process(delta: float) -> void:
	distancia = fmod(distancia + velocidad * delta, perimetro)
	var s := distancia
	if sentido < 0:
		s = perimetro - distancia
	poner_en(s)

func poner_en(s: float) -> void:
	var c := lado - radio_esquina
	var tramo := recto + arco
	var vuelta := mini(int(s / tramo), 3)
	var u := s - vuelta * tramo
	var posicion := Vector3.ZERO
	var rumbo := 0.0
	if u < recto:
		var t := u - c
		match vuelta:
			0:
				posicion = Vector3(t, 0.0, -lado)
				rumbo = PI / 2.0
			1:
				posicion = Vector3(lado, 0.0, t)
				rumbo = 0.0
			2:
				posicion = Vector3(-t, 0.0, lado)
				rumbo = -PI / 2.0
			_:
				posicion = Vector3(-lado, 0.0, -t)
				rumbo = PI
	else:
		var a := (u - recto) / radio_esquina
		match vuelta:
			0:
				posicion = Vector3(c, 0.0, -c) + radio_esquina * Vector3(sin(a), 0.0, -cos(a))
				rumbo = PI / 2.0 - a
			1:
				posicion = Vector3(c, 0.0, c) + radio_esquina * Vector3(cos(a), 0.0, sin(a))
				rumbo = -a
			2:
				posicion = Vector3(-c, 0.0, c) + radio_esquina * Vector3(-sin(a), 0.0, cos(a))
				rumbo = -PI / 2.0 - a
			_:
				posicion = Vector3(-c, 0.0, -c) + radio_esquina * Vector3(-cos(a), 0.0, -sin(a))
				rumbo = PI - a
	if sentido < 0:
		rumbo += PI
	position = posicion
	rotation.y = rumbo
