extends Node
# tutorial.gd — Tutorial interactivo de InThePolice (Godot 4.x)
# Funciona con cualquier tipo de nodo raíz (Node, Control o CanvasLayer).
#
# Flujo: pantalla negra -> carta policial con un MINI MAPA en vivo donde los jugadores
# (J1 y J2) se mueven y hacen las acciones de verdad. Cada misión se completa
# jugando; al terminarla se habilita "Siguiente".
#
# Todo el mini mapa se dibuja por código (no necesita escenas ni sprites extra).

signal tutorial_terminado

# Logo del juego (opcional: si no existe, se muestra el nombre en texto)
@export_file("*.png") var ruta_logo := "res://assets/tutorial/logo_inthepolice.png"
# Imagen del policía (recuadro de foto de la carta)
@export_file("*.png") var ruta_policia := "res://assets/tutorial/policia.png"
# Fuente del juego (.ttf / .otf). Opcional.
@export_file("*.ttf", "*.otf") var ruta_fuente := "res://assets/fonts/fuente_juego.ttf"
# Escena a cargar al terminar. Déjalo VACÍO si el tutorial se muestra encima del juego.
@export_file("*.tscn") var siguiente_escena := ""
# Detiene el tiempo del juego mientras el tutorial está abierto
@export var pausar_juego := true

# Colores tomados del logo
const AZUL := Color("1e88e5")
const AZUL_OSCURO := Color("0d2a5c")
const AMARILLO := Color("f5b700")
const AMARILLO_OSCURO := Color("c98f00")
const PAPEL := Color("fbf8ee")
const VERDE := Color("2eb85c")
const ROJO := Color("d62839")
const NEGRO_CINTA := Color("151515")

# Tamaño lógico del mini mapa (se escala solo al tamaño disponible)
const AR := Vector2(800, 360)

# Acciones del Mapa de entrada por jugador: [Jugador 1, Jugador 2]
const CONTROLES := {
	"izq": ["move_left1", "move_left2"],
	"der": ["move_right1", "move_right2"],
	"arr": ["move_up1", "move_up2"],
	"aba": ["move_down1", "move_down2"],
	"correr": ["correr", "correr2"],
	"inter": ["interactuar1", "interactuar2"],
	"fuerza": ["fuerza", "fuerza2"],
}

const NOMBRES_TECLA := {
	"Left": "←", "Right": "→", "Up": "↑", "Down": "↓",
	"Kp Add": "+", "Kp Enter": "Enter (num)", "Space": "Espacio",
}

# Filas de la tabla de teclas: [etiqueta, acciones J1, acciones J2]
const T_MOVER := ["Mover", ["move_up1", "move_left1", "move_down1", "move_right1"], ["move_up2", "move_left2", "move_down2", "move_right2"]]
const T_CORRER := ["Correr", ["correr"], ["correr2"]]
const T_EMPUJAR := ["Empujar", ["fuerza"], ["fuerza2"]]
const T_INTERACTUAR := ["Interactuar", ["interactuar1"], ["interactuar2"]]

# ====== EDITA AQUÍ EL CONTENIDO ======
# "id" decide qué escenario se arma en el mini mapa.
# "objetivos": lo que hay que lograr (etiqueta + cuántas veces). Sin objetivos = paso libre.
const PASOS := [
	{
		"id": "bienvenida",
		"titulo": "¡BIENVENIDO, AGENTE!",
		"texto": "Este es tu campo de entrenamiento. Muévete por la calle para calentar y pulsa SIGUIENTE cuando estés listo.",
		"teclas": [T_MOVER, T_CORRER, T_EMPUJAR, T_INTERACTUAR],
		"objetivos": []
	},
	{
		"id": "mover",
		"titulo": "MOVIMIENTO",
		"texto": "Camina hasta cada marca amarilla. Mantén la tecla de correr para ir más rápido.",
		"teclas": [T_MOVER, T_CORRER],
		"objetivos": [
			{"etiqueta": "Marcas", "veces": 3},
			{"etiqueta": "Correr", "veces": 1},
		]
	},
	{
		"id": "empujar",
		"titulo": "EMPUJAR",
		"texto": "Acércate a la caja y usa la Fuerza para empujarla hasta la zona amarilla.",
		"teclas": [T_EMPUJAR],
		"objetivos": [
			{"etiqueta": "Caja en la zona", "veces": 1},
		]
	},
	{
		"id": "agarrar",
		"titulo": "AGARRAR CIUDADANOS",
		"texto": "Pulsa Interactuar junto a un ciudadano para agarrarlo, llévalo a la zona verde y suéltalo con Interactuar.",
		"teclas": [T_INTERACTUAR],
		"objetivos": [
			{"etiqueta": "Ciudadanos a salvo", "veces": 2},
		]
	},
	{
		"id": "conflictos",
		"titulo": "RESOLVER CONFLICTOS",
		"texto": "Dos ciudadanos discuten. Acércate y mantén Interactuar hasta que se calmen.",
		"teclas": [T_INTERACTUAR],
		"objetivos": [
			{"etiqueta": "Conflictos resueltos", "veces": 2},
		]
	},
	{
		"id": "defender",
		"titulo": "DEFENDER CIUDADANOS",
		"texto": "¡Un agresor va por el ciudadano! Ponte en su camino y usa la Fuerza para apartarlo. Si lo alcanza 3 veces, se reinicia.",
		"teclas": [T_EMPUJAR],
		"objetivos": [
			{"etiqueta": "Agresor repelido", "veces": 3},
		]
	},
	{
		"id": "fin",
		"titulo": "¡LISTO PARA PATRULLAR!",
		"texto": "Entrenamiento completado. La ciudad te necesita, agente.",
		"teclas": [],
		"objetivos": []
	},
]
# =====================================

