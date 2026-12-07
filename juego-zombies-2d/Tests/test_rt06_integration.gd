extends Node
## Test de integración real sobre main.tscn para RT-06.
## Se ejecuta como escena principal (con Autoloads activos):
##   godot --headless res://Tests/test_rt06_integration.tscn

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	await _run_all()
	print("\n=== RESUMEN INTEGRACION RT-06: %d PASS, %d FAIL ===" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


func _run_all() -> void:
	print("\n=== TEST INTEGRACION RT-06 (main.tscn real) ===\n")

	# 1. Reproducir comportamiento sin remove_child (demostración empírica del bug)
	await _test_reproduce_bug_without_remove_child()

	# 2. Validar comportamiento real de main.tscn / World / Player / CameraController
	await _test_real_main_scene_multiple_respawns()


func _test_reproduce_bug_without_remove_child() -> void:
	print("[A] Reproducción controlada: queue_free() + call_deferred sin remove_child()")
	var container := Node2D.new()
	container.name = "SimWorld"
	add_child(container)

	var p1 := CharacterBody2D.new()
	p1.name = &"Player"
	container.add_child(p1)

	# Simula _on_player_died antiguo: queue_free() + call_deferred(spawn)
	p1.queue_free()
	var spawned_name: Array[StringName] = []
	var spawn_deferred := func() -> void:
		var p2 := CharacterBody2D.new()
		p2.name = &"Player"
		container.add_child(p2)
		spawned_name.append(p2.name)
	spawn_deferred.call_deferred()

	await get_tree().process_frame
	_assert(
		"Sin remove_child(), Godot renombra al nuevo nodo (%s != 'Player')" % str(spawned_name),
		spawned_name.size() == 1 and spawned_name[0] != &"Player"
	)

	container.queue_free()
	await get_tree().process_frame


func _test_real_main_scene_multiple_respawns() -> void:
	print("\n[B] Escena real main.tscn: muerte → eliminación → respawn (5 ciclos)")
	var main := preload("res://Scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame

	var world: Node2D = main.get_node("World") as Node2D
	var cam: CameraController = main.get_node("CameraController") as CameraController
	_assert("World y CameraController existen en main.tscn", world != null and cam != null)

	var initial_player: Node2D = world.get_node_or_null("Player") as Node2D
	_assert("Player inicial existe en World/Player", initial_player != null and initial_player.name == &"Player")

	var old_refs: Array[Node] = []
	for cycle in range(1, 6):
		var current_player: Node2D = world.get_node_or_null("Player") as Node2D
		if current_player == null:
			_assert("Ciclo %d: World/Player encontrado antes de morir" % cycle, false)
			break

		old_refs.append(current_player)

		# Disparar muerte real (como haría un infectado) y además intentar doble daño en el mismo frame
		current_player.receive_damage(100.0)
		current_player.receive_damage(100.0)
		# También verificar si una emisión manual extra de player_died duplica el respawn
		current_player.player_died.emit()

		# Esperar a que call_deferred() ejecute _spawn_player() y finalice el frame + física de cámara
		await get_tree().process_frame
		await get_tree().physics_frame
		await get_tree().physics_frame

		var respawned: Node2D = world.get_node_or_null("Player") as Node2D
		var players_in_group: Array[Node] = get_tree().get_nodes_in_group(&"player")
		var player_children: int = 0
		for child in world.get_children():
			if child.has_signal(&"player_died"):
				player_children += 1

		var cam_by_path: Node = cam.get_node_or_null(cam.follow_target_path)

		_assert(
			"Ciclo %d: nuevo nodo es World/Player (name='%s')" % [cycle, respawned.name if respawned else "null"],
			respawned != null and respawned != current_player and respawned.name == &"Player"
		)
		_assert(
			"Ciclo %d: exactamente 1 jugador en World (%d) y en grupo 'player' (%d)" % [cycle, player_children, players_in_group.size()],
			player_children == 1 and players_in_group.size() == 1
		)
		_assert(
			"Ciclo %d: NodePath de CameraController apunta al nuevo Player" % cycle,
			cam_by_path == respawned
		)
		_assert(
			"Ciclo %d: CameraController._follow_target se reasignó al nuevo Player" % cycle,
			cam._follow_target == respawned
		)
		_assert(
			"Ciclo %d: instancia anterior liberada de memoria (sin leak)" % cycle,
			not is_instance_valid(current_player)
		)

	# Verificar que la cámara sigue efectivamente la posición del último Player respawneado
	var final_player: Node2D = world.get_node_or_null("Player") as Node2D
	if final_player != null:
		final_player.global_position = Vector2(600.0, 500.0)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_assert(
			"CameraController sigue la nueva posición del Player tras 5 respawns (cam=%s, player=%s)" % [str(cam.global_position), str(final_player.global_position)],
			cam.global_position.is_equal_approx(final_player.global_position) and cam.global_position.distance_to(Vector2(78.0, 701.0)) > 100.0
		)

	main.queue_free()
	await get_tree().process_frame
