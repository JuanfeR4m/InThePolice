extends CanvasLayer

signal tutorial_terminado

@export_file("*.tscn") var escena_menu := "res://escenas/menu/menu_principal.tscn"
@export_file("*.tscn") var escena_siguiente := "res://escenas/nivel_1.tscn"

@export_group("Nombres de nodos en el mapa")
@export var nombre_jugador1 := "Personaje"
@export var nombre_jugador2 := "Personaje2"
@export var nombre_generador_incidentes := "GeneradorIncidentes"
@export var nombre_generador_ciudadanos := "GeneradorCiudadanos"

@export_group("Escenas que aparecen (vacías = se buscan solas)")
@export var escena_ciudadano: PackedScene
@export var escena_conflictivo: PackedScene
@export var escena_victima: PackedScene
@export var escena_incidente: PackedScene

@export_group("Dificultad del tutorial")
@export var ciudadanos_max := 6
@export var distancia_escena := 1.0

@export_group("Ritmo")
@export var pausa_inicial := 2.0
@export var pausa_entre_pasos := 1.5
@export var segundos_para_ofrecer_pasar := 25.0
@export var segundos_correr := 1.0

@export_group("Fase libre")
@export var segundos_libres := 70.0
@export var ciudadanos_libres := 10
@export var ciudadanos_libres_noche := 3
@export var ciudadanos_iniciales := 6
@export var ciudadanos_iniciales_noche := 3
@export var forzar_noche := false
@export var radio_aparicion_min := 3.0
@export var radio_aparicion_max := 9.0
@export var incidentes_libres := 2
@export var intervalo_incidentes := 8.0

@export_group("Limpieza del nivel")
@export var scripts_a_quitar: Array[String] = ["cronometro_hud.gd"]
@export var nodos_a_quitar: Array[String] = []

@export_group("Aspecto")
@export_enum("Arriba", "Centro", "Abajo") var altura_paneles := 1
@export var cartel_abajo := true
@export var mostrar_cartel := true
@export_file("*.png") var ruta_policia := "res://assets/tutorial/policia.png"
@export_file("*.ttf", "*.otf") var ruta_fuente := "res://assets/fonts/fuente_juego.ttf"

@export_group("Tipografías urbanas")
@export_file("*.ttf", "*.otf", "*.woff2") var fuente_titulo := "res://assets/fuentes/PermanentMarker-Regular.ttf"
@export_file("*.ttf", "*.otf", "*.woff2") var fuente_texto := "res://assets/fuentes/LilitaOne-Regular.woff2"
@export_file("*.ttf", "*.otf", "*.woff2") var fuente_aviso := "res://assets/fuentes/RubikSprayPaint-Regular.ttf"
@export_file("*.ttf", "*.otf", "*.woff2") var fuente_insignia := "res://assets/fuentes/SedgwickAveDisplay-Regular.ttf"

@export_group("Noche")
## Segundos que faltan para terminar la fase libre cuando empieza a oscurecer.
@export var noche_faltando := 28.0
@export var duracion_transicion := 4.0
## Multiplicador de la luz del sol al llegar la noche (0 = oscuro total).
@export var energia_sol_noche := 0.12
@export var energia_ambiente_noche := 0.4
## Luces (Light3D) en este grupo arrancan apagadas y se encienden con la noche.
@export var grupo_luces := "luces_noche"
## Nodo del ciclo día/noche del nivel (opcional). Se congela hasta que toque la noche.
@export var nombre_ciclo_dia := ""
## Ciudadano verde de noche (vacío = lo pone el generador por su cuenta).
@export var escena_ciudadano_noche: PackedScene

const AZUL := Color("1e88e5")
const AZUL_OSCURO := Color("0d2a5c")
const ROJO := Color("e53935")
const AMARILLO := Color("f5b700")
const PAPEL := Color("fbf8ee")
const VERDE := Color("2eb85c")
const NEGRO_CINTA := Color("151515")

const TAM_TECLA := 46.0
const ESTADO_CORRER := 2

const NOMBRES_TECLA := {
	"Left": "←", "Right": "→", "Up": "↑", "Down": "↓",
	"Kp Add": "+", "Kp Enter": "ENTER", "Space": "ESPACIO", "Enter": "ENTER",
}

const ACCIONES := {
	"mover": [["move_up1", "move_left1", "move_down1", "move_right1"], ["move_up2", "move_left2", "move_down2", "move_right2"]],
	"correr": [["correr"], ["correr2"]],
	"empujar": [["fuerza"], ["fuerza2"]],
	"interactuar": [["interactuar1"], ["interactuar2"]],
}

const PASOS := [
	{
		"id": "mover",
		"titulo": "MOVIMIENTO",
		"texto": "Camina hasta cada círculo amarillo.",
		"teclas": "mover",
		"objetivo": "Marcas",
	},
	{
		"id": "correr",
		"titulo": "CORRER",
		"texto": "Mantén la tecla mientras te mueves.",
		"teclas": "correr",
		"objetivo": "Correr",
	},
	{
		"id": "empujar",
		"titulo": "EMPUJAR",
		"texto": "Acércate al ciudadano y empújalo.",
		"teclas": "empujar",
		"objetivo": "Empujar al ciudadano",
	},
	{
		"id": "agarrar",
		"titulo": "AGARRAR",
		"texto": "Agarra al ciudadano y llévalo al círculo verde.",
		"teclas": "interactuar",
		"objetivo": "Llevarlo a zona segura",
	},
	{
		"id": "incidente",
		"titulo": "¡INCIDENTE!",
		"texto": "Hay una pelea. Acércate a la nube y mantén la tecla hasta resolverla.",
		"teclas": "interactuar",
		"objetivo": "Resolver el conflicto",
	},
	{
		"id": "defender",
		"titulo": "DEFENDER",
		"texto": "¡Un agresor ataca! Ponte en medio y empújalo para defender al ciudadano.",
		"teclas": "empujar",
		"objetivo": "Apartar al agresor",
	},
	{
		"id": "libre",
		"titulo": "",
		"texto": "",
		"teclas": "",
		"objetivo": "",
	},
	{
		"id": "fin",
		"titulo": "¡LISTO PARA PATRULLAR!",
		"texto": "Entrenamiento completado. La ciudad te necesita, agente.",
		"teclas": "",
		"objetivo": "",
	},
]