var _raiz: Control
var _fondo: ColorRect
var _carta: Control
var _contenido: VBoxContainer
var _titulo: Label
var _texto: Label
var _rejilla: GridContainer
var _chips: HBoxContainer
var _aviso: Label
var _arena: Control
var _contador: Label
var _btn_siguiente: Button
var _btn_saltar: Button
var _fuente: Font = null
var _estados: Array[Label] = []
var _progreso: Array[int] = []
var _paso_completo := false
var _paso_id := ""
var _pagina := 0
var _esc := 1.0
var _listo := false
var _t := 0.0

# --- Estado del mini mapa ---
var _jug: Array = []
var _marcas: Array = []
var _marca_i := 0
var _caja := {}
var _zona := Rect2()
var _ciud: Array = []
var _conf: Array = []
var _agr := {}
var _vidas := 3


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # sigue funcionando con el juego en pausa
	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	_raiz = Control.new()
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_raiz)

	if ResourceLoader.exists(ruta_fuente):
		_fuente = load(ruta_fuente)

	if pausar_juego:
		get_tree().paused = true

	var vp := get_viewport().get_visible_rect().size
	var alto := vp.y * 0.92
	var ancho := minf(alto * 1.75, vp.x * 0.96)
	_esc = alto / 640.0

	_crear_jugadores()
	_construir_fondo()
	_construir_carta(ancho, alto)
	_mostrar_pagina(0, false)
	_animar_entrada()


func _tw() -> Tween:
	return create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)


# ---------- Entrada (acciones de un solo toque) ----------

func _input(event: InputEvent) -> void:
	if not _listo:
		return
	for p in 2:
		var af := _acc(p, "fuerza")
		if InputMap.has_action(af) and event.is_action_pressed(af):
			_usar_fuerza(p)
		var ai := _acc(p, "inter")
		if InputMap.has_action(ai) and event.is_action_pressed(ai):
			_interactuar(p)


func _process(delta: float) -> void:
	if _listo and _arena:
		_procesar(delta)


func _acc(p: int, clave: String) -> String:
	return CONTROLES[clave][p]


func _tiene_movimiento(p: int) -> bool:
	for k in ["izq", "der", "arr", "aba"]:
		if not InputMap.has_action(_acc(p, k)):
			return false
	return true


# ---------- Lógica del mini mapa ----------

func _crear_jugadores() -> void:
	_jug = [
		{"pos": Vector2(330, 180), "dir": Vector2.RIGHT, "color": AZUL, "estrella": AMARILLO,
			"nombre": "J1", "agarrado": -1, "onda": 0.0, "corre_t": 0.0},
		{"pos": Vector2(470, 180), "dir": Vector2.LEFT, "color": AMARILLO, "estrella": AZUL_OSCURO,
			"nombre": "J2", "agarrado": -1, "onda": 0.0, "corre_t": 0.0},
	]


func _nuevo_ciud(pos: Vector2, piel: Color) -> Dictionary:
	return {"pos": pos, "vel": Vector2.ZERO, "piel": piel, "por": -1, "salvo": false}


func _preparar_mundo(id: String) -> void:
	_paso_id = id
	_marcas.clear()
	_marca_i = 0
	_caja = {}
	_zona = Rect2()
	_ciud.clear()
	_conf.clear()
	_agr = {}
	_vidas = 3
	for j in _jug:
		j["agarrado"] = -1
		j["corre_t"] = 0.0
	match id:
		"mover":
			_marcas = [Vector2(120, 80), Vector2(680, 90), Vector2(400, 290)]
		"empujar":
			_caja = {"pos": Vector2(230, 180), "vel": Vector2.ZERO}
			_zona = Rect2(630, 120, 130, 120)
		"agarrar":
			_zona = Rect2(630, 110, 140, 140)
			_ciud = [_nuevo_ciud(Vector2(200, 90), Color("f1c27d")),
				_nuevo_ciud(Vector2(230, 280), Color("c68642"))]
		"conflictos":
			_conf = [{"pos": Vector2(230, 100), "prog": 0.0, "ok": false},
				{"pos": Vector2(560, 260), "prog": 0.0, "ok": false}]
		"defender":
			_ciud = [_nuevo_ciud(Vector2(400, 180), Color("f1c27d"))]
			_agr = {"pos": Vector2(50, 50), "vel": Vector2.ZERO, "stun": 1.5,
				"empujes": 0, "activo": true, "huye": false}


