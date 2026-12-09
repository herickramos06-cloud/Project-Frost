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
	await _medir_vidas_en_el_spawn()
	await _medir_parpadeo_y_reloj()
	await _medir_validacion_world()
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


## RT-27: la prueba original sólo miraba la PRIMERA reaparición. Aquí la
## protección se comprueba en tres vidas seguidas y en el peor caso: los tres
## Adaptación pegados al Player y dispuestos a golpear (en Alerta) durante toda
## la protección. No deben hacer daño mientras dura y sí en cuanto acaba (eso
## prueba que estaban en condiciones de golpear). Morir otra vez al acabar es
## una consecuencia aceptada de RT-16 (b); la señal visual es el parpadeo.
func _medir_vidas_en_el_spawn() -> void:
	InputManager.set_joystick_vector(Vector2.ZERO)
	var montaje: Array = await _montar(["adaptacion", "adaptacion", "adaptacion"])
	var main: Node = montaje[0]
	var world: Node2D = montaje[1]
	var infectados: Array = montaje[3]
	var proteccion: float = montaje[4]
	print("
=== RT-27 · tres vidas seguidas con 3 Adaptación pegados durante la protección ===")
	if proteccion <= 0.0:
		print("  (sin protección: caso no aplicable)")
		await _desmontar(main)
		return
	var dt: float = 1.0 / float(Engine.physics_ticks_per_second)
	var player: Node2D = world.get_node("Player")
	var resultados: Array[String] = []
	var todas_protegidas: bool = true
	var todas_golpeadas: bool = true
	for vida in 3:
		# Espera a la siguiente reaparición (la primera, tras la muerte inicial).
		var anterior: Node2D = player
		var espera: int = 0
		while (world.get_node_or_null("Player") == null or world.get_node("Player") == anterior) and espera < 600:
			if is_instance_valid(anterior) and not anterior.get_node("HealthComponent").is_dead():
				anterior.get_node("HealthComponent").take_damage(1000000.0)
			await get_tree().physics_frame
			espera += 1
		player = world.get_node("Player")
		var e: Dictionary = {"t": 0.0, "durante": 0, "despues": -1.0}
		player.get_node("HealthComponent").health_changed.connect(
			func(_c: float, _m: float) -> void:
				if e.t < proteccion - TOLERANCIA:
					e.durante += 1
				elif e.despues < 0.0:
					e.despues = e.t
		)
		while e.t < proteccion + 0.5:
			for k in infectados.size():
				var inf: CharacterBody2D = infectados[k]
				inf.global_position = player.global_position + OFFSETS[k] * 0.7
				inf.agitacion = 0.9
				if inf.estado_actual() == inf.Estado.RUTINA:
					inf.cambiar_estado(inf.Estado.ALERTA)
			await get_tree().physics_frame
			e.t += dt
		resultados.append("vida %d: %d golpes durante, primer golpe a %.2f s" % [vida + 1, e.durante, e.despues])
		todas_protegidas = todas_protegidas and e.durante == 0
		todas_golpeadas = todas_golpeadas and e.despues >= proteccion - TOLERANCIA and e.despues <= proteccion + 3.0 * TOLERANCIA
	print("  " + " · ".join(resultados))
	_assert("[RT-27] la protección se cumple en las tres vidas (0 golpes mientras dura)", todas_protegidas)
	_assert("[RT-27] en las tres vidas golpean justo al acabar (estaban en condiciones de golpear)", todas_golpeadas)
	await _desmontar(main)


## RT-43 y parpadeo provisional (RT-27/RT-54): un solo reloj, que sigue corriendo
## aunque el Player esté congelado y que no protege a un muerto; el sprite
## parpadea mientras dura y vuelve a ser opaco al acabar.
func _medir_parpadeo_y_reloj() -> void:
	InputManager.set_joystick_vector(Vector2.ZERO)
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().physics_frame
	var player: Node2D = main.get_node("World/Player")
	var sprite: CanvasItem = player.get_node("Sprite2D")
	print("
=== RT-43 · reloj único y parpadeo provisional ===")
	player.proteger(1.0)
	player.set_physics_process(false)  # congelado, como en una cinemática
	var alfas: Dictionary = {}
	var dt: float = 1.0 / float(Engine.physics_ticks_per_second)
	var t: float = 0.0
	while t < 0.9:
		await get_tree().process_frame
		await get_tree().physics_frame
		t += dt
		alfas[snappedf(sprite.modulate.a, 0.01)] = true
	var protegido_a_09: bool = player.is_protected()
	while t < 1.2:
		await get_tree().physics_frame
		t += dt
	await get_tree().process_frame
	var hc: Node = player.get_node("HealthComponent")
	print("  opacidades vistas durante la protección: %s · protegido a 0,9 s: %s · a 1,2 s: %s (congelado) · invulnerable: %s · opacidad final %.2f" % [
		str(alfas.keys()), str(protegido_a_09), str(player.is_protected()), str(hc.is_invulnerable()), sprite.modulate.a
	])
	var vio_opaco: bool = alfas.keys().any(func(a: float) -> bool: return is_equal_approx(a, 1.0))
	var vio_apagado: bool = alfas.keys().any(func(a: float) -> bool: return absf(a - player.PARPADEO_ALFA) < 0.02)
	_assert("[parpadeo] el sprite parpadea mientras está protegido", vio_opaco and vio_apagado)
	_assert("[parpadeo] al acabar vuelve a ser opaco", is_equal_approx(sprite.modulate.a, 1.0))
	_assert("[RT-43] un solo reloj: congelado, la protección acaba a su hora y no queda desfase", protegido_a_09 and not player.is_protected() and not hc.is_invulnerable())
	player.set_physics_process(true)
	hc.take_damage(1000000.0)
	player.proteger(3.0)
	_assert("[RT-43] a un Player muerto no se le protege", not player.is_protected())
	await _desmontar(main)


## RT-45: respawn_protection_seconds valida lo que llega por código.
func _medir_validacion_world() -> void:
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().physics_frame
	var world: Node = main.get_node("World")
	print("
=== RT-45 · validación de respawn_protection_seconds ===")
	world.respawn_protection_seconds = 2.0
	world.respawn_protection_seconds = NAN
	var tras_nan: float = world.respawn_protection_seconds
	world.respawn_protection_seconds = -1.0
	var tras_negativo: float = world.respawn_protection_seconds
	world.respawn_protection_seconds = INF
	var tras_inf: float = world.respawn_protection_seconds
	world.respawn_protection_seconds = 25.0
	var tras_25: float = world.respawn_protection_seconds
	world.respawn_protection_seconds = 0.0
	print("  NaN → %.1f · −1 → %.1f · INF → %.1f · 25 → %.1f · 0 → %.1f" % [tras_nan, tras_negativo, tras_inf, tras_25, world.respawn_protection_seconds])
	_assert("[RT-45] NaN, negativos e INF se rechazan y se conserva el valor anterior", tras_nan == 2.0 and tras_negativo == 2.0 and tras_inf == 2.0)
	_assert("[RT-45] por encima del máximo se recorta a 10", tras_25 == 10.0)
	_assert("[RT-45] 0 sigue aceptándose (desactiva la protección)", world.respawn_protection_seconds == 0.0)
	await _desmontar(main)