var _cartel: PanelContainer
var _lado: Array = [{}, {}]
var _titulo: Label
var _texto: Label
var _fila_obj: HBoxContainer
var _etq_obj: Label
var _barra: ProgressBar
var _aviso: Label
var _contador: Label
var _cronometro: Label
var _btn_saltar: Button
var _btn_pasar: Button
var _btn_menu: Button
var _btn_seguir: Button
var _fuente: Font = null
var _fuentes := {}
var _noche_activa := false
var _ciclo: Node = null
var _esc := 1.0
var _teclas_vivas: Array = []
var _hay_teclas := false

var _jug: Array = []
var _generador: Node = null
var _gen_ciud: Node = null
var _paso := -1
var _paso_id := ""
var _hecho := false
var _valor := 0.0
var _meta := 1.0
var _t_paso := 0.0
var _terminado := false

const RUTA_CIUDADANO := "res://escenas/personajes/ciudadano_tonto.tscn"
const RUTA_CONFLICTIVO := "res://escenas/personajes/ciudadano_conflictivo.tscn"
const RUTA_VICTIMA := "res://escenas/personajes/ciudadano_miedoso.tscn"

const OFF_MARCAS := [Vector3(-5, 0, 0), Vector3(5, 0, 0), Vector3(0, 0, -6)]
const OFF_EMPUJAR := Vector3(-3, 0, -3)
const OFF_CIUDADANO := Vector3(-4, 0, -2)
const OFF_ZONA := Vector3(5, 0, -1)
const OFF_INCIDENTE := Vector3(0, 0, -4)
const OFF_PELEADOR1 := Vector3(-0.7, 0, -4)
const OFF_PELEADOR2 := Vector3(0.7, 0, -4)
const OFF_VICTIMA := Vector3(0.8, 0, -3)
const OFF_AGRESOR := Vector3(-2.0, 0, -3)
const RADIO_ZONA := 1.9
const RADIO_MARCA := 0.9

var _temporales: Array = []
var _c_paso := Vector3.ZERO
var _marcas_pos: Array = []
var _marca_i := 0
var _marca_vis: MeshInstance3D = null
var _zona_vis: MeshInstance3D = null
var _zona_pos := Vector3.ZERO
var _ciud: Node3D = null
var _agresor: Node3D = null
var _etapa := 0


func _ready() -> void:
	layer = 90
	var raiz := get_parent()
	_jug = [_buscar(raiz, nombre_jugador1), _buscar(raiz, nombre_jugador2)]
	_generador = _buscar(raiz, nombre_generador_incidentes)
	_gen_ciud = _buscar(raiz, nombre_generador_ciudadanos)
	if _generador != null:
		_generador.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		push_warning("tutorial_guiado: no encontré '%s'; los incidentes automáticos seguirán activos." % nombre_generador_incidentes)
	_cargar_escenas()
	_quitar_reloj(false)
	get_tree().create_timer(1.0).timeout.connect(_quitar_reloj.bind(true))
	_cargar_fuentes()
	_ciclo = _buscar(raiz, nombre_ciclo_dia) if nombre_ciclo_dia != "" else null
	if _ciclo != null:
		_ciclo.process_mode = Node.PROCESS_MODE_DISABLED
	_avisar_noche(false)

	_construir_hud()
	_reducir_multitud()

	await get_tree().create_timer(pausa_inicial).timeout
	if not _terminado:
		_iniciar_paso(0)


func _exit_tree() -> void:
	_terminado = true


func _cargar_fuentes() -> void:
	var rutas := {
		"titulo": fuente_titulo, "texto": fuente_texto,
		"aviso": fuente_aviso, "insignia": fuente_insignia,
	}
	for rol in rutas:
		var r: String = rutas[rol]
		if r != "" and ResourceLoader.exists(r):
			_fuentes[rol] = load(r)
		else:
			push_warning("tutorial_guiado: no encontré la fuente '%s' (%s)." % [rol, r])
	if ResourceLoader.exists(ruta_fuente):
		_fuente = load(ruta_fuente)


func _buscar(raiz: Node, nombre: String) -> Node:
	if raiz == null:
		return null
	return raiz.find_child(nombre, true, false)


func _cargar_escenas() -> void:
	if escena_ciudadano == null and ResourceLoader.exists(RUTA_CIUDADANO):
		escena_ciudadano = load(RUTA_CIUDADANO)
	if escena_conflictivo == null and ResourceLoader.exists(RUTA_CONFLICTIVO):
		escena_conflictivo = load(RUTA_CONFLICTIVO)
	if escena_victima == null and ResourceLoader.exists(RUTA_VICTIMA):
		escena_victima = load(RUTA_VICTIMA)
	var incidentes := _generador as GeneradorIncidentes
	if escena_incidente == null and incidentes != null:
		escena_incidente = incidentes.escena_incidente
	if escena_ciudadano == null:
		push_warning("tutorial_guiado: falta 'Escena Ciudadano' (ciudadano_tonto.tscn).")
	if escena_incidente == null:
		push_warning("tutorial_guiado: no hay escena de incidente (asigna 'Escena Incidente').")


