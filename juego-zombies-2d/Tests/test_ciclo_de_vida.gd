extends Node
## Test de integración real sobre main.tscn para el ciclo de vida del Player y
## los checkpoints (auditoría profunda del 2026-12-08):
##   RT-35  La reaparición no se pierde: ni si World está fuera del árbol cuando
##          toca reaparecer, ni si el Player muere en el mismo add_child. Y si
##          muere al nacer una y otra vez, se corta y se avisa en vez de entrar
##          en un bucle de un Player por fotograma.
##   RT-36  Un checkpoint que se registra en su propio _ready no lo pisa World,
##          y pasar uno ya liberado no da error.
##   RT-50  World retira al Player muerto por referencia, no por su nombre.
##
##   godot --headless --fixed-fps 60 res://Tests/test_ciclo_de_vida.tscn

const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	await _caso_world_fuera_del_arbol()
	await _caso_muerte_al_nacer_una_vez()
	await _caso_muerte_al_nacer_siempre()
	await _caso_checkpoint_en_su_ready()
	await _caso_checkpoint_liberado()
	await _caso_cadaver_renombrado()
	print("\n=== RESUMEN INTEGRACION CICLO-DE-VIDA: %d PASS, %d FAIL ===" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


func _montar() -> Node:
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().physics_frame
	return main


func _desmontar(main: Node) -> void:
	if is_instance_valid(main):
		main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _players_en(world: Node) -> Array:
	return world.get_children().filter(func(n: Node) -> bool: return n.has_signal(&"player_died"))


func _vivos_en(world: Node) -> Array:
	return _players_en(world).filter(
		func(n: Node) -> bool: return is_instance_valid(n) and not n.get_node("HealthComponent").is_dead() and n.is_inside_tree()
	)


# --- RT-35 ---------------------------------------------------------------------

## El Player muere y, antes de que corra la reaparición diferida, World sale del
## árbol (un menú, una transición). Al volver tiene que reaparecer.
func _caso_world_fuera_del_arbol() -> void:
	print("\n=== RT-35 · World fuera del árbol cuando toca reaparecer ===")
	var main: Node = await _montar()
	var world: Node = main.get_node("World")
	world.get_node("Player").get_node("HealthComponent").take_damage(1000000.0)
	main.remove_child(world)   # en el mismo fotograma de la muerte
	for f in 3:
		await get_tree().physics_frame
	main.add_child(world)
	main.move_child(world, 0)
	for f in 5:
		await get_tree().physics_frame
	var vivos: Array = _vivos_en(world)
	print("  Players vivos tras volver al árbol: %d" % vivos.size())
	_assert("[RT-35] al volver al árbol, el Player reaparece", vivos.size() == 1)
	await _desmontar(main)


## Engancha un daño letal en el _ready de los Players que nazcan en `world`,
## hasta `veces` (−1: siempre). Simula una trampa en el punto de aparición.
func _matar_al_nacer(world: Node, veces: int) -> Dictionary:
	var e: Dictionary = {"quedan": veces, "muertes": 0}
	world.child_entered_tree.connect(func(n: Node) -> void:
		if not n.has_signal(&"player_died") or e.quedan == 0:
			return
		e.quedan -= 1
		n.ready.connect(func() -> void:
			e.muertes += 1
			n.get_node("HealthComponent").take_damage(1000000.0)
		, CONNECT_ONE_SHOT)
	)
	return e


## Muere en su propio add_child (una vez): la reaparición no se puede perder.
func _caso_muerte_al_nacer_una_vez() -> void:
	print("\n=== RT-35 · muerte en el mismo add_child (una vez) ===")
	var main: Node = await _montar()
	var world: Node = main.get_node("World")
	var e: Dictionary = _matar_al_nacer(world, 1)
	world.get_node("Player").get_node("HealthComponent").take_damage(1000000.0)
	for f in 10:
		await get_tree().physics_frame
	var vivos: Array = _vivos_en(world)
	print("  muertes al nacer %d · Players vivos %d" % [e.muertes, vivos.size()])
	_assert("[RT-35] tras morir al nacer, vuelve a reaparecer y queda vivo", e.muertes == 1 and vivos.size() == 1)
	await _desmontar(main)


## Muere siempre al nacer: no puede crear un Player por fotograma sin fin.
func _caso_muerte_al_nacer_siempre() -> void:
	print("\n=== RT-35 · muerte al nacer siempre ===")
	var main: Node = await _montar()
	var world: Node = main.get_node("World")
	var e: Dictionary = _matar_al_nacer(world, -1)
	world.get_node("Player").get_node("HealthComponent").take_damage(1000000.0)
	for f in 30:
		await get_tree().physics_frame
	var tras_30: int = e.muertes
	for f in 30:
		await get_tree().physics_frame
	print("  muertes al nacer en 30 fotogramas: %d · en 60: %d" % [tras_30, e.muertes])
	_assert("[RT-35] se corta tras unas pocas muertes al nacer (≤ 5) en vez de seguir sin fin", e.muertes <= 5 and e.muertes == tras_30)
	await _desmontar(main)


# --- RT-36 ---------------------------------------------------------------------

## Un marcador que se registra como checkpoint en su propio _ready (corre antes
## que el _ready de World). Tiene que seguir siendo el activo.
func _caso_checkpoint_en_su_ready() -> void:
	print("\n=== RT-36 · checkpoint registrado en su propio _ready ===")
	var script := GDScript.new()
	script.source_code = "extends Marker2D\nfunc _ready() -> void:\n\tget_parent().activar_checkpoint(self)\n"
	script.reload()
	var main := MAIN_SCENE.instantiate()
	var world: Node = main.get_node("World")
	var checkpoint := Marker2D.new()
	checkpoint.name = "CheckpointDePrueba"
	checkpoint.position = Vector2(600, 600)
	checkpoint.set_script(script)
	world.add_child(checkpoint)
	add_child(main)
	await get_tree().physics_frame
	world.get_node("Player").get_node("HealthComponent").take_damage(1000000.0)
	for f in 4:
		await get_tree().physics_frame
	var vivos: Array = _vivos_en(world)
	var donde: Vector2 = vivos[0].global_position if not vivos.is_empty() else Vector2.INF
	print("  reaparece en %s (checkpoint en %s, PlayerSpawn en %s)" % [str(donde), str(checkpoint.global_position), str(world.get_node("PlayerSpawn").global_position)])
	_assert("[RT-36] reaparece en el checkpoint registrado en su _ready, no en PlayerSpawn", donde.distance_to(checkpoint.global_position) < 1.0)
	await _desmontar(main)


## Pasar un checkpoint ya liberado no da error y no cambia el activo; si el
## activo desaparece del mapa, reaparece en PlayerSpawn.
func _caso_checkpoint_liberado() -> void:
	print("\n=== RT-36 · checkpoint liberado ===")
	var main: Node = await _montar()
	var world: Node = main.get_node("World")
	var bueno := Marker2D.new()
	bueno.position = Vector2(600, 600)
	world.add_child(bueno)
	world.activar_checkpoint(bueno)
	var liberado := Marker2D.new()
	world.add_child(liberado)
	liberado.free()
	world.activar_checkpoint(liberado)   # antes: error de tipo en el llamador
	var sigue: bool = world.call("_punto_de_reaparicion") == bueno
	bueno.queue_free()
	await get_tree().process_frame
	var respaldo: Node = world.call("_punto_de_reaparicion")
	print("  tras pasar uno liberado sigue el bueno: %s · si el activo desaparece: %s" % [str(sigue), respaldo.name if respaldo else "null"])
	_assert("[RT-36] pasar un checkpoint liberado no lo cambia ni da error", sigue)
	_assert("[RT-36] si el checkpoint activo desaparece, se vuelve a PlayerSpawn", respaldo == world.get_node("PlayerSpawn"))
	await _desmontar(main)


# --- RT-50 ---------------------------------------------------------------------

## El Player muerto cambia de nombre antes de reaparecer: World tiene que
## retirarlo igual (lo conoce por referencia, no por su nombre).
func _caso_cadaver_renombrado() -> void:
	print("\n=== RT-50 · el muerto cambia de nombre antes de reaparecer ===")
	var main: Node = await _montar()
	var world: Node = main.get_node("World")
	var viejo: Node = world.get_node("Player")
	viejo.get_node("HealthComponent").take_damage(1000000.0)
	viejo.name = "Cadaver"
	for f in 4:
		await get_tree().physics_frame
	var players: Array = _players_en(world)
	print("  Players bajo World: %d · el viejo sigue vivo en memoria: %s" % [players.size(), str(is_instance_valid(viejo))])
	_assert("[RT-50] sólo queda el Player nuevo y el muerto se libera", players.size() == 1 and not is_instance_valid(viejo))
	_assert("[RT-50] el nuevo conserva el nombre canónico «Player»", world.get_node_or_null("Player") != null)
	await _desmontar(main)
