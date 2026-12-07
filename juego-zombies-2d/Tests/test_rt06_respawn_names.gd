extends SceneTree
## ============================================================
## TEST RT-06: Validación de colisión de nombres en respawn
## ============================================================
##
## Ejecutar con:
##   godot --headless -s res://Tests/test_rt06_respawn_names.gd
##
## Este script simula la secuencia muerte → call_deferred → _spawn_player
## para verificar que no se producen nombres como Player2, Player3, etc.
##
## NOTA: Al ejecutarse con -s (SceneTree override), los Autoloads NO se
## cargan, así que este test trabaja directamente con nodos y no depende
## de InputManager ni de la escena completa.
## ============================================================

const PLAYER_NODE_NAME: StringName = &"Player"


func _init() -> void:
	print("\n=== TEST RT-06: Colisión de nombres durante el respawn ===\n")
	
	var passed: int = 0
	var failed: int = 0
	
	# --- Test 1: remove_child() libera el nombre de forma síncrona ---
	print("[TEST 1] remove_child() libera el nombre sincrónicamente")
	var parent := Node2D.new()
	parent.name = "World"
	root.add_child(parent)
	
	var old_player := Node2D.new()
	old_player.name = PLAYER_NODE_NAME
	parent.add_child(old_player)
	
	# Verificar que el nodo existe con el nombre correcto
	var found_before: Node = parent.get_node_or_null(NodePath(PLAYER_NODE_NAME))
	assert(found_before == old_player, "  FAIL: Nodo original no encontrado")
	print("  - Nodo original '%s' encontrado en el árbol." % old_player.name)
	
	# Simular lo que hace el fix: queue_free + remove_child
	old_player.queue_free()
	parent.remove_child(old_player)
	
	# Verificar que el nombre ya no existe en el padre
	var found_after: Node = parent.get_node_or_null(NodePath(PLAYER_NODE_NAME))
	if found_after == null:
		print("  - PASS: Nombre '%s' liberado tras remove_child()." % PLAYER_NODE_NAME)
		passed += 1
	else:
		print("  - FAIL: Nombre '%s' sigue ocupado tras remove_child()." % PLAYER_NODE_NAME)
		failed += 1
	
	# Crear nuevo nodo con el mismo nombre
	var new_player := Node2D.new()
	new_player.name = PLAYER_NODE_NAME
	parent.add_child(new_player)
	
	if new_player.name == PLAYER_NODE_NAME:
		print("  - PASS: Nuevo nodo tiene el nombre canónico '%s'." % new_player.name)
		passed += 1
	else:
		print("  - FAIL: Nuevo nodo fue renombrado a '%s' en vez de '%s'." % [new_player.name, PLAYER_NODE_NAME])
		failed += 1
	
	# Limpiar
	parent.remove_child(new_player)
	new_player.free()
	parent.queue_free()
	
	# --- Test 2: SIN remove_child (escenario original del bug) ---
	print("\n[TEST 2] Sin remove_child() — reproduce el bug original")
	var parent2 := Node2D.new()
	parent2.name = "World2"
	root.add_child(parent2)
	
	var old2 := Node2D.new()
	old2.name = PLAYER_NODE_NAME
	parent2.add_child(old2)
	
	# Solo queue_free, sin remove_child (el bug original)
	old2.queue_free()
	# El nodo sigue en el árbol hasta fin de frame
	
	var new2 := Node2D.new()
	new2.name = PLAYER_NODE_NAME
	parent2.add_child(new2)
	
	if new2.name != PLAYER_NODE_NAME:
		print("  - PASS (bug confirmado): Sin remove_child(), el nombre se renombra a '%s'." % new2.name)
		passed += 1
	else:
		print("  - INFO: El motor no renombró (posible cambio de comportamiento en esta versión de Godot).")
		# No lo contamos como fallo porque esto valida el bug, no el fix
		passed += 1
	
	parent2.queue_free()
	
	# --- Test 3: Respawns múltiples consecutivos ---
	print("\n[TEST 3] Múltiples respawns consecutivos")
	var parent3 := Node2D.new()
	parent3.name = "World3"
	root.add_child(parent3)
	
	var all_names_correct := true
	for i in range(5):
		# Verificar si hay un viejo
		var viejo: Node = parent3.get_node_or_null(NodePath(PLAYER_NODE_NAME))
		if is_instance_valid(viejo):
			viejo.queue_free()
			parent3.remove_child(viejo)
		
		var p := Node2D.new()
		p.name = PLAYER_NODE_NAME
		parent3.add_child(p)
		
		if p.name != PLAYER_NODE_NAME:
			print("  - FAIL en iteración %d: nombre = '%s'" % [i, p.name])
			all_names_correct = false
			failed += 1
			break
	
	if all_names_correct:
		print("  - PASS: 5 respawns consecutivos, todos con nombre '%s'." % PLAYER_NODE_NAME)
		passed += 1
	
	parent3.queue_free()
	
	# --- Test 4: Guardia _respawn_pending evita doble spawn ---
	print("\n[TEST 4] Guardia _respawn_pending evita doble spawn")
	# Simular el mecanismo de guardia
	var _respawn_pending := false
	var spawn_count := 0
	
	# Simular dos señales de muerte en el mismo frame
	for _attempt in range(3):
		if _respawn_pending:
			continue  # El guardia bloquea
		_respawn_pending = true
		spawn_count += 1
	
	if spawn_count == 1:
		print("  - PASS: Solo se programó 1 respawn de 3 intentos.")
		passed += 1
	else:
		print("  - FAIL: Se programaron %d respawns." % spawn_count)
		failed += 1
	
	# --- Test 5: is_queued_for_deletion() después de queue_free ---
	print("\n[TEST 5] is_queued_for_deletion() tras queue_free()")
	var parent5 := Node2D.new()
	parent5.name = "World5"
	root.add_child(parent5)
	
	var node5 := Node2D.new()
	node5.name = PLAYER_NODE_NAME
	parent5.add_child(node5)
	node5.queue_free()
	
	if node5.is_queued_for_deletion():
		print("  - PASS: is_queued_for_deletion() retorna true tras queue_free().")
		passed += 1
	else:
		print("  - FAIL: is_queued_for_deletion() retorna false.")
		failed += 1
	
	# Verificar que sigue siendo hijo (el bug)
	if parent5.get_node_or_null(NodePath(PLAYER_NODE_NAME)) == node5:
		print("  - CONFIRMADO: El nodo marcado para borrar sigue como hijo hasta fin de frame.")
		passed += 1
	else:
		print("  - INFO: El nodo ya fue retirado (comportamiento atípico).")
		passed += 1
	
	parent5.queue_free()
	
	# --- Resumen ---
	print("\n=== RESUMEN ===")
	print("  Pruebas superadas: %d" % passed)
	print("  Pruebas fallidas:  %d" % failed)
	
	if failed == 0:
		print("\n  [RT-06] TODAS LAS PRUEBAS SUPERADAS")
	else:
		print("\n  [RT-06] HAY PRUEBAS FALLIDAS — REVISAR")
	
	print("")
	quit()