func _limitar(v: Vector2, m := 20.0) -> Vector2:
	return Vector2(clampf(v.x, m, AR.x - m), clampf(v.y, m, AR.y - m))


func _procesar(delta: float) -> void:
	_t += delta
	for p in _jug.size():
		_mover_jugador(p, delta)
	match _paso_id:
		"mover": _proc_mover()
		"empujar": _proc_empujar(delta)
		"agarrar": _proc_ciud(delta)
		"conflictos": _proc_conf(delta)
		"defender":
			_proc_ciud(delta)
			_proc_agresor(delta)
	_arena.queue_redraw()


func _mover_jugador(p: int, delta: float) -> void:
	var j: Dictionary = _jug[p]
	var dir := Vector2.ZERO
	if _tiene_movimiento(p):
		dir = Input.get_vector(_acc(p, "izq"), _acc(p, "der"), _acc(p, "arr"), _acc(p, "aba"))
	var ac := _acc(p, "correr")
	var corre := InputMap.has_action(ac) and Input.is_action_pressed(ac)
	var vel := 320.0 if corre else 190.0
	j["pos"] = _limitar(j["pos"] + dir * vel * delta)
	j["onda"] = maxf(0.0, float(j["onda"]) - delta)
	if dir.length() > 0.1:
		j["dir"] = dir.normalized()
		if corre:
			j["corre_t"] = float(j["corre_t"]) + delta
			if _paso_id == "mover" and float(j["corre_t"]) >= 1.0:
				_sumar(1)


func _sumar(i: int) -> void:
	if i >= _progreso.size():
		return
	var necesarias := int(PASOS[_pagina]["objetivos"][i]["veces"])
	if _progreso[i] >= necesarias:
		return
	_progreso[i] += 1
	_actualizar_estados()


# Mover
func _proc_mover() -> void:
	if _marca_i >= _marcas.size():
		return
	for j in _jug:
		if (j["pos"] as Vector2).distance_to(_marcas[_marca_i]) < 34.0:
			_marca_i += 1
			_sumar(0)
			break


# Empujar
func _proc_empujar(delta: float) -> void:
	if _caja.is_empty():
		return
	var pos: Vector2 = _caja["pos"]
	var vel: Vector2 = _caja["vel"]
	pos += vel * delta
	vel = vel.move_toward(Vector2.ZERO, 380.0 * delta)
	if pos.x < 22.0 or pos.x > AR.x - 22.0:
		vel.x *= -0.4
	if pos.y < 22.0 or pos.y > AR.y - 22.0:
		vel.y *= -0.4
	pos = _limitar(pos, 22.0)
	for j in _jug:
		var d: Vector2 = pos - j["pos"]
		if d.length() < 40.0 and d.length() > 0.01:
			pos = (j["pos"] as Vector2) + d.normalized() * 40.0
	_caja["pos"] = _limitar(pos, 22.0)
	_caja["vel"] = vel
	if _zona.has_point(_caja["pos"]):
		_sumar(0)


# Ciudadanos (agarrar / defender)
func _proc_ciud(delta: float) -> void:
	for c in _ciud:
		if c["salvo"]:
			continue
		if int(c["por"]) >= 0:
			var j: Dictionary = _jug[int(c["por"])]
			c["pos"] = _limitar((j["pos"] as Vector2) + (j["dir"] as Vector2) * 30.0)
		else:
			c["pos"] = _limitar((c["pos"] as Vector2) + (c["vel"] as Vector2) * delta)
			c["vel"] = (c["vel"] as Vector2).move_toward(Vector2.ZERO, 500.0 * delta)


# Conflictos
func _proc_conf(delta: float) -> void:
	for cf in _conf:
		if cf["ok"]:
			continue
		var sosteniendo := false
		for p in 2:
			var ai := _acc(p, "inter")
			if InputMap.has_action(ai) and Input.is_action_pressed(ai) \
					and (_jug[p]["pos"] as Vector2).distance_to(cf["pos"]) < 64.0:
				sosteniendo = true
		var prog := float(cf["prog"]) + (delta / 1.6 if sosteniendo else -delta * 0.6)
		cf["prog"] = clampf(prog, 0.0, 1.0)
		if cf["prog"] >= 1.0:
			cf["ok"] = true
			_sumar(0)


