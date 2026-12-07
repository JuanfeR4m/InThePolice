class_name LuzParpadeante
extends OmniLight3D

@export var energia_base := 2.0
@export var amplitud := 0.3
@export var velocidad := 4.0
@export var semilla := 7
@export var solo_de_noche := true

var ruido := FastNoiseLite.new()
var t := 0.0

func _ready() -> void:
	ruido.seed = semilla
	ruido.frequency = 1.0

func _process(delta: float) -> void:
	t += delta
	var noche := SistemaSol.luz_de_noche(get_tree()) if solo_de_noche else 1.0
	visible = noche > 0.01
	light_energy = energia(energia_base, amplitud, ruido.get_noise_1d(t * velocidad)) * noche

static func energia(base: float, amp: float, valor_ruido: float) -> float:
	return maxf(0.0, base * (1.0 + amp * valor_ruido))
