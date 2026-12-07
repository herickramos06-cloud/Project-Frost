extends Node
## Test de integración real sobre main.tscn (decisión 3-B del 2026-12-06, y RT-05
## para Alteración): cuando Alteración llega a investigar el sitio donde te vio y
## no estás, lo olvida y deambula nervioso hasta calmarse. No se queda plantado
## mirando a un punto fijo.
##
## Se prueba con el sitio a 40, 90 y 128 px (128 es su alcance de visión). A 40
## px ya está dentro de la tolerancia de llegada del agente (60 px): sin el
## arreglo ni siquiera caminaba y se quedaba los 4 s de calma clavado.
##
##   godot --headless --fixed-fps 60 res://Tests/test_alteracion_investiga.tscn

const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")
const DISTANCIAS: Array[float] = [40.0, 90.0, 128.0]
## Margen de unos fotogramas sobre la parada más larga que decide la conducta.
const MARGEN_PARADA: float = 0.1

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var semilla: int = 20261206
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--semilla="):
			semilla = int(arg.get_slice("=", 1))
	print("Semilla: %d" % semilla)
	seed(semilla)
	for d in DISTANCIAS:
		await _medir(d)
	print("\n=== RESUMEN INTEGRACION ALTERACION-INVESTIGA: %d PASS, %d FAIL ===" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


## Un punto sobre la malla a `distancia` exacta. Prueba ocho rumbos.
func _punto_navegable(inf: Node2D, mapa: RID, distancia: float) -> Vector2:
	for k in 8:
		var tanteo: Vector2 = inf.global_position + Vector2.from_angle(k * TAU / 8.0) * distancia
		var punto: Vector2 = NavigationServer2D.map_get_closest_point(mapa, tanteo)
		if punto.distance_to(tanteo) < 1.0:
			return punto
	return Vector2.ZERO


func _medir(distancia: float) -> void:
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().physics_frame
	# Nadie a quien ver: se mide la investigación pura.
	for p in get_tree().get_nodes_in_group(&"player"):
		p.remove_from_group(&"player")
	var infectados: Array[Node] = get_tree().get_nodes_in_group(&"infected")
	var inf: CharacterBody2D = infectados[0]
	for otro in infectados:
		if otro != inf:
			otro.queue_free()
	var perfil: InfectedProfile = load("res://Resources/Infected/perfil_alteracion.tres")
	inf.set_profile(perfil)
	while not inf.get("_navigation_started"):
		await get_tree().physics_frame

	var mapa: RID = (inf.get_node("NavigationAgent2D") as NavigationAgent2D).get_navigation_map()
	var memoria: Vector2 = _punto_navegable(inf, mapa, distancia)
	print("\n=== Alteración investiga un sitio a %.0f px %s ===" % [distancia, str(memoria.round())])
	_assert("[%.0f px] el sitio está sobre la malla" % distancia, not memoria.is_zero_approx())

	# Te acaba de perder: agitación al máximo, Alerta con memoria.
	inf.set("_ultima_posicion_conocida", memoria)
	inf.set("_tiene_memoria", true)
	inf.agitacion = 1.0
	inf.cambiar_estado(inf.Estado.ALERTA)

	var dt: float = 1.0 / float(Engine.physics_ticks_per_second)
	var t: float = 0.0
	var t_olvido: float = -1.0
	var parado: float = 0.0
	var max_parado: float = 0.0
	var recorrido_tras_olvidar: float = 0.0
	var anda_tras_olvidar: bool = false
	var pos_previa: Vector2 = inf.global_position
	while inf.estado_actual() == inf.Estado.ALERTA and t < 10.0:
		await get_tree().physics_frame
		t += dt
		if t_olvido < 0.0 and not inf.tiene_memoria():
			t_olvido = t
		if t_olvido >= 0.0:
			recorrido_tras_olvidar += inf.global_position.distance_to(pos_previa)
			if not Vector2(inf.get("_rumbo")).is_zero_approx():
				anda_tras_olvidar = true
		pos_previa = inf.global_position
		if Vector2(inf.get("_rumbo")).is_zero_approx():
			parado += dt
			max_parado = maxf(max_parado, parado)
		else:
			parado = 0.0

	# Lo más que puede estar parado por decisión: si el sitio ya está dentro de la
	# tolerancia de llegada, espera hasta un `repath_interval` a que el agente
	# reciba el destino y confirme que ha llegado; después, una pausa nerviosa
	# (pausa · 0,5 · 1,2) y otro `repath_interval` hasta recibir la ruta nueva.
	var parada_nerviosa: float = (
		inf.repath_interval + perfil.wander_pause * 0.5 * 1.2 + inf.repath_interval + MARGEN_PARADA
	)
	print("  Alerta %.2f s · olvida el sitio a los %.2f s · recorre %.0f px después · parada más larga %.2f s" % [
		t, t_olvido, recorrido_tras_olvidar, max_parado
	])
	_assert("[%.0f px] al llegar a investigar, olvida el sitio" % distancia, t_olvido >= 0.0)
	_assert(
		"[%.0f px] no se queda plantado: ninguna parada supera la pausa nerviosa (%.2f s ≤ %.2f s)" % [distancia, max_parado, parada_nerviosa],
		max_parado <= parada_nerviosa
	)
	_assert(
		"[%.0f px] después de olvidarlo vuelve a echar a andar (%.0f px recorridos)" % [distancia, recorrido_tras_olvidar],
		anda_tras_olvidar
	)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