# Agresor
func _proc_agresor(delta: float) -> void:
	if _agr.is_empty() or not _agr["activo"] or _ciud.is_empty():
		return
	var pos: Vector2 = _agr["pos"]
	var vel: Vector2 = _agr["vel"]
	if _agr["huye"]:
		pos += vel.normalized() * 420.0 * delta
		_agr["pos"] = pos
		if pos.x < -40 or pos.x > AR.x + 40 or pos.y < -40 or pos.y > AR.y + 40:
			_agr["activo"] = false
		return
	var cit: Vector2 = _ciud[0]["pos"]
	if float(_agr["stun"]) > 0.0:
		_agr["stun"] = float(_agr["stun"]) - delta
		pos += vel * delta
		vel = vel.move_toward(Vector2.ZERO, 500.0 * delta)
	else:
		pos += (cit - pos).normalized() * 90.0 * delta
	# los jugadores bloquean el paso
	for j in _jug:
		var d: Vector2 = pos - j["pos"]
		if d.length() < 42.0 and d.length() > 0.01:
			pos = (j["pos"] as Vector2) + d.normalized() * 42.0
	pos = _limitar(pos, 22.0)
	_agr["pos"] = pos
	_agr["vel"] = vel
	# golpea al ciudadano
	if float(_agr["stun"]) <= 0.0 and pos.distance_to(cit) < 32.0:
		_vidas -= 1
		_agr["pos"] = Vector2(50, 50)
		_agr["vel"] = Vector2.ZERO
		_agr["stun"] = 1.5
		if _vidas <= 0:
			_vidas = 3
			_agr["empujes"] = 0
			_progreso[0] = 0
			_actualizar_estados()


func _usar_fuerza(p: int) -> void:
	var j: Dictionary = _jug[p]
	j["onda"] = 0.35
	var jp: Vector2 = j["pos"]
	if not _caja.is_empty():
		var d: Vector2 = (_caja["pos"] as Vector2) - jp
		if d.length() < 115.0:
			_caja["vel"] = (_caja["vel"] as Vector2) + d.normalized() * 640.0
	for c in _ciud:
		if c["salvo"] or int(c["por"]) >= 0:
			continue
		var dc: Vector2 = (c["pos"] as Vector2) - jp
		if dc.length() < 100.0:
			c["vel"] = (c["vel"] as Vector2) + dc.normalized() * 360.0
	if not _agr.is_empty() and _agr["activo"] and not _agr["huye"]:
		var da: Vector2 = (_agr["pos"] as Vector2) - jp
		if da.length() < 115.0:
			_agr["vel"] = da.normalized() * 650.0
			_agr["stun"] = 1.0
			_agr["empujes"] = int(_agr["empujes"]) + 1
			_sumar(0)
			if int(_agr["empujes"]) >= 3:
				_agr["huye"] = true


func _interactuar(p: int) -> void:
	if _paso_id != "agarrar":
		return
	var j: Dictionary = _jug[p]
	if int(j["agarrado"]) >= 0:
		var c: Dictionary = _ciud[int(j["agarrado"])]
		c["por"] = -1
		c["vel"] = Vector2.ZERO
		j["agarrado"] = -1
		if _zona.has_point(c["pos"]):
			c["salvo"] = true
			_sumar(0)
		return
	var mejor := -1
	var mejor_d := 58.0
	for i in _ciud.size():
		var c: Dictionary = _ciud[i]
		if c["salvo"] or int(c["por"]) >= 0:
			continue
		var d := (c["pos"] as Vector2).distance_to(j["pos"])
		if d < mejor_d:
			mejor_d = d
			mejor = i
	if mejor >= 0:
		_ciud[mejor]["por"] = p
		j["agarrado"] = mejor


# ---------- Dibujo del mini mapa ----------

func _txt(c: Control, texto: String, pos: Vector2, tam: int, color: Color) -> void:
	var f: Font = _fuente if _fuente else ThemeDB.fallback_font
	c.draw_string_outline(f, pos - Vector2(120, 0), texto, HORIZONTAL_ALIGNMENT_CENTER, 240, tam, 6, AZUL_OSCURO)
	c.draw_string(f, pos - Vector2(120, 0), texto, HORIZONTAL_ALIGNMENT_CENTER, 240, tam, color)


