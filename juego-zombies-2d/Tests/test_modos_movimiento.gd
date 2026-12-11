extends Node
## Test de integración real sobre main.tscn para las tareas 10.1 y 10.2 (Hito
## 010): los tres modos de marcha del Player y el ruido que hace cada uno, con el
## InputManager como único puente.
##   - Agachado 90 px/s, caminar 180 px/s y correr 320 px/s (GDD v2 §4).
##   - La intención de correr o agacharse llega por el InputManager: desde el
##     teclado (acciones «run» y «crouch» de project.godot) o desde los botones
##     táctiles de la tarea 10.4, que aquí se simulan con sus set_*.
##   - Prioridad: correr gana a agacharse.
##   - El joystick sigue siendo analógico, y teclado y joystick a la vez no dan
##     más velocidad que la del modo.
##   - Al reaparecer, el Player nuevo obedece la intención que siga pulsada.
##   - Ruido (10.2): agachado 0, caminar 1 y correr 3 mientras se mueve; quieto,
##     0 en cualquier modo. Sale del modo, no de la velocidad: medio joystick
##     suena a caminar. Moverse es la velocidad que queda después de chocar, así
##     que empujar un muro de frente no suena y deslizarse por él sí.
##
## Los infectados se retiran al montar: esta prueba mide la marcha del Player y
## un golpe o una muerte la falsearían. Su conducta la cubre el resto de Tests/.
##
##   godot --headless --fixed-fps 60 res://Tests/test_modos_movimiento.tscn

const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")

## Tabla del GDD v2 §4. Sólo una comprobación está atada a estos números: las
## demás miden contra las velocidades que tenga configuradas el Player, para que
## afinarlas en el teléfono no rompa media prueba.
const GDD_AGACHADO: float = 90.0
const GDD_CAMINAR: float = 180.0
const GDD_CORRER: float = 320.0
## Ruido de cada modo en marcha, misma tabla y mismo criterio.
const GDD_RUIDO_AGACHADO: float = 0.0
const GDD_RUIDO_CAMINAR: float = 1.0
const GDD_RUIDO_CORRER: float = 3.0

## Pasos de física de cada medida: 0,2 s. Corriendo son 64 px, más dos pasos de
## arranque (75 px en total), dentro del círculo de suelo libre. En suelo
## abierto el desplazamiento es exacto, así que no hace falta medir más.
const PASOS_MEDIDA: int = 12
## Radio del círculo de suelo abierto donde se mide. El mapa de pruebas no tiene
## ninguno de 140 px; de 100 sí (el mismo que usa test_combate_grupo).
const RADIO_LIBRE: float = 100.0
## Tolerancia relativa de una velocidad medida.
const TOLERANCIA: float = 0.01

const ACCIONES: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right", &"run", &"crouch"]

var _passed: int = 0
var _failed: int = 0
var _dt: float = 1.0 / 60.0
var _main: Node
var _player: CharacterBody2D
var _centro: Vector2