func _quitar_reloj(avisar: bool) -> void:
	if _terminado:
		return
	var raiz := get_parent()
	if raiz == null:
		return
	var encontrados := 0
	for n in raiz.find_children("*", "", true, false):
		if n == self:
			continue
		var apagar := String(n.name) in nodos_a_quitar
		var sc: Script = n.get_script()
		if sc != null and sc.resource_path.get_file() in scripts_a_quitar:
			apagar = true
		if not apagar:
			continue
		encontrados += 1
		n.process_mode = Node.PROCESS_MODE_DISABLED
		for t in n.find_children("*", "Timer", true, false):
			(t as Timer).stop()
		if "visible" in n:
			n.set("visible", false)
	if avisar and encontrados == 0 and (not scripts_a_quitar.is_empty() or not nodos_a_quitar.is_empty()):
		push_warning("tutorial_guiado: no encontré el reloj. Pon su script en 'Scripts A Quitar' o el nombre del nodo en 'Nodos A Quitar'.")


func _reducir_multitud() -> void:
	if ciudadanos_max <= 0:
		return
	await get_tree().create_timer(1.5).timeout
	if _terminado:
		return
	if _gen_ciud != null:
		_gen_ciud.process_mode = Node.PROCESS_MODE_DISABLED
	var lista := get_tree().get_nodes_in_group("ciudadanos")
	if lista.size() <= ciudadanos_max:
		return
	lista.sort_custom(_esta_mas_cerca)
	for i in range(ciudadanos_max, lista.size()):
		(lista[i] as Node).queue_free()


func _esta_mas_cerca(a: Node3D, b: Node3D) -> bool:
	var ref := _pos_jug(0)
	return _dist_xz(a.global_position, ref) < _dist_xz(b.global_position, ref)


func _pos_jug(p: int) -> Vector3:
	if is_instance_valid(_jug[p]):
		return (_jug[p] as Node3D).global_position
	return Vector3(9999, 9999, 9999)


func _dist_xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _centro() -> Vector3:
	var suma := Vector3.ZERO
	var n := 0
	for p in 2:
		if is_instance_valid(_jug[p]):
			suma += (_jug[p] as Node3D).global_position
			n += 1
	return suma / float(n) if n > 0 else Vector3.ZERO


func _ajustar_a_suelo(pos: Vector3) -> Vector3:
	var mapa: RID = get_viewport().world_3d.navigation_map
	if NavigationServer3D.map_get_regions(mapa).size() > 0 and NavigationServer3D.map_get_iteration_id(mapa) > 0:
		return NavigationServer3D.map_get_closest_point(mapa, pos)
	return pos


func _punto_rel(offset: Vector3) -> Vector3:
	return _ajustar_a_suelo(_c_paso + offset * distancia_escena)


func _agregar(n: Node, pos: Vector3) -> void:
	var padre := get_parent()
	if n is Node3D:
		var n3 := n as Node3D
		n3.position = (padre as Node3D).to_local(pos) if padre is Node3D else pos
	padre.add_child(n)


func _spawn(escena: PackedScene, pos: Vector3) -> Node3D:
	if escena == null:
		return null
	var n := escena.instantiate()
	_agregar(n, pos)
	_temporales.append(n)
	return n as Node3D