func _estrella(c: Control, ctr: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI / 2.0 + i * PI / 5.0
		var rad := r if i % 2 == 0 else r * 0.45
		pts.append(ctr + Vector2(cos(ang), sin(ang)) * rad)
	c.draw_colored_polygon(pts, color)


func _check(c: Control, ctr: Vector2, s: float, color: Color) -> void:
	c.draw_polyline(PackedVector2Array([ctr + Vector2(-s, 0), ctr + Vector2(-s * 0.3, s * 0.7),
		ctr + Vector2(s, -s * 0.7)]), color, 5.0)


func _dib_ciud(c: Control, pos: Vector2, piel: Color, cuerpo: Color) -> void:
	c.draw_circle(pos + Vector2(0, 9), 12.0, cuerpo)
	c.draw_arc(pos + Vector2(0, 9), 12.0, 0, TAU, 20, Color.BLACK, 2.0)
	c.draw_circle(pos + Vector2(0, -7), 10.0, piel)
	c.draw_arc(pos + Vector2(0, -7), 10.0, 0, TAU, 20, Color.BLACK, 2.0)
	c.draw_circle(pos + Vector2(-3.5, -8), 1.6, Color.BLACK)
	c.draw_circle(pos + Vector2(3.5, -8), 1.6, Color.BLACK)


func _dibujar(c: Control) -> void:
	var k := minf(c.size.x / AR.x, c.size.y / AR.y)
	var off := (c.size - AR * k) / 2.0
	c.draw_set_transform(off, 0.0, Vector2(k, k))

	# Calle
	c.draw_rect(Rect2(Vector2.ZERO, AR), Color("56626f"))
	for x in range(20, 800, 80):
		c.draw_rect(Rect2(x, 176, 40, 8), Color("e8e0b8"))
	c.draw_rect(Rect2(0, 0, AR.x, 14), Color("9aa5ad"))
	c.draw_rect(Rect2(0, AR.y - 14, AR.x, 14), Color("9aa5ad"))

	var pulso := 0.5 + 0.5 * sin(_t * 4.0)

	# Zonas
	if _zona.size != Vector2.ZERO:
		var col := VERDE if _paso_id == "agarrar" else AMARILLO
		c.draw_rect(_zona, Color(col, 0.22 + 0.15 * pulso))
		c.draw_rect(_zona, col, false, 4.0)
		_txt(c, "ZONA SEGURA" if _paso_id == "agarrar" else "META", _zona.get_center() + Vector2(0, 8), 22, col)

	# Marca de movimiento
	if _marca_i < _marcas.size():
		var m: Vector2 = _marcas[_marca_i]
		var r := 26.0 + 5.0 * pulso
		c.draw_circle(m, r, Color(AMARILLO, 0.3))
		c.draw_arc(m, r, 0, TAU, 40, AMARILLO, 5.0)
		_estrella(c, m, 13.0, AMARILLO)

	# Caja
	if not _caja.is_empty():
		var cp: Vector2 = _caja["pos"]
		var rc := Rect2(cp - Vector2(19, 19), Vector2(38, 38))
		c.draw_rect(rc, Color("b07a3f"))
		c.draw_rect(rc, Color("5a3a14"), false, 3.0)
		c.draw_line(rc.position, rc.end, Color("5a3a14"), 3.0)
		c.draw_line(rc.position + Vector2(38, 0), rc.position + Vector2(0, 38), Color("5a3a14"), 3.0)

	# Conflictos
	for cf in _conf:
		var p: Vector2 = cf["pos"]
		if cf["ok"]:
			_dib_ciud(c, p + Vector2(-22, 0), Color("f1c27d"), AZUL)
			_dib_ciud(c, p + Vector2(22, 0), Color("c68642"), AZUL)
			_check(c, p + Vector2(0, -40), 10.0, VERDE)
		else:
			var tem := sin(_t * 32.0) * 2.0
			_dib_ciud(c, p + Vector2(-22 + tem, 0), Color("f1c27d"), ROJO)
			_dib_ciud(c, p + Vector2(22 - tem, 0), Color("c68642"), Color("e07a1f"))
			c.draw_polyline(PackedVector2Array([p + Vector2(-5, -34), p + Vector2(3, -22),
				p + Vector2(-3, -22), p + Vector2(5, -8)]), AMARILLO, 5.0)
			c.draw_arc(p + Vector2(0, -4), 48.0, 0, TAU, 40, Color(1, 1, 1, 0.25), 5.0)
			if float(cf["prog"]) > 0.0:
				c.draw_arc(p + Vector2(0, -4), 48.0, -PI / 2.0, -PI / 2.0 + TAU * float(cf["prog"]), 40, VERDE, 7.0)

	# Ciudadanos
	for ci in _ciud:
		var cp2: Vector2 = ci["pos"]
		var cuerpo := Color("8fb3d9")
		if ci["salvo"]:
			cuerpo = VERDE
		_dib_ciud(c, cp2 - Vector2(0, 6 if int(ci["por"]) >= 0 else 0), ci["piel"], cuerpo)
		if ci["salvo"]:
			_check(c, cp2 + Vector2(0, -32), 9.0, VERDE)
		if _paso_id == "defender":
			for i in 3:
				c.draw_circle(cp2 + Vector2((i - 1) * 14, -32), 5.0, ROJO if i < _vidas else Color("999999"))

	# Agresor
	if not _agr.is_empty() and _agr["activo"]:
		var ap: Vector2 = _agr["pos"]
		c.draw_circle(ap, 21.0, Color("b3202a"))
		c.draw_arc(ap, 21.0, 0, TAU, 24, Color.BLACK, 3.0)
		c.draw_line(ap + Vector2(-11, -9), ap + Vector2(-3, -4), Color.BLACK, 3.0)
		c.draw_line(ap + Vector2(11, -9), ap + Vector2(3, -4), Color.BLACK, 3.0)
		c.draw_circle(ap + Vector2(-6, -1), 2.2, Color.WHITE)
		c.draw_circle(ap + Vector2(6, -1), 2.2, Color.WHITE)
		c.draw_line(ap + Vector2(-7, 9), ap + Vector2(7, 9), Color.BLACK, 3.0)
		if float(_agr["stun"]) > 0.0 and not _agr["huye"]:
			_estrella(c, ap + Vector2(0, -32), 8.0, AMARILLO)

	# Jugadores
	for j in _jug:
		var pp: Vector2 = j["pos"]
		var onda := float(j["onda"])
		if onda > 0.0:
			var prog := 1.0 - onda / 0.35
			c.draw_arc(pp, 22.0 + 95.0 * prog, 0, TAU, 40, Color(1, 1, 1, 1.0 - prog), 6.0)
		c.draw_circle(pp + Vector2(0, 4), 19.0, Color(0, 0, 0, 0.25))
		c.draw_circle(pp, 18.0, j["color"])
		c.draw_arc(pp, 18.0, 0, TAU, 28, AZUL_OSCURO, 3.5)
		_estrella(c, pp, 9.0, j["estrella"])
		c.draw_circle(pp + (j["dir"] as Vector2) * 19.0, 5.0, Color("f1c27d"))
		_txt(c, j["nombre"], pp + Vector2(0, -26), 18, Color.WHITE)

	# Borde del mapa
	c.draw_rect(Rect2(Vector2.ZERO, AR), AZUL_OSCURO, false, 6.0)


# ---------- Utilidades de estilo ----------

func _caja_estilo(color: Color, radio: float, borde := 0.0, color_borde := Color.BLACK) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radio * _esc))
	if borde > 0.0:
		sb.border_color = color_borde
		sb.set_border_width_all(int(borde * _esc))
	return sb