func _ready() -> void:
	_dt = 1.0 / float(Engine.physics_ticks_per_second)
	print("\n=== TEST INTEGRACION · MODOS DE MOVIMIENTO Y RUIDO (main.tscn real) ===")
	await _montar()
	_caso_configuracion()
	await _caso_teclado()
	await _caso_teclas_reales()
	await _caso_tactil()
	await _caso_joystick_analogico()
	await _caso_quieto()
	await _caso_muro()
	await _caso_reaparicion()
	_soltar_todo()
	print("\n=== RESUMEN INTEGRACION MODOS DE MOVIMIENTO Y RUIDO: %d PASS, %d FAIL ===" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


# --- Montaje y medida -----------------------------------------------------------

## Monta main.tscn, busca un círculo de suelo libre con la malla de los
## infectados y después los retira.
func _montar() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	var infectados: Array[Node] = get_tree().get_nodes_in_group(&"infected")
	while not infectados.all(func(n: Node) -> bool: return n.get("_navigation_started")):
		await get_tree().physics_frame
	_centro = _suelo_abierto(infectados[0] as Node2D, RADIO_LIBRE)
	for inf in infectados:
		inf.queue_free()
	await get_tree().physics_frame
	_player = _main.get_node("World/Player")
	print("  círculo libre de %.0f px en %s" % [RADIO_LIBRE, str(_centro)])
	# Sin suelo libre se mediría contra un muro y todo saldría mal por otra razón.
	_assert("hay un círculo de suelo libre donde medir", _centro != Vector2.ZERO)


## Un punto en suelo abierto: todo el círculo de `radio` px a su alrededor es
## navegable (mismo criterio que test_combate_grupo). La malla está encogida el
## radio del cuerpo, así que el Player tampoco roza ningún muro dentro de él.
func _suelo_abierto(inf: Node2D, radio: float) -> Vector2:
	var mapa: RID = (inf.get_node("NavigationAgent2D") as NavigationAgent2D).get_navigation_map()
	for y in range(100, 900, 32):
		for x in range(100, 1250, 32):
			var centro := Vector2(x, y)
			var libre: bool = NavigationServer2D.map_get_closest_point(mapa, centro).distance_to(centro) < 0.5
			var r: float = 20.0
			while libre and r <= radio:
				for k in 16:
					var p: Vector2 = centro + Vector2.from_angle(k * TAU / 16.0) * r
					if NavigationServer2D.map_get_closest_point(mapa, p).distance_to(p) >= 0.5:
						libre = false
						break
				r += 20.0
			if libre:
				return centro
	push_error("test_modos_movimiento: no hay un círculo libre de %.0f px en el mapa." % radio)
	return Vector2.ZERO


## Pone al Player en el centro libre con la entrada que ya esté aplicada y
## devuelve su velocidad media medida por desplazamiento real, en px/s.
##
## Tras cada await de physics_frame el Player todavía no se ha movido en ese
## paso: N esperas son N pasos de movimiento.
func _medir() -> Vector2:
	_player.global_position = _centro
	_player.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	var p0: Vector2 = _player.global_position
	for i in PASOS_MEDIDA:
		await get_tree().physics_frame
	return (_player.global_position - p0) / (PASOS_MEDIDA * _dt)


## Nombre del modo actual del Player ("CROUCH", "WALK", "RUN"), o "sin modos"
## si el Player todavía no los tiene.
func _modo() -> String:
	if not _player.has_method("move_mode"):
		return "sin modos"
	var modos: Dictionary = _player.get("MoveMode")
	return str(modos.find_key(_player.move_mode()))


## Velocidad configurada en el Player para un modo, o la del GDD si el Player
## aún no la tiene (así la prueba falla midiendo, en vez de romperse).
func _esperada(modo: String) -> float:
	match modo:
		"CROUCH":
			return _configurada("crouch_speed", GDD_AGACHADO)
		"RUN":
			return _configurada("run_speed", GDD_CORRER)
	return _configurada("speed", GDD_CAMINAR)


func _configurada(propiedad: String, respaldo: float) -> float:
	var valor: Variant = _player.get(propiedad)
	return float(valor) if valor is float else respaldo


func _cerca(actual: float, esperada: float) -> bool:
	return absf(actual - esperada) <= esperada * TOLERANCIA


## Ruido configurado en el Player para un modo en marcha, o el del GDD si el
## Player aún no lo tiene.
func _ruido_esperado(modo: String) -> float:
	match modo:
		"CROUCH":
			return _configurada("crouch_noise", GDD_RUIDO_AGACHADO)
		"RUN":
			return _configurada("run_noise", GDD_RUIDO_CORRER)
	return _configurada("walk_noise", GDD_RUIDO_CAMINAR)


## El ruido que el Player dice hacer ahora mismo, o -1 si todavía no lo dice.
func _ruido() -> float:
	return float(_player.noise_level()) if _player.has_method("noise_level") else -1.0


## Si el Player dice que se está moviendo: "sí", "no", o "sin is_moving" si
## todavía no lo dice.
func _se_mueve() -> String:
	if not _player.has_method("is_moving"):
		return "sin is_moving"
	return "sí" if _player.is_moving() else "no"


## Tres comprobaciones por caso: la marcha medida (velocidad y dirección), el
## modo que el Player dice tener y el ruido de ese modo en marcha.
func _comprobar(etiqueta: String, v: Vector2, direccion: Vector2, modo: String) -> void:
	var esperada: float = _esperada(modo)
	var actual: String = _modo()
	var ruido_esperado: float = _ruido_esperado(modo)
	print("  %s: %.1f px/s, dirección %s, modo %s, ruido %.1f" % [etiqueta, v.length(), str(v.normalized().snapped(Vector2(0.001, 0.001))), actual, _ruido()])
	var hacia_donde: bool = v.length() > 0.0 and v.normalized().dot(direccion.normalized()) > 0.999
	_assert("%s · marcha a %.0f px/s" % [etiqueta, esperada], _cerca(v.length(), esperada) and hacia_donde)
	_assert("%s · modo %s" % [etiqueta, modo], actual == modo)
	_assert("%s · ruido %.1f" % [etiqueta, ruido_esperado], _ruido() == ruido_esperado)


# --- Entrada simulada -------------------------------------------------------------

func _pulsar(accion: StringName) -> void:
	if InputMap.has_action(accion):
		Input.action_press(accion)


func _soltar(accion: StringName) -> void:
	if InputMap.has_action(accion):
		Input.action_release(accion)


## Ninguna prueba depende de lo que dejó la anterior: todo suelto antes de cada caso.
func _soltar_todo() -> void:
	for accion in ACCIONES:
		_soltar(accion)
	InputManager.set_joystick_vector(Vector2.ZERO)
	if InputManager.has_method("set_run_intent"):
		InputManager.set_run_intent(false)
	if InputManager.has_method("set_crouch_intent"):
		InputManager.set_crouch_intent(false)


## Una tecla de verdad: el evento recorre el InputMap igual que en el juego.
func _tecla(tecla: Key, pulsada: bool, ctrl: bool = false, shift: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = tecla
	ev.keycode = tecla
	ev.pressed = pulsada
	ev.ctrl_pressed = ctrl
	ev.shift_pressed = shift
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _accion_tiene_tecla(accion: StringName, tecla: Key) -> bool:
	if not InputMap.has_action(accion):
		return false
	for ev in InputMap.action_get_events(accion):
		if ev is InputEventKey and ((ev as InputEventKey).physical_keycode == tecla or (ev as InputEventKey).keycode == tecla):
			return true
	return false


# --- Casos --------------------------------------------------------------------------

func _caso_configuracion() -> void:
	print("\n=== Configuración: acciones, interfaz y velocidades del GDD ===")
	_assert("la acción «run» existe y la dispara Shift", _accion_tiene_tecla(&"run", KEY_SHIFT))
	_assert("la acción «crouch» existe y la dispara Ctrl", _accion_tiene_tecla(&"crouch", KEY_CTRL))
	var interfaz: bool = ["is_run_requested", "is_crouch_requested", "set_run_intent", "set_crouch_intent"].all(
		func(m: String) -> bool: return InputManager.has_method(m))
	_assert("el InputManager entrega la intención de correr y agacharse", interfaz)
	_assert("el Player dice en qué modo está (move_mode)", _player.has_method("move_mode"))
	var agachado: float = _configurada("crouch_speed", -1.0)
	var caminar: float = _configurada("speed", -1.0)
	var correr: float = _configurada("run_speed", -1.0)
	print("  velocidades del Player: agachado %.0f · caminar %.0f · correr %.0f" % [agachado, caminar, correr])
	_assert("las velocidades por defecto son las del GDD (90 · 180 · 320)",
		agachado == GDD_AGACHADO and caminar == GDD_CAMINAR and correr == GDD_CORRER)
	_assert("el Player dice si se mueve y cuánto ruido hace (is_moving, noise_level)",
		_player.has_method("is_moving") and _player.has_method("noise_level"))
	var ruido_agachado: float = _configurada("crouch_noise", -1.0)
	var ruido_caminar: float = _configurada("walk_noise", -1.0)
	var ruido_correr: float = _configurada("run_noise", -1.0)
	print("  ruidos del Player: agachado %.1f · caminar %.1f · correr %.1f" % [ruido_agachado, ruido_caminar, ruido_correr])
	_assert("los ruidos por defecto son los del GDD (0 · 1 · 3)",
		ruido_agachado == GDD_RUIDO_AGACHADO and ruido_caminar == GDD_RUIDO_CAMINAR and ruido_correr == GDD_RUIDO_CORRER)


## Las acciones del teclado, pulsadas por API.
func _caso_teclado() -> void:
	print("\n=== Teclado: los tres modos y la prioridad ===")
	var casos: Array = [
		["sin modificador camina", [], "WALK"],
		["con «crouch» se agacha", [&"crouch"], "CROUCH"],
		["con «run» corre", [&"run"], "RUN"],
		["con «run» y «crouch» a la vez gana correr", [&"run", &"crouch"], "RUN"],
	]
	for caso in casos:
		_soltar_todo()
		_pulsar(&"move_right")
		for accion in caso[1]:
			_pulsar(accion)
		var v: Vector2 = await _medir()
		_comprobar(caso[0], v, Vector2.RIGHT, caso[2])

	# Soltar correr con agacharse todavía pulsado devuelve al agachado.
	_soltar_todo()
	_pulsar(&"move_right")
	_pulsar(&"run")
	_pulsar(&"crouch")
	await _medir()
	_soltar(&"run")
	var tras_soltar: Vector2 = await _medir()
	_comprobar("al soltar «run» con «crouch» pulsado vuelve a agacharse", tras_soltar, Vector2.RIGHT, "CROUCH")

	# En diagonal no se va más rápido que en línea recta.
	_soltar_todo()
	_pulsar(&"move_right")
	_pulsar(&"move_down")
	var diagonal: Vector2 = await _medir()
	_comprobar("en diagonal camina a la misma velocidad que en línea recta", diagonal, Vector2(1.0, 1.0), "WALK")
	_soltar_todo()


## Teclas de verdad por el InputMap, con la trampa de los modificadores: con
## Ctrl apoyado la D llega como «Ctrl+D», y aun así tiene que mover.
func _caso_teclas_reales() -> void:
	print("\n=== Teclas reales: Ctrl + D se agacha, Shift + → corre ===")
	_soltar_todo()
	_tecla(KEY_CTRL, true, true)
	_tecla(KEY_D, true, true)
	var agachado: Vector2 = await _medir()
	_comprobar("Ctrl + D", agachado, Vector2.RIGHT, "CROUCH")
	_tecla(KEY_D, false, true)
	_tecla(KEY_CTRL, false)

	_tecla(KEY_SHIFT, true, false, true)
	_tecla(KEY_RIGHT, true, false, true)
	var corriendo: Vector2 = await _medir()
	_comprobar("Shift + →", corriendo, Vector2.RIGHT, "RUN")
	_tecla(KEY_RIGHT, false, false, true)
	_tecla(KEY_SHIFT, false)

	var suelto: Vector2 = await _medir()
	_assert("al soltar las teclas se para (%.2f px/s)" % suelto.length(), suelto.length() < 0.01)
	_assert("y vuelve a caminar (modo %s)" % _modo(), _modo() == "WALK")
	_soltar_todo()


## Los botones táctiles de la 10.4 empujarán su intención igual que el joystick
## empuja su vector. Aquí se simulan con los set_* del InputManager.
func _caso_tactil() -> void:
	print("\n=== Táctil: joystick con intención de correr o agacharse ===")
	if not InputManager.has_method("set_run_intent") or not InputManager.has_method("set_crouch_intent"):
		_assert("el InputManager acepta la intención táctil (set_run_intent, set_crouch_intent)", false)
		return
	_soltar_todo()
	InputManager.set_joystick_vector(Vector2.RIGHT)
	InputManager.set_run_intent(true)
	var corriendo: Vector2 = await _medir()
	_comprobar("joystick + correr táctil", corriendo, Vector2.RIGHT, "RUN")

	InputManager.set_run_intent(false)
	InputManager.set_crouch_intent(true)
	var agachado: Vector2 = await _medir()
	_comprobar("joystick + agacharse táctil", agachado, Vector2.RIGHT, "CROUCH")

	# Fuentes mezcladas: agacharse por táctil y correr por teclado. Gana correr.
	_pulsar(&"run")
	var mezcla: Vector2 = await _medir()
	_comprobar("agacharse táctil + correr con el teclado", mezcla, Vector2.RIGHT, "RUN")
	_soltar_todo()


func _caso_joystick_analogico() -> void:
	print("\n=== Joystick analógico y fuentes a la vez ===")
	_soltar_todo()
	InputManager.set_joystick_vector(Vector2(0.5, 0.0))
	var medio: Vector2 = await _medir()
	var esperada_medio: float = _esperada("WALK") * 0.5
	print("  medio joystick: %.1f px/s (esperado %.0f), ruido %.1f" % [medio.length(), esperada_medio, _ruido()])
	_assert("medio joystick camina a media velocidad", _cerca(medio.length(), esperada_medio))
	# El ruido sale del modo, no de la velocidad: a 90 px/s, como agachado, pero
	# caminando, suena a caminar (decisión del 2026-12-09).
	_assert("medio joystick suena a caminar, no a agachado", _ruido() == _ruido_esperado("WALK"))

	if InputManager.has_method("set_run_intent"):
		InputManager.set_run_intent(true)
		var medio_corriendo: Vector2 = await _medir()
		var esperada_corriendo: float = _esperada("RUN") * 0.5
		print("  medio joystick corriendo: %.1f px/s (esperado %.0f), ruido %.1f" % [medio_corriendo.length(), esperada_corriendo, _ruido()])
		_assert("medio joystick corriendo va a media velocidad de correr", _cerca(medio_corriendo.length(), esperada_corriendo))
		_assert("medio joystick corriendo suena a correr", _ruido() == _ruido_esperado("RUN"))
		InputManager.set_run_intent(false)

	# Joystick y teclado hacia el mismo lado: no suman más que la velocidad del modo.
	InputManager.set_joystick_vector(Vector2.RIGHT)
	_pulsar(&"move_right")
	var doble: Vector2 = await _medir()
	print("  joystick + teclado a la derecha: %.1f px/s" % doble.length())
	_assert("joystick y teclado a la vez no duplican la velocidad", _cerca(doble.length(), _esperada("WALK")))
	_soltar_todo()


## Sin dirección el modo se conserva, pero en ninguno se hace ruido.
func _caso_quieto() -> void:
	print("\n=== Quieto: el modo se conserva y no hace ruido ===")
	var casos: Array = [
		["sin pulsar nada", [], "WALK"],
		["agachado", [&"crouch"], "CROUCH"],
		["con «run» pulsado", [&"run"], "RUN"],
	]
	for caso in casos:
		_soltar_todo()
		for accion in caso[1]:
			_pulsar(accion)
		var quieto: Vector2 = await _medir()
		print("  %s y sin dirección: %.2f px/s, modo %s, se mueve %s, ruido %.1f" % [caso[0], quieto.length(), _modo(), _se_mueve(), _ruido()])
		_assert("%s y sin dirección no se mueve" % caso[0], quieto.length() < 0.01)
		_assert("%s y sin dirección conserva el modo %s" % [caso[0], caso[2]], _modo() == caso[2])
		_assert("%s y sin dirección no cuenta como moverse" % caso[0], _se_mueve() == "no")
		_assert("%s y sin dirección no hace ruido" % caso[0], _ruido() == 0.0)
	_soltar_todo()


## Moverse es la velocidad que le queda al Player después de chocar, no la que
## pide la entrada: empujar un muro de frente no suena, deslizarse por él sí.
func _caso_muro() -> void:
	print("\n=== Contra un muro: de frente no suena, deslizándose sí ===")
	_soltar_todo()
	await get_tree().physics_frame
	var muro: Array = _muro_lateral()
	_assert("hay un muro a un lado del círculo libre", not muro.is_empty())
	if muro.is_empty():
		return
	var normal: Vector2 = muro[1]
	_player.global_position = (muro[0] as Vector2) + normal * (_player.media_silueta() + 4.0)
	_player.velocity = Vector2.ZERO

	# De frente: empuja perpendicular al muro hasta quedar pegado y mide después.
	InputManager.set_joystick_vector(-normal)
	for i in 20:
		await get_tree().physics_frame
	var antes: Vector2 = _player.global_position
	for i in 10:
		await get_tree().physics_frame
	var avance: float = _player.global_position.distance_to(antes)
	print("  de frente: avanza %.2f px en 10 pasos, se mueve %s, ruido %.1f" % [avance, _se_mueve(), _ruido()])
	_assert("empujando un muro de frente no avanza", avance < 0.5)
	_assert("empujando un muro de frente no cuenta como moverse", _se_mueve() == "no")
	_assert("empujando un muro de frente no hace ruido", _ruido() == 0.0)

	# En diagonal contra el muro se desliza a lo largo de él, hacia donde haya
	# más sitio, y eso sí suena.
	var tangente: Vector2 = normal.orthogonal()
	if _distancia_libre(_player.global_position, -tangente) > _distancia_libre(_player.global_position, tangente):
		tangente = -tangente
	InputManager.set_joystick_vector((tangente - normal).normalized())
	await get_tree().physics_frame
	await get_tree().physics_frame
	antes = _player.global_position
	for i in 6:
		await get_tree().physics_frame
	var deslizamiento: float = _player.global_position.distance_to(antes)
	print("  en diagonal: se desliza %.2f px en 6 pasos, se mueve %s, ruido %.1f" % [deslizamiento, _se_mueve(), _ruido()])
	_assert("en diagonal contra el muro se desliza", deslizamiento > 1.0)
	_assert("deslizándose cuenta como moverse", _se_mueve() == "sí")
	_assert("deslizándose suena a caminar", _ruido() == _ruido_esperado("WALK"))
	_soltar_todo()


## Un muro de normal horizontal junto al círculo libre: un rayo a cada lado
## contra la capa Mundo. Devuelve [punto, normal], o vacío si no hay ninguno.
## Se llama justo después de esperar un paso de física, con el espacio accesible.
func _muro_lateral() -> Array:
	var espacio: PhysicsDirectSpaceState2D = _player.get_world_2d().direct_space_state
	for direccion in [Vector2.LEFT, Vector2.RIGHT]:
		var choque: Dictionary = espacio.intersect_ray(PhysicsRayQueryParameters2D.create(_centro, _centro + direccion * 800.0, 1))
		if not choque.is_empty() and absf((choque["normal"] as Vector2).y) < 0.01:
			return [choque["position"], choque["normal"]]
	return []


## Cuánto suelo libre hay desde un punto en una dirección, hasta 400 px.
func _distancia_libre(desde: Vector2, direccion: Vector2) -> float:
	var espacio: PhysicsDirectSpaceState2D = _player.get_world_2d().direct_space_state
	var choque: Dictionary = espacio.intersect_ray(PhysicsRayQueryParameters2D.create(desde, desde + direccion * 400.0, 1))
	return 400.0 if choque.is_empty() else desde.distance_to(choque["position"])


## El modo no vive en el Player muerto: lo resuelve cada Player a partir de lo
## que pide el InputManager, así que el reaparecido corre si «run» sigue pulsado.
func _caso_reaparicion() -> void:
	print("\n=== Reaparición: el Player nuevo obedece la intención que sigue pulsada ===")
	_soltar_todo()
	_pulsar(&"move_right")
	_pulsar(&"run")
	var world: Node = _main.get_node("World")
	var viejo: Node = _player
	# Que muera corriendo, haciendo ruido, para que el silencio al morir signifique algo.
	_player.global_position = _centro
	for i in 3:
		await get_tree().physics_frame
	var ruido_vivo: float = _ruido()
	viejo.get_node("HealthComponent").take_damage(1000000.0)
	var ruido_muerto: float = float(viejo.noise_level()) if viejo.has_method("noise_level") else -1.0
	print("  corriendo antes de morir: ruido %.1f · justo al morir: ruido %.1f" % [ruido_vivo, ruido_muerto])
	_assert("al morir deja de hacer ruido", ruido_vivo == _ruido_esperado("RUN") and ruido_muerto == 0.0)
	var espera: int = 0
	while (world.get_node_or_null("Player") == null or world.get_node("Player") == viejo) and espera < 120:
		await get_tree().physics_frame
		espera += 1
	var nuevo: Node = world.get_node_or_null("Player")
	_assert("reaparece un Player nuevo", nuevo != null and nuevo != viejo)
	if nuevo == null or nuevo == viejo:
		return
	_player = nuevo
	var v: Vector2 = await _medir()
	_comprobar("Player reaparecido con «run» pulsado", v, Vector2.RIGHT, "RUN")
	_soltar_todo()
