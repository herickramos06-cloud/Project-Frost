extends Node
## Test de integración real sobre main.tscn para RT-16 (bucle de muerte al reaparecer).
## Procedimiento del informe Red Team: tres infectados a menos de 54 px del
## PlayerSpawn (alcance del ataque: 28 px de área + 26 de cuerpo del Player),
## el Player muere ahí y reaparece encima de ellos. Se cuentan las muertes en
## los 5 s siguientes a la primera reaparición.
##
## Dos jugadores: uno que se queda quieto al reaparecer y otro que huye nada más
## aparecer, a toda velocidad, por el lado abierto (hacia la derecha: el
## PlayerSpawn está en la esquina inferior izquierda).
##
## Comprueba además la protección al reaparecer (World.respawn_protection_seconds):
## que el Player aparece protegido, que no recibe daño mientras dura y que, si un
## infectado ya lo tiene encima cuando acaba, le pega en ese mismo momento.
##
##   godot --headless --fixed-fps 60 res://Tests/test_rt16_respawn.tscn
## Para ver el bug sin la protección (la prueba debe fallar):
##   godot --headless --fixed-fps 60 res://Tests/test_rt16_respawn.tscn -- --proteccion=0

const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")
const VENTANA: float = 5.0
## Infectados encima del PlayerSpawn, todos a ~40 px: dentro de los 54 px de alcance.
const OFFSETS: Array[Vector2] = [Vector2(0, -40), Vector2(-24, -32), Vector2(28, -28)]
const HUIDA: Vector2 = Vector2.RIGHT
## Tolerancia en los tiempos de la protección: un par de fotogramas.
const TOLERANCIA: float = 0.05
const CASOS: Array[Dictionary] = [
	{"perfiles": ["adaptacion", "adaptacion", "adaptacion"], "huye": false},
	{"perfiles": ["adaptacion", "adaptacion", "adaptacion"], "huye": true},
	{"perfiles": ["hostilidad", "hostilidad", "hostilidad"], "huye": false},
	{"perfiles": ["hostilidad", "hostilidad", "hostilidad"], "huye": true},
	{"perfiles": ["alteracion", "alteracion", "alteracion"], "huye": false},
	{"perfiles": ["alteracion", "alteracion", "alteracion"], "huye": true},
	{"perfiles": ["alteracion", "hostilidad", "adaptacion"], "huye": true},
]