func _estilo_texto(l: Control, tam: float, color: Color, color_borde := Color.TRANSPARENT, borde := 0.0) -> void:
	if _fuente:
		l.add_theme_font_override("font", _fuente)
	l.add_theme_font_size_override("font_size", int(tam * _esc))
	l.add_theme_color_override("font_color", color)
	if borde > 0.0:
		l.add_theme_color_override("font_outline_color", color_borde)
		l.add_theme_constant_override("outline_size", int(borde * _esc))


func _nombre_tecla(accion: String) -> String:
	if not InputMap.has_action(accion):
		return "—"
	for ev in InputMap.action_get_events(accion):
		if ev is InputEventKey:
			var k: Key = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
			var n := OS.get_keycode_string(k)
			return NOMBRES_TECLA.get(n, n)
	return "—"


func _nombres_teclas(acciones: Array) -> String:
	var partes: Array[String] = []
	for a in acciones:
		partes.append(_nombre_tecla(a))
	return " ".join(partes)


func _crear_cinta() -> Control:
	var c := Control.new()
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var h := c.size.y
		c.draw_rect(Rect2(Vector2.ZERO, c.size), AMARILLO)
		var paso := h * 1.4
		var x := -h
		while x < c.size.x:
			c.draw_colored_polygon(PackedVector2Array([
				Vector2(x, h), Vector2(x + paso * 0.5, h),
				Vector2(x + paso * 0.5 + h, 0), Vector2(x + h, 0)]), NEGRO_CINTA)
			x += paso
	)
	return c


# ---------- Construcción de la interfaz ----------

func _construir_fondo() -> void:
	_fondo = ColorRect.new()
	_fondo.color = Color.BLACK
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	_fondo.modulate.a = 0.0
	_raiz.add_child(_fondo)


