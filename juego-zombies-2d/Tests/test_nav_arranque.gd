extends Node
## Test de integración real sobre main.tscn: arranque de la navegación.
## En Godot 4.6 la malla horneada entra en el mapa de forma asíncrona, así que
## el mapa puede sincronizarse una vez (iteración 1) todavía vacío. Si un
## infectado arranca la navegación en ese momento, `map_get_closest_point()`
## le devuelve (0, 0) y lo toma como destino de su primer merodeo.
##
## Comprueba que el primer destino de merodeo de cada infectado está sobre la
## malla y a su alcance (`wander_radius`), nunca en (0, 0).
##
##   godot --headless --fixed-fps 60 res://Tests/test_nav_arranque.tscn
##   godot --headless --fixed-fps 60 res://Tests/test_nav_arranque.tscn -- --semilla=7

const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")
const SEMILLA: int = 20261203
## Fotogramas que se observa el arranque. Sobra: la malla entra en el 2.º o 3.º.
const FOTOGRAMAS: int = 120
## Holgura sobre `wander_radius`: el punto navegable más cercano al tanteo puede
## quedar algo más lejos que el propio tanteo si éste cayó dentro de un muro.
const HOLGURA_ALCANCE: float = 64.0

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var semilla: int = _semilla()
	print("Semilla: %d" % semilla)
	seed(semilla)
	# RT-34 (auditoría 2026-12-08): tres cargas seguidas de main.tscn, como un
	# game over o un reinicio. Al recargar, el mapa conserva un instante la
	# región de la carga anterior.
	var main: Node = await _run("carga 1")
	for carga in [2, 3]:
		main.queue_free()
		await get_tree().process_frame
		main = await _run("carga %d (recarga)" % carga)
	main.queue_free()
	await get_tree().process_frame
	await _sin_malla()
	print("\n=== RESUMEN INTEGRACION NAV-ARRANQUE: %d PASS, %d FAIL ===" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _semilla() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--semilla="):
			return int(arg.get_slice("=", 1))
	return SEMILLA


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


func _run(etiqueta: String) -> Node:
	print("\n=== TEST NAV-ARRANQUE (main.tscn real) · %s ===\n" % etiqueta)
	var main := MAIN_SCENE.instantiate()
	add_child(main)

	var infectados: Array[Node] = main.get_node("World").get_children().filter(
		func(n: Node) -> bool: return n.is_in_group(&"infected")
	)
	_assert("main.tscn crea infectados (%d)" % infectados.size(), not infectados.is_empty())
	if infectados.is_empty():
		return main

	var mapa: RID = (infectados[0].get_node("NavigationAgent2D") as NavigationAgent2D).get_navigation_map()
	var primer_destino: Dictionary = {}   # infectado -> destino de merodeo
	var desde: Dictionary = {}            # infectado -> dónde estaba al elegirlo
	var fotograma_arranque: Dictionary = {}

	for f in FOTOGRAMAS:
		await get_tree().physics_frame
		var iteracion: int = NavigationServer2D.map_get_iteration_id(mapa)
		var malla_en_mapa: bool = iteracion != 0 and NavigationServer2D.map_get_closest_point_owner(
			mapa, (infectados[0] as Node2D).global_position
		).is_valid()
		if f < 8:
			print("  f%02d iteración=%d malla en el mapa=%s arrancados=%d" % [
				f + 1, iteracion, str(malla_en_mapa),
				infectados.filter(func(n: Node) -> bool: return n.get("_navigation_started")).size()
			])
		for inf in infectados:
			if inf.get("_navigation_started") and not fotograma_arranque.has(inf):
				fotograma_arranque[inf] = f + 1
			if inf.get("_tiene_merodeo") and not primer_destino.has(inf):
				primer_destino[inf] = inf.get("_destino_merodeo")
				desde[inf] = (inf as Node2D).global_position

	for inf in infectados:
		var nombre: String = "%s · %s (%s)" % [etiqueta, inf.name, inf.get("profile").resource_path.get_file()]
		_assert("[%s] elige un primer destino de merodeo" % nombre, primer_destino.has(inf))
		if not primer_destino.has(inf):
			continue
		var destino: Vector2 = primer_destino[inf]
		var origen: Vector2 = desde[inf]
		var sobre_malla: Vector2 = NavigationServer2D.map_get_closest_point(mapa, destino)
		var alcance: float = float(inf.get("wander_radius")) + HOLGURA_ALCANCE
		print("  %s arranca en f%d · primer destino %s a %.0f px (alcance %.0f)" % [
			nombre, fotograma_arranque.get(inf, -1), str(destino.round()), origen.distance_to(destino), alcance
		])
		_assert("[%s] el primer destino no es (0, 0)" % nombre, not destino.is_zero_approx())
		_assert(
			"[%s] el primer destino está sobre la malla (a %.1f px de ella)" % [nombre, sobre_malla.distance_to(destino)],
			sobre_malla.distance_to(destino) < 1.0
		)
		_assert(
			"[%s] el primer destino está a su alcance (%.0f px ≤ %.0f px)" % [nombre, origen.distance_to(destino), alcance],
			origen.distance_to(destino) <= alcance
		)
	return main


## RT-40: sin nodo Navigation (un mapa sin malla, o un horneado fallido) los
## infectados no pueden arrancar, pero tienen que avisar en vez de quedarse
## como estatuas en silencio.
func _sin_malla() -> void:
	print("=== TEST NAV-ARRANQUE · mapa sin malla de navegación ===")
	var main := MAIN_SCENE.instantiate()
	main.get_node("World/Navigation").free()
	add_child(main)
	var infectados: Array[Node] = main.get_node("World").get_children().filter(
		func(n: Node) -> bool: return n.is_in_group(&"infected")
	)
	for f in 180:
		await get_tree().physics_frame
	var avisados: int = infectados.filter(func(n: Node) -> bool: return n.get("_aviso_sin_malla_dado") == true).size()
	var arrancados: int = infectados.filter(func(n: Node) -> bool: return n.get("_navigation_started")).size()
	print("  infectados %d · arrancados %d · con aviso «sin malla» %d" % [infectados.size(), arrancados, avisados])
	_assert("[RT-40] sin malla, todos avisan en vez de esperar en silencio (%d de %d)" % [avisados, infectados.size()], avisados == infectados.size() and infectados.size() > 0)
	main.queue_free()
	await get_tree().process_frame
