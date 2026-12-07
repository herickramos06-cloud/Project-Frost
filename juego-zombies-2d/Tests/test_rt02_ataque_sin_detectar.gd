extends Node
## Test de integración real sobre main.tscn para RT-02 (decisión 2-B del
## 2026-12-06): sólo golpea el infectado que te ha notado, es decir, el que está
## en Alerta o más. Detectarte ya lo pone en Alerta o Persecución en el mismo
## fotograma, así que «haberte detectado» queda incluido.
##
## El caso que lo destapó: Alteración sólo detecta en redondo a 48 px, pero su
## ataque alcanza a 54 (28 de área + 26 del cuerpo del Player). Un Player quieto
## a 51 px de su espalda está dentro del ataque y fuera de su detección.
##
##   godot --headless --fixed-fps 60 res://Tests/test_rt02_ataque_sin_detectar.tscn

const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")
## Entre el alcance corto de Alteración (48) y el del ataque (54).
const DISTANCIA_ESPALDA: float = 51.0
const OBSERVACION: float = 3.0

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	seed(20261206)
	await _caso_alteracion()
	await _caso_hostilidad()
	print("\n=== RESUMEN INTEGRACION RT-02: %d PASS, %d FAIL ===" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


## Monta main.tscn con un solo infectado del perfil pedido. Devuelve [main, infectado, player].
func _montar(perfil: String) -> Array:
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	var infectados: Array[Node] = get_tree().get_nodes_in_group(&"infected")
	while not infectados.all(func(n: Node) -> bool: return n.get("_navigation_started")):
		await get_tree().physics_frame
	var inf: CharacterBody2D = infectados[0]
	for otro in infectados:
		if otro != inf:
			otro.queue_free()
	inf.set_profile(load("res://Resources/Infected/perfil_%s.tres" % perfil))
	var player: Node2D = main.get_node("World/Player")
	return [main, inf, player]


## Un punto en suelo abierto: todo lo que hay a `radio` px a su alrededor es
## navegable. Ahí el Player puesto a la espalda del infectado nunca cae dentro de
## un muro (el motor lo sacaría empujándolo hacia el infectado y éste lo vería).
func _suelo_abierto(inf: Node2D, radio: float) -> Vector2:
	var mapa: RID = (inf.get_node("NavigationAgent2D") as NavigationAgent2D).get_navigation_map()
	for y in range(100, 700, 32):
		for x in range(100, 1250, 32):
			var centro := Vector2(x, y)
			var libre: bool = true
			for k in 16:
				var p: Vector2 = centro + Vector2.from_angle(k * TAU / 16.0) * radio
				if NavigationServer2D.map_get_closest_point(mapa, p).distance_to(p) > 0.5:
					libre = false
					break
			if libre and NavigationServer2D.map_get_closest_point(mapa, centro).distance_to(centro) < 0.5:
				return centro
	return Vector2.ZERO


## Mantiene al infectado clavado en suelo abierto (puede girar la cabeza, no
## desplazarse) y al Player quieto a `distancia` px de su espalda durante
## `segundos`. Devuelve [golpes recibidos, estados por los que pasó el infectado].
func _pegado_a_la_espalda(inf: Node2D, player: Node2D, distancia: float, segundos: float) -> Array:
	var golpes: Array = []
	var callback := func(_c: float, _m: float) -> void: golpes.append(true)
	player.get_node("HealthComponent").health_changed.connect(callback)
	var estados: Dictionary = {}
	var dt: float = 1.0 / float(Engine.physics_ticks_per_second)
	var t: float = 0.0
	var centro: Vector2 = _suelo_abierto(inf, distancia + 40.0)
	while t < segundos:
		inf.global_position = centro
		player.global_position = centro - inf.mirada() * distancia
		await get_tree().physics_frame
		estados[inf.estado_actual()] = true
		t += dt
	player.get_node("HealthComponent").health_changed.disconnect(callback)
	return [golpes.size(), estados.keys()]


func _caso_alteracion() -> void:
	print("\n=== RT-02 · Alteración, Player quieto a %.0f px de su espalda ===" % DISTANCIA_ESPALDA)
	var m: Array = await _montar("alteracion")
	var main: Node = m[0]
	var inf: CharacterBody2D = m[1]
	var player: Node2D = m[2]

	# Sin notarte: en Rutina, a 51 px de la espalda.
	var r: Array = await _pegado_a_la_espalda(inf, player, DISTANCIA_ESPALDA, OBSERVACION)
	print("  sin notarte: %d golpes en %.0f s · estados: %s" % [r[0], OBSERVACION, str(r[1])])
	_assert("[Alteración] el escenario es válido: no llega a notarte (sólo Rutina)", r[1] == [inf.Estado.RUTINA])
	_assert("[Alteración] sin notarte no te golpea (%d golpes)" % r[0], r[0] == 0)

	# Notándote: en Alerta, en la misma posición, te golpea en cuanto te toca.
	inf.agitacion = 0.6
	inf.cambiar_estado(inf.Estado.ALERTA)
	var a: Array = await _pegado_a_la_espalda(inf, player, DISTANCIA_ESPALDA, 0.2)
	print("  en Alerta: %d golpes en 0,2 s · estados: %s" % [a[0], str(a[1])])
	_assert("[Alteración] en Alerta y tocándote, te golpea al momento (%d golpes en 0,2 s)" % a[0], a[0] >= 1)

	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## Control: las demás fases no cambian. Hostilidad detecta en redondo a 64 px,
## así que a 51 te nota aunque estés quieto y te golpea como siempre.
func _caso_hostilidad() -> void:
	print("\n=== RT-02 · Hostilidad, Player quieto a %.0f px de su espalda ===" % DISTANCIA_ESPALDA)
	var m: Array = await _montar("hostilidad")
	var main: Node = m[0]
	var inf: CharacterBody2D = m[1]
	var player: Node2D = m[2]
	var r: Array = await _pegado_a_la_espalda(inf, player, DISTANCIA_ESPALDA, 0.5)
	print("  %d golpes en 0,5 s · estados: %s" % [r[0], str(r[1])])
	_assert("[Hostilidad] a 51 px te nota y te golpea (%d golpes en 0,5 s)" % r[0], r[0] >= 1)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