var _passed: int = 0
var _failed: int = 0
## Si se pasa `-- --proteccion=N`, sustituye a la de World (0 = sin protección).
var _proteccion_forzada: float = -1.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--proteccion="):
			_proteccion_forzada = float(arg.get_slice("=", 1))
	seed(20261204)
	for caso in CASOS:
		await _medir(caso)
	await _medir_contacto_al_acabar()
	InputManager.set_joystick_vector(Vector2.ZERO)
	print("\n=== RESUMEN INTEGRACION RT-16: %d PASS, %d FAIL ===" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


## Monta main.tscn con los tres infectados pegados al PlayerSpawn. Devuelve
## [main, world, spawn, infectados, segundos de protección].
func _montar(perfiles: Array) -> Array:
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	var world: Node2D = main.get_node("World")
	if _proteccion_forzada >= 0.0:
		world.respawn_protection_seconds = _proteccion_forzada
	var spawn: Vector2 = (world.get_node("PlayerSpawn") as Node2D).global_position

	var infectados: Array[Node] = get_tree().get_nodes_in_group(&"infected")
	while not infectados.all(func(n: Node) -> bool: return n.get("_navigation_started")):
		await get_tree().physics_frame
	for i in infectados.size():
		var inf: CharacterBody2D = infectados[i]
		inf.set_profile(load("res://Resources/Infected/perfil_%s.tres" % perfiles[i]))
		inf.global_position = spawn + OFFSETS[i]
	return [main, world, spawn, infectados, float(world.respawn_protection_seconds)]


func _desmontar(main: Node) -> void:
	InputManager.set_joystick_vector(Vector2.ZERO)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _medir(caso: Dictionary) -> void:
	var perfiles: Array = caso["perfiles"]
	var huye: bool = caso["huye"]
	var nombre: String = "%s · %s" % ["+".join(PackedStringArray(perfiles)), "huye" if huye else "quieto"]
	InputManager.set_joystick_vector(Vector2.ZERO)
	var montaje: Array = await _montar(perfiles)
	var main: Node = montaje[0]
	var world: Node2D = montaje[1]
	var spawn: Vector2 = montaje[2]
	var proteccion: float = montaje[4]
	print("\n=== RT-16 · %s · protección %.1f s ===" % [nombre, proteccion])

	# Estado compartido con las lambdas: un Dictionary se captura por referencia.
	var e: Dictionary = {"t": 0.0, "t_reaparicion": 0.0, "muertes": [], "primer_dano": {}}
	var dt: float = 1.0 / float(Engine.physics_ticks_per_second)
	var player: Node2D = null
	var reapariciones: int = 0
	var t_primera: float = -1.0
	var protegido_al_aparecer: bool = false
	var max_huida: float = 0.0

	while e.t < 15.0:
		# physics_frame se emite ANTES del _physics_process de los nodos y del paso
		# de física, así que un Player recién reaparecido se ve aquí antes de que
		# las áreas de ataque lo detecten.
		await get_tree().physics_frame
		e.t += dt
		var actual: Node2D = world.get_node_or_null("Player")
		if actual != null and actual != player:
			player = actual
			# El primero que se ve es el Player inicial: muere junto al spawn y
			# dispara el bucle. Cualquier instancia posterior es una reaparición.
			if e.t > dt * 2.0:
				reapariciones += 1
				e.t_reaparicion = e.t
				if t_primera < 0.0:
					t_primera = e.t
					protegido_al_aparecer = player.is_protected()
				var k: int = reapariciones
				player.get_node("HealthComponent").health_changed.connect(
					func(_c: float, _m: float) -> void:
						if not e.primer_dano.has(k):
							e.primer_dano[k] = e.t - e.t_reaparicion
				)
				player.player_died.connect(
					func() -> void: e.muertes.append([k, e.t - e.t_reaparicion])
				)
				InputManager.set_joystick_vector(HUIDA if huye else Vector2.ZERO)
		if reapariciones > 0 and is_instance_valid(player):
			max_huida = maxf(max_huida, player.global_position.distance_to(spawn))
		if t_primera >= 0.0 and e.t - t_primera >= VENTANA:
			break

	var muertes: Array = e.muertes
	print("  primera reaparición a t=%.2f s · reapariciones en %.0f s: %d · muertes: %d" % [
		t_primera, VENTANA, reapariciones, muertes.size()
	])
	for m in muertes:
		print("    · vida %d: primer daño a los %.2f s de reaparecer, muerto a los %.2f s" % [
			m[0], e.primer_dano.get(m[0], -1.0), m[1]
		])
	var primer_dano_min: float = INF
	for k in e.primer_dano:
		primer_dano_min = minf(primer_dano_min, e.primer_dano[k])
	if primer_dano_min < INF:
		print("  primer daño tras reaparecer: a los %.2f s" % primer_dano_min)
	if huye:
		print("  distancia máxima al spawn huyendo: %.0f px" % max_huida)

	_assert("[%s] reaparece al menos una vez" % nombre, t_primera >= 0.0)
	if proteccion > 0.0:
		_assert("[%s] reaparece protegido" % nombre, protegido_al_aparecer)
		_assert(
			"[%s] ningún daño mientras dura la protección (primero a los %.2f s ≥ %.1f s)" % [nombre, primer_dano_min, proteccion],
			primer_dano_min >= proteccion - TOLERANCIA
		)
	_assert(
		"[%s] ninguna muerte en los %.0f s tras reaparecer (%d)" % [nombre, VENTANA, muertes.size()],
		muertes.is_empty()
	)
	await _desmontar(main)


## Si un infectado ya lo tiene encima cuando acaba la protección, le pega en ese
## mismo momento: no espera a que salga y vuelva a entrar en su área.
func _medir_contacto_al_acabar() -> void:
	InputManager.set_joystick_vector(Vector2.ZERO)
	var montaje: Array = await _montar(["adaptacion", "adaptacion", "adaptacion"])
	var main: Node = montaje[0]
	var world: Node2D = montaje[1]
	var infectados: Array = montaje[3]
	var proteccion: float = montaje[4]
	print("\n=== RT-16 · contacto al acabar la protección (%.1f s) ===" % proteccion)
	if proteccion <= 0.0:
		print("  (sin protección: caso no aplicable)")
		await _desmontar(main)
		return

	var dt: float = 1.0 / float(Engine.physics_ticks_per_second)
	var inicial: Node = world.get_node("Player")
	var player: Node2D = null
	while player == null:
		await get_tree().physics_frame
		var actual: Node2D = world.get_node_or_null("Player")
		if actual != null and actual != inicial:
			player = actual

	# Uno solo, pegado al Player durante toda la protección.
	for i in range(1, infectados.size()):
		infectados[i].queue_free()
	var pegado: Node2D = infectados[0]
	var e: Dictionary = {"t": 0.0, "dano": -1.0}
	player.get_node("HealthComponent").health_changed.connect(
		func(_c: float, _m: float) -> void:
			if e.dano < 0.0:
				e.dano = e.t
	)
	while e.t < proteccion + 1.0 and e.dano < 0.0:
		pegado.global_position = player.global_position + Vector2(20, 0)
		await get_tree().physics_frame
		e.t += dt

	print("  primer golpe a los %.2f s de reaparecer (la protección dura %.1f s)" % [e.dano, proteccion])
	_assert(
		"[contacto] el que ya estaba encima pega al acabar la protección (%.2f s ≈ %.1f s)" % [e.dano, proteccion],
		e.dano >= proteccion - TOLERANCIA and e.dano <= proteccion + 3.0 * TOLERANCIA
	)
	await _desmontar(main)
