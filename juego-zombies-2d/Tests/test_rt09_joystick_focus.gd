extends Node
## Test de integración real sobre main.tscn para RT-09.
## El joystick virtual debe soltarse solo cuando la aplicación pierde el foco
## o se pausa con un dedo todavía apoyado; de lo contrario InputManager
## conserva el último vector y el personaje camina solo.
##
## Se ejecuta como escena principal (con Autoloads activos):
##   godot --headless res://Tests/test_rt09_joystick_focus.tscn

const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")

## Toque a 60 px a la derecha del centro de la base: dentro del área (200×200)
## y muy por encima de la zona muerta (0.15).
const DESPLAZAMIENTO_TOQUE: Vector2 = Vector2(60.0, 0.0)
const INDICE_DEDO: int = 0

var _passed: int = 0
var _failed: int = 0
var _joystick: Control


func _ready() -> void:
	await _run_all()
	print("\n=== RESUMEN INTEGRACION RT-09: %d PASS, %d FAIL ===" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


func _run_all() -> void:
	print("\n=== TEST INTEGRACION RT-09 (main.tscn real) ===\n")

	# REF-01 (auditoría 2026-12-08): la raíz de la prueba en ALWAYS y main en
	# PAUSABLE explícito. Si main heredase ALWAYS, la pausa no le afectaría y la
	# prueba de pausa daría verde con el fallo presente.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var main := MAIN_SCENE.instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame

	_joystick = main.get_node_or_null("VirtualJostick/Jostick") as Control
	_assert("main.tscn contiene VirtualJostick/Jostick", _joystick != null)
	if _joystick == null:
		return

	# Caso de control: el foco de entrada NO suelta el joystick.
	await _test_notificacion_no_suelta("APPLICATION_FOCUS_IN", NOTIFICATION_APPLICATION_FOCUS_IN)

	# Las tres formas de perder el dedo sin recibir el evento de soltar.
	await _test_notificacion_suelta("APPLICATION_FOCUS_OUT", NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _test_notificacion_suelta("APPLICATION_PAUSED", NOTIFICATION_APPLICATION_PAUSED)
	await _test_notificacion_suelta("WM_WINDOW_FOCUS_OUT", NOTIFICATION_WM_WINDOW_FOCUS_OUT)

	await _test_soltar_tardio_es_inofensivo()

	# RT-21 (auditoría 2026-12-08): pausa del árbol, ocultación y salida del árbol.
	await _test_pausa_del_arbol()
	await _test_ocultar(main)
	await _test_salir_del_arbol(main)


## Apoya un dedo dentro de la base y comprueba que InputManager recibe el vector.
func _pulsar() -> bool:
	var base: TextureRect = _joystick.get("base_rect")
	var posicion: Vector2 = base.get_global_rect().get_center() + DESPLAZAMIENTO_TOQUE
	_enviar_toque(true, posicion)
	await get_tree().process_frame
	return _joystick.is_active() and InputManager.get_move_direction() != Vector2.ZERO


func _enviar_toque(pulsado: bool, posicion: Vector2) -> void:
	var toque := InputEventScreenTouch.new()
	toque.index = INDICE_DEDO
	toque.pressed = pulsado
	toque.position = posicion
	# En coordenadas del viewport (in_local_coords = true): la posición viene del
	# rect del joystick, que ya está en ese espacio. Con el estiramiento activo
	# (RT-10), pasarla como píxeles de ventana la escalaría fuera de la base.
	get_viewport().push_input(toque, true)


func _test_notificacion_suelta(nombre: String, notificacion: int) -> void:
	var pulsado: bool = await _pulsar()
	_assert("[%s] con el dedo apoyado InputManager recibe un vector" % nombre, pulsado)

	_joystick.notification(notificacion)
	await get_tree().process_frame

	_assert(
		"[%s] el joystick se suelta solo (is_active == false)" % nombre,
		not _joystick.is_active()
	)
	_assert(
		"[%s] InputManager vuelve a Vector2.ZERO (era %s)" % [nombre, str(InputManager.get_move_direction())],
		InputManager.get_move_direction() == Vector2.ZERO
	)

	# Deja el estado limpio para el siguiente caso aunque el anterior fallase.
	_enviar_toque(false, Vector2.ZERO)
	await get_tree().process_frame


func _test_notificacion_no_suelta(nombre: String, notificacion: int) -> void:
	var pulsado: bool = await _pulsar()
	_assert("[%s] con el dedo apoyado InputManager recibe un vector" % nombre, pulsado)

	_joystick.notification(notificacion)
	await get_tree().process_frame

	_assert(
		"[%s] NO suelta el joystick: el vector se conserva" % nombre,
		_joystick.is_active() and InputManager.get_move_direction() != Vector2.ZERO
	)

	_enviar_toque(false, Vector2.ZERO)
	await get_tree().process_frame


## Tras soltarse por pérdida de foco, el evento de soltar que llegue después
## no debe romper nada, y un toque nuevo debe volver a funcionar.
func _test_soltar_tardio_es_inofensivo() -> void:
	var pulsado: bool = await _pulsar()
	_joystick.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await get_tree().process_frame

	_enviar_toque(false, Vector2.ZERO)
	await get_tree().process_frame
	_assert(
		"soltar tardío tras perder el foco deja el joystick inactivo y en ZERO",
		pulsado and not _joystick.is_active() and InputManager.get_move_direction() == Vector2.ZERO
	)

	var repulsado: bool = await _pulsar()
	_assert("un toque nuevo tras perder el foco vuelve a mover", repulsado)
	_enviar_toque(false, Vector2.ZERO)
	await get_tree().process_frame


## RT-21: con el árbol en pausa el Control no recibe el evento de soltar. Al
## pausarse tiene que soltarse solo, y al reanudar el personaje no camina.
func _test_pausa_del_arbol() -> void:
	var pulsado: bool = await _pulsar()
	get_tree().paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	var en_pausa: Vector2 = InputManager.get_move_direction()
	get_tree().paused = false
	await get_tree().process_frame
	_assert(
		"[RT-21 pausa] con el dedo apoyado, pausar suelta el joystick (vector %s)" % str(en_pausa),
		pulsado and en_pausa == Vector2.ZERO and not _joystick.is_active()
	)
	# Un dedo nuevo arrastrando lejos de la base no debe «secuestrar» el joystick.
	var arrastre := InputEventScreenDrag.new()
	arrastre.index = INDICE_DEDO
	arrastre.position = Vector2(1100, 300)
	get_viewport().push_input(arrastre, true)
	await get_tree().process_frame
	_assert(
		"[RT-21 pausa] tras reanudar, un arrastre lejos de la base no mueve (vector %s)" % str(InputManager.get_move_direction()),
		not _joystick.is_active() and InputManager.get_move_direction() == Vector2.ZERO
	)
	_enviar_toque(false, Vector2.ZERO)
	await get_tree().process_frame


## RT-21: ocultar el HUD (una cinemática) con el dedo apoyado lo suelta, y
## mientras está oculto no responde a los toques.
func _test_ocultar(main: Node) -> void:
	var capa: CanvasLayer = main.get_node("VirtualJostick")
	var pulsado: bool = await _pulsar()
	capa.visible = false
	await get_tree().process_frame
	_assert(
		"[RT-21 ocultar] ocultar el joystick con el dedo apoyado lo suelta (vector %s)" % str(InputManager.get_move_direction()),
		pulsado and not _joystick.is_active() and InputManager.get_move_direction() == Vector2.ZERO
	)
	var oculto_responde: bool = await _pulsar()
	_assert("[RT-21 ocultar] oculto, un toque sobre la base no lo activa", not oculto_responde)
	_enviar_toque(false, Vector2.ZERO)
	capa.visible = true
	await get_tree().process_frame
	var visible_responde: bool = await _pulsar()
	_assert("[RT-21 ocultar] al volver a mostrarse responde de nuevo", visible_responde)
	_enviar_toque(false, Vector2.ZERO)
	await get_tree().process_frame


## RT-21: liberar la escena (game over, reinicio o cambio de zona) con el dedo
## apoyado deja InputManager limpio: el Player de la escena nueva no camina solo.
func _test_salir_del_arbol(main: Node) -> void:
	var pulsado: bool = await _pulsar()
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	var tras_liberar: Vector2 = InputManager.get_move_direction()
	var nueva := MAIN_SCENE.instantiate()
	add_child(nueva)
	await get_tree().physics_frame
	var player: Node2D = nueva.get_node("World/Player")
	var inicio: Vector2 = player.global_position
	for f in 30:
		await get_tree().physics_frame
	var recorrido: float = player.global_position.distance_to(inicio)
	_assert(
		"[RT-21 escena] liberar la escena con el dedo apoyado deja el vector a cero (%s)" % str(tras_liberar),
		pulsado and tras_liberar == Vector2.ZERO
	)
	_assert("[RT-21 escena] el Player de la escena nueva no camina solo (%.1f px en 30 fotogramas)" % recorrido, recorrido < 1.0)
	nueva.queue_free()
	await get_tree().process_frame