func _crear_marcador(color: Color, radio: float, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = radio
	cil.bottom_radius = radio
	cil.height = 0.08
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = color
	cil.material = mat
	mi.mesh = cil
	_agregar(mi, pos + Vector3(0, 0.05, 0))
	_temporales.append(mi)
	return mi


func _limpiar_temporales() -> void:
	for n in _temporales:
		if is_instance_valid(n):
			n.queue_free()
	_temporales.clear()
	_marca_vis = null
	_zona_vis = null
	_ciud = null
	_agresor = null


func _preparar_mundo(id: String) -> void:
	_limpiar_temporales()
	_marca_i = 0
	_etapa = 0
	_c_paso = _centro()
	match id:
		"mover":
			_marcas_pos.clear()
			for o in OFF_MARCAS:
				_marcas_pos.append(_punto_rel(o))
			_marca_vis = _crear_marcador(AMARILLO, RADIO_MARCA, _marcas_pos[0])
		"empujar":
			_ciud = _spawn(escena_ciudadano, _punto_rel(OFF_EMPUJAR))
		"agarrar":
			_ciud = _spawn(escena_ciudadano, _punto_rel(OFF_CIUDADANO))
			_zona_pos = _punto_rel(OFF_ZONA)
			_zona_vis = _crear_marcador(VERDE, RADIO_ZONA, _zona_pos)
		"incidente":
			_generar_incidente()
		"defender":
			_generar_agresion()
		"libre":
			_empezar_libre()


func _generar_incidente() -> void:
	if escena_incidente == null:
		return
	_spawn(escena_ciudadano, _punto_rel(OFF_PELEADOR1))
	_spawn(escena_ciudadano, _punto_rel(OFF_PELEADOR2))
	var inc := escena_incidente.instantiate() as IncidentePresionado
	inc.modo = IncidentePresionado.Modo.MANTENER
	inc.resuelto.connect(_on_incidente_resuelto)
	inc.escalado.connect(_on_incidente_escalado)
	_agregar(inc, _punto_rel(OFF_INCIDENTE))
	_temporales.append(inc)


func _on_incidente_resuelto(_incidente: IncidentePresionado) -> void:
	if _terminado or _paso_id != "incidente":
		return
	_sumar(_meta)


func _on_incidente_escalado(_incidente: IncidentePresionado) -> void:
	if _terminado or _paso_id != "incidente":
		return
	get_tree().create_timer(1.5).timeout.connect(_reintentar_incidente)


func _reintentar_incidente() -> void:
	if _terminado or _paso_id != "incidente" or _hecho:
		return
	_limpiar_temporales()
	_generar_incidente()


func _generar_agresion() -> void:
	var victima := _spawn(escena_victima, _punto_rel(OFF_VICTIMA))
	_agresor = _spawn(escena_conflictivo, _punto_rel(OFF_AGRESOR))
	if _agresor != null and victima != null:
		_atacar_victima(_agresor, victima)


func _atacar_victima(agresor: Node3D, victima: Node3D) -> void:
	await get_tree().process_frame
	if is_instance_valid(agresor) and is_instance_valid(victima) \
			and agresor.has_method("atacar_administrativo"):
		agresor.call("atacar_administrativo", victima)


func _empezar_libre() -> void:
	_cronometro.visible = true
	_noche_activa = false
	_avisar_noche(false)
	for l in get_tree().get_nodes_in_group(grupo_luces):
		if l is Light3D:
			l.set_meta("energia_original", l.light_energy)
			l.light_energy = 0.0
	var ciudadanos := _gen_ciud as GeneradorCiudadanos
	if ciudadanos != null:
		ciudadanos.maximo = ciudadanos_libres
		ciudadanos.maximo_noche = ciudadanos_libres_noche
		ciudadanos.process_mode = Node.PROCESS_MODE_INHERIT
	_aparecer_ciudadanos_en_centro()
	var incidentes := _generador as GeneradorIncidentes
	if incidentes != null:
		incidentes.maximo_activos = incidentes_libres
		incidentes.process_mode = Node.PROCESS_MODE_INHERIT
		for nodo in incidentes.find_children("*", "Timer", true, false):
			var reloj := nodo as Timer
			reloj.wait_time = intervalo_incidentes
			reloj.start()


func _es_de_noche() -> bool:
	# Solo el tutorial decide cuándo es de noche (así el ciclo del nivel no la adelanta).
	return forzar_noche or _noche_activa


const PROPS_NOCHE := ["es_noche", "noche", "is_night", "de_noche"]
const METODOS_NOCHE := ["activar_noche", "iniciar_noche", "empezar_noche"]


func _avisar_noche(valor: bool) -> void:
	for nodo in [_gen_ciud, _generador, _ciclo, get_parent()]:
		if nodo == null:
			continue
		for prop in PROPS_NOCHE:
			if prop in nodo:
				nodo.set(prop, valor)
	if valor:
		for nodo in [_ciclo, _gen_ciud]:
			if nodo == null:
				continue
			for m in METODOS_NOCHE:
				if nodo.has_method(m):
					nodo.call(m)
					break


func _empezar_noche() -> void:
	if _noche_activa:
		return
	_noche_activa = true
	if _ciclo != null:
		_ciclo.process_mode = Node.PROCESS_MODE_INHERIT
	_avisar_noche(true)

	# Oscurece poco a poco y enciende las luces, sin cortes bruscos.
	var raiz := get_parent()
	var tw := create_tween().set_parallel(true)
	for sol in raiz.find_children("*", "DirectionalLight3D", true, false):
		tw.tween_property(sol, "light_energy", (sol as DirectionalLight3D).light_energy * energia_sol_noche, duracion_transicion)
	for we in raiz.find_children("*", "WorldEnvironment", true, false):
		var env: Environment = (we as WorldEnvironment).environment
		if env != null:
			tw.tween_property(env, "ambient_light_energy", env.ambient_light_energy * energia_ambiente_noche, duracion_transicion)
			tw.tween_property(env, "background_energy_multiplier", env.background_energy_multiplier * energia_ambiente_noche, duracion_transicion)
	for l in get_tree().get_nodes_in_group(grupo_luces):
		if l is Light3D:
			var meta: float = l.get_meta("energia_original", 1.0)
			tw.tween_property(l, "light_energy", meta, duracion_transicion)

	# Salen los ciudadanos de noche (verdes).
	for c in get_tree().get_nodes_in_group("ciudadanos"):
		(c as Node).queue_free()
	_aparecer_ciudadanos_en_centro()


var _t_limite := 0.0


func _limitar_ciudadanos(delta: float) -> void:
	_t_limite += delta
	if _t_limite < 0.5:
		return
	_t_limite = 0.0
	var tope := ciudadanos_libres_noche if _es_de_noche() else ciudadanos_libres
	var lista := get_tree().get_nodes_in_group("ciudadanos")
	if lista.size() <= tope:
		return
	lista.sort_custom(_esta_mas_cerca)
	for i in range(tope, lista.size()):
		(lista[i] as Node).queue_free()


func _aparecer_ciudadanos_en_centro() -> void:
	var noche := _es_de_noche()
	var cantidad := ciudadanos_iniciales_noche if noche else ciudadanos_iniciales
	var escena := escena_ciudadano_noche if (noche and escena_ciudadano_noche != null) else escena_ciudadano
	var centro := _centro()
	for i in cantidad:
		var ang := randf() * TAU
		var r := randf_range(radio_aparicion_min, radio_aparicion_max) * distancia_escena
		var pos := centro + Vector3(cos(ang) * r, 0, sin(ang) * r)
		_spawn(escena, _ajustar_a_suelo(pos))


func _terminar_libre() -> void:
	_cronometro.visible = false
	var incidentes := _generador as GeneradorIncidentes
	if incidentes != null:
		incidentes.process_mode = Node.PROCESS_MODE_DISABLED
		incidentes.cancelar_incidentes()
		incidentes.cambiar_ira(-GeneradorIncidentes.IRA_MAXIMA)
	if _gen_ciud != null:
		_gen_ciud.process_mode = Node.PROCESS_MODE_DISABLED


func _formato(tiempo: float) -> String:
	var segundos := int(ceil(maxf(tiempo, 0.0)))
	return "%d:%02d" % [floori(segundos / 60.0), segundos % 60]


func _input(event: InputEvent) -> void:
	if _terminado or _hecho:
		return
	var objetivo: Node3D = _ciud if _paso_id == "empujar" else (_agresor if _paso_id == "defender" else null)
	if not is_instance_valid(objetivo) or objetivo.get("empujado") != null:
		return
	for p in 2:
		var accion := "fuerza" if p == 0 else "fuerza2"
		if InputMap.has_action(accion) and event.is_action_pressed(accion) \
				and _dist_xz(objetivo.global_position, _pos_jug(p)) < 3.4:
			_sumar(_meta)
			return


func _fue_empujado(n: Node3D) -> bool:
	return is_instance_valid(n) and n.get("empujado") == true


func _physics_process(delta: float) -> void:
	if _terminado or _paso_id == "":
		return
	_t_paso += delta
	if not _hecho and _paso_id != "fin" and _t_paso >= segundos_para_ofrecer_pasar:
		_btn_pasar.visible = true
	if _hecho:
		return
	match _paso_id:
		"mover": _proc_mover()
		"correr": _proc_correr(delta)
		"empujar":
			if _fue_empujado(_ciud):
				_sumar(_meta)
		"agarrar": _proc_agarrar()
		"defender":
			if _fue_empujado(_agresor):
				_sumar(_meta)
		"libre":
			if not _noche_activa and (_meta - _valor) <= noche_faltando:
				_empezar_noche()
			_limitar_ciudadanos(delta)
			_sumar(delta)
			_cronometro.text = _formato(_meta - _valor)


func _proc_mover() -> void:
	if _marca_i >= _marcas_pos.size():
		return
	var m: Vector3 = _marcas_pos[_marca_i]
	for p in 2:
		if _dist_xz(_pos_jug(p), m) < RADIO_MARCA + 0.3:
			_marca_i += 1
			if is_instance_valid(_marca_vis):
				if _marca_i < _marcas_pos.size():
					_marca_vis.global_position = (_marcas_pos[_marca_i] as Vector3) + Vector3(0, 0.05, 0)
				else:
					_marca_vis.visible = false
			_sumar(1)
			break


func _proc_correr(delta: float) -> void:
	for p in 2:
		if is_instance_valid(_jug[p]):
			var e = _jug[p].get("estado")
			if e != null and int(e) == ESTADO_CORRER:
				_sumar(delta)


func _proc_agarrar() -> void:
	if _etapa == 0:
		for p in 2:
			if is_instance_valid(_jug[p]) and _jug[p].get("agarrando") == true:
				_etapa = 1
				_sumar(1)
				break
	elif is_instance_valid(_ciud) and _dist_xz(_ciud.global_position, _zona_pos) < RADIO_ZONA:
		_sumar(1)


func _iniciar_paso(i: int) -> void:
	if _terminado or i >= PASOS.size():
		return
	_paso = i
	var p: Dictionary = PASOS[i]
	_paso_id = p["id"]
	_hecho = false
	_valor = 0.0
	_t_paso = 0.0

	match _paso_id:
		"mover": _meta = float(OFF_MARCAS.size())
		"correr": _meta = maxf(segundos_correr, 0.1)
		"agarrar": _meta = 2.0
		"libre": _meta = maxf(segundos_libres, 1.0)
		_: _meta = 1.0

	_titulo.text = p["titulo"]
	_texto.text = p["texto"]

	_limpiar_teclas()
	var grupo: String = p["teclas"]
	_hay_teclas = grupo != ""
	if _hay_teclas:
		for j in 2:
			_construir_teclas(_lado[j]["cont"], grupo, j)

	var objetivo: String = p["objetivo"]
	_fila_obj.visible = objetivo != ""
	_etq_obj.text = objetivo
	_barra.max_value = _meta
	_barra.value = 0.0
	_aviso.visible = false
	_btn_pasar.visible = false

	var es_fin := _paso_id == "fin"
	_btn_saltar.visible = not es_fin
	_btn_menu.visible = es_fin
	_btn_seguir.visible = es_fin
	_contador.text = "%d / %d" % [_paso + 1, PASOS.size()]

	_preparar_mundo(_paso_id)

	if es_fin:
		_hecho = true
		Progreso.marcar_tutorial_completado()
		tutorial_terminado.emit()

	_mostrar_ui()


func _sumar(v: float) -> void:
	if _hecho:
		return
	_valor = minf(_valor + v, _meta)
	_barra.value = _valor
	if _valor >= _meta:
		_completar()


func _completar() -> void:
	if _hecho or _terminado:
		return
	_hecho = true
	if _paso_id == "libre":
		_terminar_libre()
	_valor = _meta
	_barra.value = _meta
	_aviso.visible = true
	_btn_pasar.visible = false
	var p := _paso
	await get_tree().create_timer(1.2).timeout
	if _terminado or p != _paso:
		return
	_ocultar_ui()
	await get_tree().create_timer(pausa_entre_pasos).timeout
	if _terminado or p != _paso:
		return
	_iniciar_paso(_paso + 1)


func _ir_al_menu() -> void:
	_ir_a_escena(escena_menu, "Escena Menu")


func _ir_a_siguiente() -> void:
	_ir_a_escena(escena_siguiente, "Escena Siguiente")


func _ir_a_escena(ruta: String, campo: String) -> void:
	if _terminado:
		return
	if ruta == "" or not ResourceLoader.exists(ruta):
		push_error("tutorial_guiado: no existe la escena '%s'. Revisa '%s' en el inspector." % [ruta, campo])
		return
	_terminado = true
	_limpiar_temporales()
	get_tree().paused = false
	get_tree().change_scene_to_file(ruta)


func _mostrar_ui() -> void:
	var mostrar: Array = []
	if mostrar_cartel and _paso_id != "libre":
		mostrar.append(_cartel)
	if _hay_teclas:
		mostrar.append(_lado[0]["panel"])
		mostrar.append(_lado[1]["panel"])
	for c in [_cartel, _lado[0]["panel"], _lado[1]["panel"]]:
		c.visible = c in mostrar
		if c.visible:
			c.modulate.a = 0.0
			create_tween().tween_property(c, "modulate:a", 1.0, 0.3)


func _ocultar_ui() -> void:
	for c in [_cartel, _lado[0]["panel"], _lado[1]["panel"]]:
		if not c.visible:
			continue
		var tw := create_tween()
		tw.tween_property(c, "modulate:a", 0.0, 0.3)
		tw.tween_callback(c.hide)


func _limpiar_teclas() -> void:
	_teclas_vivas.clear()
	for j in 2:
		var cont: Control = _lado[j]["cont"]
		for h in cont.get_children():
			cont.remove_child(h)
			h.queue_free()


func _nombre_tecla(accion: String) -> String:
	if not InputMap.has_action(accion):
		return "—"
	for ev in InputMap.action_get_events(accion):
		if ev is InputEventKey:
			var k: Key = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
			var n := OS.get_keycode_string(k)
			return NOMBRES_TECLA.get(n, n)
	return "—"


func _estilo_tecla(pulsada: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = AMARILLO if pulsada else Color.WHITE
	sb.border_color = AZUL_OSCURO
	sb.set_border_width_all(int(2 * _esc))
	sb.border_width_bottom = int((2 if pulsada else 6) * _esc)
	sb.set_corner_radius_all(int(9 * _esc))
	sb.content_margin_left = 6 * _esc
	sb.content_margin_right = 6 * _esc
	sb.content_margin_top = (6 if pulsada else 2) * _esc
	sb.content_margin_bottom = 2 * _esc
	if not pulsada:
		sb.shadow_color = Color(0, 0, 0, 0.28)
		sb.shadow_size = int(3 * _esc)
		sb.shadow_offset = Vector2(0, 3 * _esc)
	return sb


func _crear_tecla(accion: String) -> Control:
	var glifo := _nombre_tecla(accion).to_upper()
	var largo := glifo.length()
	var px := TAM_TECLA * _esc
	var caja := PanelContainer.new()
	caja.custom_minimum_size = Vector2(px * (1.0 if largo <= 1 else minf(1.0 + (largo - 1) * 0.3, 2.8)), px)
	var normal := _estilo_tecla(false)
	var hundida := _estilo_tecla(true)
	caja.add_theme_stylebox_override("panel", normal)

	var l := Label.new()
	l.text = glifo
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_estilo_texto(l, 22.0 if largo <= 1 else 14.0, AZUL_OSCURO)
	caja.add_child(l)

	_teclas_vivas.append({
		"accion": accion, "caja": caja, "pulsada": false,
		"sb_normal": normal, "sb_pulsada": hundida, "fase": float(_teclas_vivas.size()),
	})
	return caja


func _espaciador() -> Control:
	var e := Control.new()
	e.custom_minimum_size = Vector2(TAM_TECLA * _esc, TAM_TECLA * _esc)
	return e


func _construir_teclas(cont: Control, grupo: String, jugador: int) -> void:
	var acciones: Array = ACCIONES[grupo][jugador]
	var separacion := int(6 * _esc)
	if grupo == "mover":
		var rej := GridContainer.new()
		rej.columns = 3
		rej.add_theme_constant_override("h_separation", separacion)
		rej.add_theme_constant_override("v_separation", separacion)
		rej.add_child(_espaciador())
		rej.add_child(_crear_tecla(acciones[0]))
		rej.add_child(_espaciador())
		rej.add_child(_crear_tecla(acciones[1]))
		rej.add_child(_crear_tecla(acciones[2]))
		rej.add_child(_crear_tecla(acciones[3]))
		cont.add_child(rej)
	else:
		var fila := HBoxContainer.new()
		fila.alignment = BoxContainer.ALIGNMENT_CENTER
		fila.add_theme_constant_override("separation", separacion)
		for a in acciones:
			fila.add_child(_crear_tecla(a))
		cont.add_child(fila)


func _process(_delta: float) -> void:
	if _terminado:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var pulso := 1.0 + 0.07 * sin(t * 6.0)
	if is_instance_valid(_marca_vis):
		_marca_vis.scale = Vector3(pulso, 1, pulso)
	if is_instance_valid(_zona_vis):
		_zona_vis.scale = Vector3(pulso, 1, pulso)
	for k in _teclas_vivas:
		var caja: PanelContainer = k["caja"]
		if not is_instance_valid(caja):
			continue
		var accion: String = k["accion"]
		var pulsada := InputMap.has_action(accion) and Input.is_action_pressed(accion)
		if pulsada != k["pulsada"]:
			k["pulsada"] = pulsada
			caja.add_theme_stylebox_override("panel", k["sb_pulsada"] if pulsada else k["sb_normal"])
		caja.pivot_offset = caja.size / 2.0
		var s := 0.94 if pulsada else 1.0 + 0.04 * sin(t * 5.0 + float(k["fase"]))
		caja.scale = Vector2(s, s)


func _caja_estilo(color: Color, radio: float, borde := 0.0, color_borde := Color.BLACK) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radio * _esc))
	if borde > 0.0:
		sb.border_color = color_borde
		sb.set_border_width_all(int(borde * _esc))
	return sb