func _construir_carta(ancho: float, alto: float) -> void:
	_carta = Control.new()
	_carta.anchor_left = 0.5
	_carta.anchor_right = 0.5
	_carta.anchor_top = 0.5
	_carta.anchor_bottom = 0.5
	_carta.offset_left = -ancho / 2.0
	_carta.offset_right = ancho / 2.0
	_carta.offset_top = -alto / 2.0
	_carta.offset_bottom = alto / 2.0
	_carta.pivot_offset = Vector2(ancho, alto) / 2.0
	_carta.modulate.a = 0.0
	_carta.scale = Vector2(0.85, 0.85)
	_raiz.add_child(_carta)

	var marco := Panel.new()
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marco.add_theme_stylebox_override("panel", _caja_estilo(AZUL, 20, 5, AZUL_OSCURO))
	_carta.add_child(marco)

	var papel := Panel.new()
	papel.anchor_left = 0.02
	papel.anchor_right = 0.98
	papel.anchor_top = 0.04
	papel.anchor_bottom = 0.97
	papel.clip_contents = true
	papel.add_theme_stylebox_override("panel", _caja_estilo(PAPEL, 8, 3, AZUL_OSCURO))
	_carta.add_child(papel)

	var cinta_arriba := _crear_cinta()
	cinta_arriba.anchor_right = 1.0
	cinta_arriba.offset_bottom = 12 * _esc
	papel.add_child(cinta_arriba)
	var cinta_abajo := _crear_cinta()
	cinta_abajo.anchor_right = 1.0
	cinta_abajo.anchor_top = 1.0
	cinta_abajo.anchor_bottom = 1.0
	cinta_abajo.offset_top = -12 * _esc
	papel.add_child(cinta_abajo)

	var margen := MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", int(18 * _esc))
	margen.add_theme_constant_override("margin_right", int(18 * _esc))
	margen.add_theme_constant_override("margin_top", int(22 * _esc))
	margen.add_theme_constant_override("margin_bottom", int(20 * _esc))
	papel.add_child(margen)

	_contenido = VBoxContainer.new()
	_contenido.add_theme_constant_override("separation", int(8 * _esc))
	margen.add_child(_contenido)

	# Fila de información: foto | título y texto | tabla de teclas
	var info := HBoxContainer.new()
	info.add_theme_constant_override("separation", int(14 * _esc))
	_contenido.add_child(info)

	info.add_child(_marco_foto())

	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_theme_constant_override("separation", int(4 * _esc))
	info.add_child(columna)

	if ResourceLoader.exists(ruta_logo):
		var logo := TextureRect.new()
		logo.texture = load(ruta_logo)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		logo.custom_minimum_size = Vector2(0, 34 * _esc)
		columna.add_child(logo)

	_titulo = Label.new()
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_estilo_texto(_titulo, 28, AMARILLO, AZUL_OSCURO, 9)
	columna.add_child(_titulo)

	_texto = Label.new()
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(240 * _esc, 0)
	_estilo_texto(_texto, 16, AZUL_OSCURO)
	columna.add_child(_texto)

	_rejilla = GridContainer.new()
	_rejilla.columns = 3
	_rejilla.add_theme_constant_override("h_separation", int(6 * _esc))
	_rejilla.add_theme_constant_override("v_separation", int(4 * _esc))
	info.add_child(_rejilla)

	# Fila de objetivos
	var fila_obj := HBoxContainer.new()
	fila_obj.add_theme_constant_override("separation", int(10 * _esc))
	fila_obj.custom_minimum_size = Vector2(0, 38 * _esc)
	_contenido.add_child(fila_obj)

	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", int(8 * _esc))
	_chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_obj.add_child(_chips)

	_aviso = Label.new()
	_aviso.text = "¡MISIÓN CUMPLIDA!"
	_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_estilo_texto(_aviso, 22, VERDE, AZUL_OSCURO, 7)
	_aviso.visible = false
	fila_obj.add_child(_aviso)

	# Mini mapa
	_arena = Control.new()
	_arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arena.custom_minimum_size = Vector2(0, 200 * _esc)
	_arena.clip_contents = true
	_arena.draw.connect(func(): _dibujar(_arena))
	_contenido.add_child(_arena)

	# Botones (sin foco para que Enter / Espacio no los activen mientras se juega)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", int(8 * _esc))
	_contenido.add_child(fila)

	_btn_saltar = Button.new()
	_btn_saltar.text = "Saltar"
	_btn_saltar.flat = true
	_btn_saltar.focus_mode = Control.FOCUS_NONE
	_estilo_texto(_btn_saltar, 15, AZUL)
	_btn_saltar.add_theme_color_override("font_hover_color", AZUL_OSCURO)
	_btn_saltar.pressed.connect(_terminar)
	fila.add_child(_btn_saltar)

	_contador = Label.new()
	_contador.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contador.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_contador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_estilo_texto(_contador, 17, AZUL_OSCURO)
	fila.add_child(_contador)

	_btn_siguiente = Button.new()
	_btn_siguiente.focus_mode = Control.FOCUS_NONE
	_estilizar_boton(_btn_siguiente, AMARILLO, AZUL_OSCURO)
	_btn_siguiente.pressed.connect(_on_siguiente)
	fila.add_child(_btn_siguiente)


func _marco_foto() -> Control:
	var marco := PanelContainer.new()
	marco.custom_minimum_size = Vector2(104 * _esc, 104 * _esc)
	marco.add_theme_stylebox_override("panel", _caja_estilo(Color("dcecfb"), 8, 4, AZUL_OSCURO))
	var m := MarginContainer.new()
	for lado in ["left", "top", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + lado, int(4 * _esc))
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
	_estilo_texto(btn, 20, color_texto)
	btn.add_theme_color_override("font_hover_color", color_texto)
	btn.add_theme_color_override("font_pressed_color", color_texto)
	btn.add_theme_color_override("font_disabled_color", Color("8a8a8a"))
	for estado in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = base
		match estado:
			"hover", "focus": sb.bg_color = base.lightened(0.15)
			"pressed": sb.bg_color = base.darkened(0.15)
			"disabled": sb.bg_color = Color("c9c9c9")
		sb.border_color = AZUL_OSCURO
		sb.set_border_width_all(int(3 * _esc))
		sb.border_width_bottom = int(6 * _esc)
		sb.set_corner_radius_all(int(10 * _esc))
		sb.content_margin_left = 22 * _esc
		sb.content_margin_right = 22 * _esc
		sb.content_margin_top = 6 * _esc
		sb.content_margin_bottom = 6 * _esc
		btn.add_theme_stylebox_override(estado, sb)


