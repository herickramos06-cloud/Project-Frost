extends Node
## Test de integración real sobre main.tscn para RT-10.
## Con el modo de estiramiento `canvas_items` + `expand`, la altura visible debe
## ser siempre la de diseño (720) y el ancho crecer con la pantalla; el joystick
## debe seguir anclado abajo a la izquierda, con su tamaño de diseño y
## respondiendo a un toque dentro de su área.
##
## Se ejecuta como escena principal, forzando la resolución del teléfono:
##   godot --headless --resolution 2400x1080 res://Tests/test_rt10_stretch.tscn
##   godot --headless --resolution 1600x720  res://Tests/test_rt10_stretch.tscn

const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")
const ALTO_DISENYO: float = 720.0
const ANCHO_DISENYO: float = 1280.0
const MARGEN_JOYSTICK: float = 64.0
const LADO_JOYSTICK: float = 200.0

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	await _run_all()
	print("\n=== RESUMEN INTEGRACION RT-10: %d PASS, %d FAIL ===" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


func _run_all() -> void:
	var ventana := get_window()
	print("\n=== TEST INTEGRACION RT-10 (main.tscn real) — ventana %s ===\n" % str(ventana.size))

	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame

	var visible: Rect2 = get_viewport().get_visible_rect()
	print("  ventana=%s  visible=%s  modo=%d  aspecto=%d" % [
		str(ventana.size), str(visible.size), ventana.content_scale_mode, ventana.content_scale_aspect
	])

	_assert(
		"stretch mode = canvas_items",
		ventana.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	)
	_assert(
		"stretch aspect = expand",
		ventana.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_EXPAND
	)
	_assert(
		"alto visible = %d (es %.1f)" % [int(ALTO_DISENYO), visible.size.y],
		is_equal_approx(visible.size.y, ALTO_DISENYO)
	)
	_assert(
		"ancho visible >= %d (es %.1f)" % [int(ANCHO_DISENYO), visible.size.x],
		visible.size.x >= ANCHO_DISENYO - 0.5
	)
	var ancho_esperado: float = ALTO_DISENYO * float(ventana.size.x) / float(ventana.size.y)
	_assert(
		"ancho visible sigue la proporción de la pantalla (esperado %.1f, es %.1f)" % [ancho_esperado, visible.size.x],
		absf(visible.size.x - ancho_esperado) < 1.0
	)

	var joystick := main.get_node_or_null("VirtualJostick/Jostick") as Control
	_assert("main.tscn contiene VirtualJostick/Jostick", joystick != null)
	if joystick == null:
		return

	var base: TextureRect = joystick.get("base_rect")
	var rect: Rect2 = base.get_global_rect()
	print("  joystick base global rect = %s" % str(rect))
	_assert(
		"joystick mide %dx%d en unidades de diseño (es %s)" % [int(LADO_JOYSTICK), int(LADO_JOYSTICK), str(rect.size)],
		rect.size.is_equal_approx(Vector2(LADO_JOYSTICK, LADO_JOYSTICK))
	)
	_assert(
		"joystick anclado a la izquierda a %d px (es %.1f)" % [int(MARGEN_JOYSTICK), rect.position.x],
		is_equal_approx(rect.position.x, MARGEN_JOYSTICK)
	)
	_assert(
		"joystick anclado abajo a %d px del borde visible (borde inferior %.1f)" % [int(MARGEN_JOYSTICK), rect.end.y],
		is_equal_approx(rect.end.y, visible.size.y - MARGEN_JOYSTICK)
	)

	# Un toque dentro de la base, en coordenadas del viewport, debe activar el joystick.
	var toque := InputEventScreenTouch.new()
	toque.index = 0
	toque.pressed = true
	toque.position = rect.get_center() + Vector2(60.0, 0.0)
	get_viewport().push_input(toque, true)
	await get_tree().process_frame
	_assert(
		"un toque dentro de la base activa el joystick y mueve (vector %s)" % str(InputManager.get_move_direction()),
		joystick.is_active() and InputManager.get_move_direction() != Vector2.ZERO
	)
	var suelta := InputEventScreenTouch.new()
	suelta.index = 0
	suelta.pressed = false
	get_viewport().push_input(suelta, true)
	await get_tree().process_frame