func _estilo_texto(l: Control, tam: float, color: Color, color_borde := Color.TRANSPARENT, borde := 0.0, rol := "texto") -> void:
	var f: Font = _fuentes.get(rol, _fuente)
	if f:
		l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", int(tam * _esc))
	l.add_theme_color_override("font_color", color)
	if borde > 0.0:
		l.add_theme_color_override("font_outline_color", color_borde)
		l.add_theme_constant_override("outline_size", int(borde * _esc))


func _dibujar_cinta(c: Control, color: Color) -> void:
	var h := c.size.y
	c.draw_rect(Rect2(Vector2.ZERO, c.size), color)
	var paso := h * 1.4
	var x := -h
	while x < c.size.x:
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(x, h), Vector2(x + paso * 0.5, h),
			Vector2(x + paso * 0.5 + h, 0), Vector2(x + h, 0)]), NEGRO_CINTA)
		x += paso


func _crear_cinta(color: Color) -> Control:
	var c := Control.new()
	c.clip_contents = true
	c.custom_minimum_size = Vector2(0, 9 * _esc)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_dibujar_cinta.bind(c, color))
	return c


func _marco_foto() -> Control:
	var marco := PanelContainer.new()
	marco.custom_minimum_size = Vector2(58 * _esc, 58 * _esc)
	marco.add_theme_stylebox_override("panel", _caja_estilo(Color("dcecfb"), 8, 3, AZUL_OSCURO))
	var m := MarginContainer.new()
	for lado in ["left", "top", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + lado, int(3 * _esc))
	marco.add_child(m)
	if ResourceLoader.exists(ruta_policia):
		var foto := TextureRect.new()
		foto.texture = load(ruta_policia)
		foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		foto.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		m.add_child(foto)
	else:
		var vacio := ColorRect.new()
		vacio.color = Color("ddd6c6")
		m.add_child(vacio)
	return marco