func _tecla(t: String) -> Control:
	var p := PanelContainer.new()
	var sb := _caja_estilo(Color.WHITE, 6, 2, AZUL_OSCURO)
	sb.border_width_bottom = int(4 * _esc)
	sb.set_content_margin_all(3 * _esc)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estilo_texto(l, 14, AZUL_OSCURO)
	p.add_child(l)
	return p


func _etiqueta(t: String, encabezado := false) -> Label:
	var l := Label.new()
	l.text = t
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if encabezado else HORIZONTAL_ALIGNMENT_LEFT
	_estilo_texto(l, 12 if encabezado else 15, AZUL if encabezado else AZUL_OSCURO)
	return l


func _chip(texto: String) -> Label:
	var pc := PanelContainer.new()
	var sb := _caja_estilo(Color.WHITE, 10, 3, AZUL_OSCURO)
	sb.content_margin_left = 12 * _esc
	sb.content_margin_right = 12 * _esc
	sb.content_margin_top = 3 * _esc
	sb.content_margin_bottom = 3 * _esc
	pc.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = texto
	_estilo_texto(l, 17, AZUL_OSCURO)
	pc.add_child(l)
	_chips.add_child(pc)
	return l


# ---------- Páginas ----------

func _mostrar_pagina(i: int, animar: bool) -> void:
	_pagina = clampi(i, 0, PASOS.size() - 1)
	var p: Dictionary = PASOS[_pagina]
	_titulo.text = p["titulo"]
	_texto.text = p["texto"]

	# Tabla de teclas
	for h in _rejilla.get_children():
		_rejilla.remove_child(h)
		h.queue_free()
	var teclas: Array = p["teclas"]
	_rejilla.visible = not teclas.is_empty()
	if not teclas.is_empty():
		for c in ["ACCIÓN", "JUGADOR 1", "JUGADOR 2"]:
			_rejilla.add_child(_etiqueta(c, true))
		for f in teclas:
			_rejilla.add_child(_etiqueta(f[0]))
			_rejilla.add_child(_tecla(_nombres_teclas(f[1])))
			_rejilla.add_child(_tecla(_nombres_teclas(f[2])))

	# Objetivos
	for h in _chips.get_children():
		_chips.remove_child(h)
		h.queue_free()
	_estados.clear()
	_progreso.clear()
	for obj in p["objetivos"]:
		_estados.append(_chip(obj["etiqueta"]))
		_progreso.append(0)

	_contador.text = "%d / %d" % [_pagina + 1, PASOS.size()]
	var es_ultima := _pagina == PASOS.size() - 1
	_btn_siguiente.text = "¡A JUGAR!" if es_ultima else "SIGUIENTE"
	_btn_saltar.visible = not es_ultima
	_aviso.visible = false
	_paso_completo = false

	_preparar_mundo(p["id"])
	_actualizar_estados()

	if animar:
		_contenido.modulate.a = 0.0
		_tw().tween_property(_contenido, "modulate:a", 1.0, 0.2)


func _actualizar_estados() -> void:
	var objetivos: Array = PASOS[_pagina]["objetivos"]
	var todo := true
	for i in objetivos.size():
		var necesarias := int(objetivos[i]["veces"])
		var hechas := mini(_progreso[i], necesarias)
		var etiqueta: String = objetivos[i]["etiqueta"]
		if hechas >= necesarias:
			_estados[i].text = "✔ " + etiqueta
			_estados[i].add_theme_color_override("font_color", VERDE)
		else:
			_estados[i].text = etiqueta if necesarias == 1 else "%s  %d/%d" % [etiqueta, hechas, necesarias]
			_estados[i].add_theme_color_override("font_color", AZUL_OSCURO)
			todo = false

	var estaba_completo := _paso_completo
	_paso_completo = todo
	_btn_siguiente.disabled = not todo
	_aviso.visible = todo and not objetivos.is_empty()
	if todo and not estaba_completo and not objetivos.is_empty():
		_aviso.modulate.a = 0.0
		_tw().tween_property(_aviso, "modulate:a", 1.0, 0.25)


func _on_siguiente() -> void:
	if not _paso_completo:
		return
	if _pagina < PASOS.size() - 1:
		_mostrar_pagina(_pagina + 1, true)
	else:
		_terminar()


# ---------- Animaciones ----------

func _animar_entrada() -> void:
	var t := _tw()
	t.tween_property(_fondo, "modulate:a", 1.0, 0.8)
	t.tween_interval(0.2)
	t.tween_callback(func():
		var t2 := _tw().set_parallel()
		t2.tween_property(_carta, "modulate:a", 1.0, 0.4)
		t2.tween_property(_carta, "scale", Vector2.ONE, 0.5) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_listo = true
	)


func _terminar() -> void:
	_listo = false
	if pausar_juego:
		get_tree().paused = false
	tutorial_terminado.emit()

	if siguiente_escena != "":
		get_tree().change_scene_to_file(siguiente_escena)
		return

	var t := _tw().set_parallel()
	t.tween_property(_carta, "modulate:a", 0.0, 0.2)
	t.tween_property(_fondo, "modulate:a", 0.0, 0.25)
	t.chain().tween_callback(queue_free)
