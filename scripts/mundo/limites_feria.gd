class_name LimitesFeria
extends RefCounted
## Única fuente de verdad del tamaño de la feria.
## La cerca amarilla está en x = ±15 y z = ±15 (parque_base.tscn) y la feria está centrada en el
## origen. Si algún día cambias el tamaño de la feria, cambia SOLO MITAD_LADO aquí: la cámara, los
## policías, las peleas, los guardias y los manifestantes leen este valor.

## Mitad del lado de la feria (distancia del centro a la cerca)
const MITAD_LADO := 15.0
const CENTRO := Vector3.ZERO

## Qué tan pegado a la cerca puede quedar el cuerpo de un policía (la cerca mide 0.2 de grosor)
const MARGEN_JUGADOR := 0.6
## El centro de una pelea queda al menos así de lejos de la cerca:
## los peleadores (radio 1.0) y los curiosos (radio 2.2) siempre caben adentro
const MARGEN_PELEA := 3.5
## Cuánto se deja ver de la calle y las casas, más allá de la cerca
const MARGEN_CAMARA := 8.0


## Mueve `punto` hacia adentro si se pasó de la cerca (conserva la altura Y).
## `margen` es la distancia mínima que debe quedar entre el punto y la cerca.
static func limitar(punto: Vector3, margen: float = 0.0) -> Vector3:
	var l := MITAD_LADO - margen
	punto.x = clampf(punto.x, CENTRO.x - l, CENTRO.x + l)
	punto.z = clampf(punto.z, CENTRO.z - l, CENTRO.z + l)
	return punto


## ¿Está `punto` dentro de la cerca (con ese margen)?
static func esta_dentro(punto: Vector3, margen: float = 0.0) -> bool:
	var l := MITAD_LADO - margen
	return absf(punto.x - CENTRO.x) <= l and absf(punto.z - CENTRO.z) <= l


## Deja a un CharacterBody3D dentro de la cerca. Se llama justo después de move_and_slide().
## Si lo tuvo que mover, también le quita la velocidad que lo empujaba hacia afuera
## (así se desliza por la cerca en vez de quedar vibrando contra ella).
## Devuelve true si lo tuvo que corregir.
static func encerrar(cuerpo: CharacterBody3D, margen: float = MARGEN_JUGADOR) -> bool:
	var antes := cuerpo.global_position
	var despues := limitar(antes, margen)
	if despues.is_equal_approx(antes):
		return false
	cuerpo.global_position = despues
	if not is_equal_approx(despues.x, antes.x):
		cuerpo.velocity.x = 0.0
	if not is_equal_approx(despues.z, antes.z):
		cuerpo.velocity.z = 0.0
	return true
