extends Node
## Test de integración real sobre main.tscn para RT-10.
## Con el modo de estiramiento `canvas_items` + `expand`, el área visible nunca
## baja de la de diseño (1280×720) y crece por el lado que sobre: en pantallas
## alargadas (16:9 o más) el alto es 720 y crece el ancho; en pantallas más
## cuadradas (4:3, tabletas) el ancho es 1280 y crece el alto. El joystick debe
## seguir anclado abajo a la izquierda, con su tamaño de diseño y respondiendo a
## un toque dentro de su área.
##
## Se ejecuta CON VENTANA (sin --headless), forzando la resolución del teléfono:
##   godot --resolution 2400x1080 res://Tests/test_rt10_stretch.tscn
##   godot --resolution 1600x720  res://Tests/test_rt10_stretch.tscn
## En headless la ventana mide siempre 64×64 e ignora --resolution: las
## comprobaciones de tamaño no significan nada y se saltan con un aviso (RT-30).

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
	if DisplayServer.get_name() == "headless":
		print("  AVISO: en headless la ventana es de 64×64; se saltan las comprobaciones de tamaño. Ejecutar con ventana.")
	else:
		# RT-30: el criterio depende del aspecto. Alargada: alto 720 y crece el
		# ancho. Más cuadrada que 16:9: ancho 1280 y crece el alto.
		var aspecto: float = float(ventana.size.x) / float(ventana.size.y)
		var alargada: bool = aspecto >= ANCHO_DISENYO / ALTO_DISENYO - 0.001
		var esperado := Vector2(ALTO_DISENYO * aspecto, ALTO_DISENYO) if alargada else Vector2(ANCHO_DISENYO, ANCHO_DISENYO / aspecto)
		print("  aspecto %.3f (%s) · visible esperado %s" % [aspecto, "alargada" if alargada else "más cuadrada que 16:9", str(esperado.round())])
		_assert(
			"el área visible nunca baja de la de diseño (es %s)" % str(visible.size),
			visible.size.x >= ANCHO_DISENYO - 0.5 and visible.size.y >= ALTO_DISENYO - 0.5
		)
		_assert(
			"el área visible sigue la proporción de la pantalla (esperado %s, es %s)" % [str(esperado.round()), str(visible.size)],
			absf(visible.size.x - esperado.x) < 1.0 and absf(visible.size.y - esperado.y) < 1.0
		)

	var joystick := main.get_node_or_null("VirtualJostick/Jostick") as Control
	_assert("main.tscn contiene VirtualJostick/Jostick", joystick != null)
	if joystick == null:
		return

	var base: TextureRect = joystick.get("base_rect")
	var rect: Rect2 = base.get_global_rect()

	# RT-37: la base carga su imagen como dependencia propia (con uid), no desde
	# la caché .godot/imported; si la imagen desaparece, el editor lo dice.
	var deps: PackedStringArray = ResourceLoader.get_dependencies("res://Scenes/UI/virtual_jostick.tscn")
	_assert(
		"[RT-37] la base del joystick declara su imagen como dependencia",
		Array(deps).any(func(d: String) -> bool: return d.contains("circulo_negro_base_placeholder.jpeg"))
	)
	_assert(
		"[RT-37] la base del joystick tiene textura visible (%s)" % (str(base.texture.get_size()) if base.texture else "null"),
		base.texture != null and base.texture.get_size() != Vector2.ZERO
	)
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