func _estilizar_boton(btn: Button, base: Color, color_texto: Color) -> void:
	_estilo_texto(btn, 16, color_texto)
	btn.add_theme_color_override("font_hover_color", color_texto)
	btn.add_theme_color_override("font_pressed_color", color_texto)
	for estado in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = base
		match estado:
			"hover", "focus": sb.bg_color = base.lightened(0.15)
			"pressed": sb.bg_color = base.darkened(0.15)
			"disabled": sb.bg_color = Color("c9c9c9")
		sb.border_color = AZUL_OSCURO
		sb.set_border_width_all(int(3 * _esc))
		sb.border_width_bottom = int(5 * _esc)
		sb.set_corner_radius_all(int(9 * _esc))
		sb.content_margin_left = 16 * _esc
		sb.content_margin_right = 16 * _esc
		sb.content_margin_top = 3 * _esc
		sb.content_margin_bottom = 3 * _esc
		btn.add_theme_stylebox_override(estado, sb)


func _boton_plano(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	_estilo_texto(b, 14, AZUL)
	b.add_theme_color_override("font_hover_color", AZUL_OSCURO)
	return b


func _construir_hud() -> void:
	var vp := get_viewport().get_visible_rect().size
	_esc = vp.y / 720.0
	_construir_lado(0, false)
	_construir_lado(1, true)
	_construir_cartel(vp)
	_construir_cronometro()


func _construir_cronometro() -> void:
	_cronometro = Label.new()
	_cronometro.anchor_left = 0.5
	_cronometro.anchor_right = 0.5
	_cronometro.offset_left = -40 * _esc
	_cronometro.offset_right = 40 * _esc
	_cronometro.offset_top = 8 * _esc
	_cronometro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estilo_texto(_cronometro, 24, Color.WHITE, AZUL_OSCURO, 6, "aviso")
	_cronometro.visible = false
	add_child(_cronometro)


func _construir_lado(jugador: int, derecha: bool) -> void:
	var color := ROJO if derecha else AZUL
	var panel := PanelContainer.new()
	var margen_borde := 10 * _esc
	if derecha:
		panel.anchor_left = 1.0
		panel.anchor_right = 1.0
		panel.offset_left = -margen_borde
		panel.offset_right = -margen_borde
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	else:
		panel.anchor_left = 0.0
		panel.anchor_right = 0.0
		panel.offset_left = margen_borde
		panel.offset_right = margen_borde
		panel.grow_horizontal = Control.GROW_DIRECTION_END
	var v := 0.0 if altura_paneles == 0 else (0.5 if altura_paneles == 1 else 1.0)
	panel.anchor_top = v
	panel.anchor_bottom = v
	match altura_paneles:
		0:
			panel.offset_top = 70 * _esc
			panel.offset_bottom = 70 * _esc
			panel.grow_vertical = Control.GROW_DIRECTION_END
		1:
			panel.grow_vertical = Control.GROW_DIRECTION_BOTH
		2:
			panel.offset_top = -12 * _esc
			panel.offset_bottom = -12 * _esc
			panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.add_theme_stylebox_override("panel", _caja_estilo(PAPEL, 12, 4, color))
	panel.visible = false
	add_child(panel)

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", int(6 * _esc))
	panel.add_child(raiz)
	raiz.add_child(_crear_cinta(color))

	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", int(12 * _esc))
	margen.add_theme_constant_override("margin_right", int(12 * _esc))
	margen.add_theme_constant_override("margin_bottom", int(10 * _esc))
	raiz.add_child(margen)

	var cont := VBoxContainer.new()
	cont.alignment = BoxContainer.ALIGNMENT_CENTER
	cont.add_theme_constant_override("separation", int(6 * _esc))
	margen.add_child(cont)

	var insignia := PanelContainer.new()
	insignia.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb := _caja_estilo(color, 99, 0)
	sb.content_margin_left = 12 * _esc
	sb.content_margin_right = 12 * _esc
	sb.content_margin_top = 1 * _esc
	sb.content_margin_bottom = 1 * _esc
	insignia.add_theme_stylebox_override("panel", sb)
	var num := Label.new()
	num.text = str(jugador + 1)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estilo_texto(num, 20, Color.WHITE, Color.TRANSPARENT, 0.0, "insignia")
	insignia.add_child(num)
	cont.add_child(insignia)

	var teclas := VBoxContainer.new()
	teclas.alignment = BoxContainer.ALIGNMENT_CENTER
	cont.add_child(teclas)

	_lado[jugador] = {"panel": panel, "cont": teclas}


func _construir_cartel(vp: Vector2) -> void:
	var ancho := minf(vp.x * 0.36, 460.0 * _esc)

	_cartel = PanelContainer.new()
	_cartel.anchor_left = 0.5
	_cartel.anchor_right = 0.5
	_cartel.offset_left = -ancho / 2.0
	_cartel.offset_right = ancho / 2.0
	if cartel_abajo:
		_cartel.anchor_top = 1.0
		_cartel.anchor_bottom = 1.0
		_cartel.offset_top = -12 * _esc
		_cartel.offset_bottom = -12 * _esc
		_cartel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		_cartel.offset_top = 10 * _esc
	_cartel.add_theme_stylebox_override("panel", _caja_estilo(PAPEL, 10, 4, AZUL_OSCURO))
	_cartel.visible = false
	add_child(_cartel)

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", int(6 * _esc))
	_cartel.add_child(raiz)
	raiz.add_child(_crear_cinta(AMARILLO))

	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", int(12 * _esc))
	margen.add_theme_constant_override("margin_right", int(12 * _esc))
	margen.add_theme_constant_override("margin_bottom", int(8 * _esc))
	raiz.add_child(margen)

	var cont := VBoxContainer.new()
	cont.add_theme_constant_override("separation", int(6 * _esc))
	margen.add_child(cont)

	var info := HBoxContainer.new()
	info.add_theme_constant_override("separation", int(10 * _esc))
	cont.add_child(info)
	info.add_child(_marco_foto())

	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_theme_constant_override("separation", int(2 * _esc))
	info.add_child(columna)

	_titulo = Label.new()
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_estilo_texto(_titulo, 22, AMARILLO, AZUL_OSCURO, 8, "titulo")
	columna.add_child(_titulo)

	_texto = Label.new()
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(180 * _esc, 0)
	_estilo_texto(_texto, 14, AZUL_OSCURO)
	columna.add_child(_texto)

	_fila_obj = HBoxContainer.new()
	_fila_obj.add_theme_constant_override("separation", int(8 * _esc))
	cont.add_child(_fila_obj)

	_etq_obj = Label.new()
	_estilo_texto(_etq_obj, 14, AZUL_OSCURO)
	_fila_obj.add_child(_etq_obj)

	_barra = ProgressBar.new()
	_barra.show_percentage = false
	_barra.custom_minimum_size = Vector2(100 * _esc, 14 * _esc)
	_barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_barra.add_theme_stylebox_override("background", _caja_estilo(Color.WHITE, 6, 2, AZUL_OSCURO))
	_barra.add_theme_stylebox_override("fill", _caja_estilo(VERDE, 6))
	_fila_obj.add_child(_barra)

	_aviso = Label.new()
	_aviso.text = "¡BIEN!"
	_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_estilo_texto(_aviso, 18, VERDE, AZUL_OSCURO, 6, "aviso")
	_aviso.visible = false
	_fila_obj.add_child(_aviso)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", int(8 * _esc))
	cont.add_child(fila)

	_btn_saltar = _boton_plano("Saltar tutorial")
	_btn_saltar.pressed.connect(_ir_al_menu)
	fila.add_child(_btn_saltar)

	_btn_pasar = _boton_plano("¿Atascado? Pasar paso")
	_btn_pasar.visible = false
	_btn_pasar.pressed.connect(_completar)
	fila.add_child(_btn_pasar)

	_contador = Label.new()
	_contador.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_contador.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_contador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_estilo_texto(_contador, 14, AZUL_OSCURO)
	fila.add_child(_contador)

	_btn_seguir = Button.new()
	_btn_seguir.text = "AL MENÚ"
	_btn_seguir.focus_mode = Control.FOCUS_NONE
	_estilizar_boton(_btn_seguir, Color.WHITE, AZUL_OSCURO)
	_btn_seguir.visible = false
	_btn_seguir.pressed.connect(_ir_al_menu)
	fila.add_child(_btn_seguir)

	_btn_menu = Button.new()
	_btn_menu.text = "SIGUIENTE"
	_btn_menu.focus_mode = Control.FOCUS_NONE
	_estilizar_boton(_btn_menu, AMARILLO, AZUL_OSCURO)
	_btn_menu.visible = false
	_btn_menu.pressed.connect(_ir_a_siguiente)
	fila.add_child(_btn_menu)
