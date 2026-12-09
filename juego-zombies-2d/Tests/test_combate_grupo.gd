extends Node
## Test de integración real sobre main.tscn para el lote «combate en grupo» de la
## auditoría profunda del 2026-12-08:
##   RT-18  El tiempo de espera entre golpes (attack_cooldown) se respeta aunque
##          el Player salga y vuelva a entrar en el alcance. El primer contacto
##          sigue golpeando al instante (decisión del desarrollador).
##   RT-19  En Persecución los infectados no se funden encima del Player.
##   RT-23  Encima de un Player quieto no vibran.
##   RT-22  El Player se dibuja siempre en el mismo orden respecto a los
##          infectados, también después de reaparecer.
##   Caza terminada (decisión del 2026-12-08): al morir el Player, los que lo
##          perseguían olvidan el sitio y se calman; los demás no cambian.
##
##   godot --headless --fixed-fps 60 res://Tests/test_combate_grupo.tscn

const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")
## Tolerancia de los intervalos: body_entered llega después del _physics_process
## del infectado en el mismo paso, así que un intervalo puede quedarse a un
## fotograma (o dos, por redondeo) del cooldown exacto.
const TOLERANCIA_FOTOGRAMAS: int = 2

var _passed: int = 0
var _failed: int = 0
var _dt: float = 1.0 / 60.0


func _ready() -> void:
	seed(20261208)
	_dt = 1.0 / float(Engine.physics_ticks_per_second)
	await _caso_reentrada()
	await _caso_contacto_continuo()
	await _caso_pila()
	await _caso_huida()
	await _caso_orden_de_dibujo()
	await _caso_caza_terminada()
	print("\n=== RESUMEN INTEGRACION COMBATE-GRUPO: %d PASS, %d FAIL ===" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


# --- Montaje ------------------------------------------------------------------

## Monta main.tscn y espera a que los infectados naveguen. Devuelve [main, player, infectados].
func _montar() -> Array:
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	var infectados: Array[Node] = get_tree().get_nodes_in_group(&"infected")
	while not infectados.all(func(n: Node) -> bool: return n.get("_navigation_started")):
		await get_tree().physics_frame
	var player: Node2D = main.get_node("World/Player")
	return [main, player, infectados]


func _desmontar(main: Node) -> void:
	InputManager.set_joystick_vector(Vector2.ZERO)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## Un Player que aguanta: salud enorme y llena, para contar golpes sin morir.
func _aguante(player: Node) -> Node:
	var hc: Node = player.get_node("HealthComponent")
	hc.max_health = 1000000.0
	hc.reset()
	return hc


## Un punto en suelo abierto: todo el círculo de `radio` px a su alrededor es
## navegable (anillos cada 20 px, 16 direcciones). Sólo con el anillo exterior
## un punto intermedio podía caer dentro de un muro.
func _suelo_abierto(inf: Node2D, radio: float) -> Vector2:
	var mapa: RID = (inf.get_node("NavigationAgent2D") as NavigationAgent2D).get_navigation_map()
	for y in range(100, 700, 32):
		for x in range(100, 1250, 32):
			var centro := Vector2(x, y)
			var libre: bool = NavigationServer2D.map_get_closest_point(mapa, centro).distance_to(centro) < 0.5
			var r: float = 20.0
			while libre and r <= radio:
				for k in 16:
					var p: Vector2 = centro + Vector2.from_angle(k * TAU / 16.0) * r
					if NavigationServer2D.map_get_closest_point(mapa, p).distance_to(p) >= 0.5:
						libre = false
						break
				r += 20.0
			if libre:
				return centro
	push_error("test_combate_grupo: no hay un círculo libre de %.0f px en el mapa." % radio)
	return Vector2.ZERO


## El extremo izquierdo de una franja horizontal navegable de `largo` px y
## `medio_ancho` px a cada lado: sitio para una carrera en línea recta.
func _franja_libre(inf: Node2D, largo: float, medio_ancho: float) -> Vector2:
	var mapa: RID = (inf.get_node("NavigationAgent2D") as NavigationAgent2D).get_navigation_map()
	for y in range(80, 720, 16):
		for x in range(60, 1300 - int(largo), 16):
			var libre: bool = true
			var d: float = 0.0
			while libre and d <= largo:
				for dy in [-medio_ancho, 0.0, medio_ancho]:
					var p := Vector2(x + d, y + dy)
					if NavigationServer2D.map_get_closest_point(mapa, p).distance_to(p) >= 0.5:
						libre = false
						break
				d += 16.0
			if libre:
				return Vector2(x, y)
	push_error("test_combate_grupo: no hay una franja libre de %.0f px en el mapa." % largo)
	return Vector2.ZERO


## Deja un solo infectado (el primero) con el perfil pedido.
func _uno_solo(infectados: Array[Node], perfil: String) -> CharacterBody2D:
	var inf: CharacterBody2D = infectados[0]
	for otro in infectados:
		if otro != inf:
			otro.queue_free()
	inf.set_profile(load("res://Resources/Infected/perfil_%s.tres" % perfil))
	return inf


# --- RT-18 --------------------------------------------------------------------

## Un Hostilidad clavado y en Alerta; el Player entra y sale de su alcance cada
## 0,1 s durante 3 s. Con un cooldown de 1 s caben como mucho 3 golpes (en 0, 1 y 2 s).
func _caso_reentrada() -> void:
	print("\n=== RT-18 · entrar y salir del alcance cada 0,1 s durante 3 s ===")
	var m: Array = await _montar()
	var main: Node = m[0]
	var player: Node2D = m[1]
	var inf: CharacterBody2D = _uno_solo(m[2], "hostilidad")
	var hc: Node = _aguante(player)
	var centro: Vector2 = _suelo_abierto(inf, 120.0)
	var golpes: Array[float] = []
	var e: Dictionary = {"t": 0.0}
	hc.health_changed.connect(func(_c: float, _m: float) -> void: golpes.append(e.t))

	var t_primera_entrada: float = -1.0
	while e.t < 3.0:
		var dentro: bool = int(e.t / 0.1) % 2 == 0
		inf.global_position = centro
		inf.agitacion = 0.9  # Alerta: puede golpear (decisión 2-B)
		if inf.estado_actual() == inf.Estado.RUTINA:
			inf.cambiar_estado(inf.Estado.ALERTA)
		player.global_position = centro + Vector2(40.0 if dentro else 75.0, 0.0)
		if dentro and t_primera_entrada < 0.0:
			t_primera_entrada = e.t
		await get_tree().physics_frame
		e.t += _dt

	var cooldown: float = inf.attack_cooldown
	var techo: int = int(floor(3.0 / cooldown)) + 1
	var min_intervalo: float = _min_intervalo(golpes)
	print("  golpes: %d (techo %d) · intervalo mínimo %.3f s (cooldown %.2f) · primer golpe a %.3f s de entrar" % [
		golpes.size(), techo, min_intervalo, cooldown, (golpes[0] - t_primera_entrada) if not golpes.is_empty() else -1.0
	])
	_assert("[RT-18] el primer contacto golpea al instante", not golpes.is_empty() and golpes[0] - t_primera_entrada <= _dt * TOLERANCIA_FOTOGRAMAS)
	_assert("[RT-18] entrar y salir no da más golpes que el cooldown (%d ≤ %d)" % [golpes.size(), techo], golpes.size() <= techo)
	_assert(
		"[RT-18] ningún intervalo por debajo del cooldown (%.3f ≥ %.3f)" % [min_intervalo, cooldown - _dt * TOLERANCIA_FOTOGRAMAS],
		min_intervalo >= cooldown - _dt * TOLERANCIA_FOTOGRAMAS
	)
	await _desmontar(main)


## Regresión de la tarea 4.1: dentro sin salir, un golpe al entrar y otro por
## cada cooldown (2,5 s con cooldown 1 s: golpes en 0, 1 y 2).
func _caso_contacto_continuo() -> void:
	print("\n=== RT-18 · contacto continuo durante 2,5 s ===")
	var m: Array = await _montar()
	var main: Node = m[0]
	var player: Node2D = m[1]
	var inf: CharacterBody2D = _uno_solo(m[2], "hostilidad")
	var hc: Node = _aguante(player)
	var centro: Vector2 = _suelo_abierto(inf, 120.0)
	var golpes: Array[float] = []
	var e: Dictionary = {"t": 0.0}
	hc.health_changed.connect(func(_c: float, _m: float) -> void: golpes.append(e.t))
	while e.t < 2.5:
		inf.global_position = centro
		inf.agitacion = 0.9
		if inf.estado_actual() == inf.Estado.RUTINA:
			inf.cambiar_estado(inf.Estado.ALERTA)
		player.global_position = centro + Vector2(40.0, 0.0)
		await get_tree().physics_frame
		e.t += _dt
	var intervalos: Array[String] = []
	for i in range(1, golpes.size()):
		intervalos.append("%.3f" % (golpes[i] - golpes[i - 1]))
	print("  golpes: %d · intervalos: %s" % [golpes.size(), ", ".join(intervalos)])
	_assert("[4.1] en contacto continuo golpea al entrar y una vez por cooldown (3 golpes)", golpes.size() == 3)
	_assert(
		"[4.1] los intervalos son del cooldown (±%d fotogramas)" % TOLERANCIA_FOTOGRAMAS,
		golpes.size() == 3 and absf(golpes[1] - golpes[0] - inf.attack_cooldown) <= _dt * TOLERANCIA_FOTOGRAMAS
		and absf(golpes[2] - golpes[1] - inf.attack_cooldown) <= _dt * TOLERANCIA_FOTOGRAMAS
	)
	await _desmontar(main)


func _min_intervalo(golpes: Array[float]) -> float:
	var minimo: float = INF
	for i in range(1, golpes.size()):
		minimo = minf(minimo, golpes[i] - golpes[i - 1])
	return minimo


# --- RT-19 y RT-23 -------------------------------------------------------------

## Tres Hostilidad persiguen a un Player quieto en suelo abierto. Se mide del
## segundo 3 al 6, sólo en los fotogramas con los tres en Persecución.
func _caso_pila() -> void:
	print("\n=== RT-19 / RT-23 · tres Hostilidad persiguiendo a un Player quieto ===")
	var m: Array = await _montar()
	var main: Node = m[0]
	var player: Node2D = m[1]
	var infectados: Array[Node] = m[2]
	var hc: Node = _aguante(player)
	var golpes: Array = []
	hc.health_changed.connect(func(_c: float, _m: float) -> void: golpes.append(true))
	var centro: Vector2 = _suelo_abierto(infectados[0], 100.0)
	player.global_position = centro
	for i in infectados.size():
		var inf: CharacterBody2D = infectados[i]
		inf.set_profile(load("res://Resources/Infected/perfil_hostilidad.tres"))
		inf.global_position = centro + Vector2.from_angle(i * TAU / 3.0) * 85.0
		inf.set("_ultima_posicion_conocida", centro)
		inf.set("_tiene_memoria", true)
		inf.agitacion = 1.0
		inf.cambiar_estado(inf.Estado.PERSECUCION)

	var t: float = 0.0
	var validos: int = 0
	var suma_par_min: float = 0.0
	var con_solape: int = 0
	var suma_al_player: float = 0.0
	var inversiones: int = 0
	var muestras_v: int = 0
	var v_previa: Dictionary = {}
	while t < 6.0:
		player.global_position = centro
		await get_tree().physics_frame
		t += _dt
		if t < 3.0:
			continue
		if not infectados.all(func(n: Node) -> bool: return n.estado_actual() == n.Estado.PERSECUCION):
			continue
		validos += 1
		var par_min: float = INF
		for a in infectados.size():
			for b in range(a + 1, infectados.size()):
				par_min = minf(par_min, (infectados[a] as Node2D).global_position.distance_to((infectados[b] as Node2D).global_position))
		suma_par_min += par_min
		if par_min < 24.0:
			con_solape += 1
		for inf in infectados:
			var n: CharacterBody2D = inf
			suma_al_player += n.global_position.distance_to(centro) / infectados.size()
			if v_previa.has(n) and v_previa[n].length() > 50.0 and n.velocity.length() > 50.0:
				muestras_v += 1
				if v_previa[n].dot(n.velocity) < 0.0:
					inversiones += 1
			v_previa[n] = n.velocity

	var media_par: float = suma_par_min / maxf(validos, 1)
	var media_player: float = suma_al_player / maxf(validos, 1)
	var pct_solape: float = 100.0 * con_solape / maxf(validos, 1)
	var pct_inv: float = 100.0 * inversiones / maxf(muestras_v, 1)
	print("  fotogramas válidos %d · par más cercano: media %.1f px, %.0f %% por debajo de 24 px · distancia media al Player %.1f px" % [
		validos, media_par, pct_solape, media_player
	])
	print("  inversiones de sentido a velocidad > 50 px/s: %d (%.0f %% de %d) · golpes recibidos %d" % [
		inversiones, pct_inv, muestras_v, golpes.size()
	])
	_assert("[RT-19] el escenario es válido (≥ 60 fotogramas con los tres persiguiendo: %d)" % validos, validos >= 60)
	_assert("[RT-19] no se funden: par más cercano de media ≥ 24 px (%.1f)" % media_par, media_par >= 24.0)
	_assert("[RT-19] casi nunca se solapan: ≤ 10 %% de fotogramas con un par a < 24 px (%.0f %%)" % pct_solape, pct_solape <= 10.0)
	_assert("[RT-19] rodean al Player en vez de pisar su centro (≥ 30 px de media: %.1f)" % media_player, media_player >= 30.0)
	_assert("[RT-23] no vibran: ≤ 5 %% de inversiones de sentido (%.0f %%)" % pct_inv, pct_inv <= 5.0)
	_assert("[RT-19] siguen golpeando desde ahí (%d golpes)" % golpes.size(), golpes.size() >= 3)
	await _desmontar(main)


## La distancia de contacto no puede frenar la persecución de un Player que huye.
func _caso_huida() -> void:
	print("\n=== RT-19 · un Hostilidad persigue a un Player que huye ===")
	var m: Array = await _montar()
	var main: Node = m[0]
	var player: Node2D = m[1]
	var inf: CharacterBody2D = _uno_solo(m[2], "hostilidad")
	_aguante(player)
	var inicio: Vector2 = _franja_libre(inf, 320.0, 30.0)
	player.global_position = inicio + Vector2(100.0, 0.0)
	inf.global_position = inicio
	inf.set("_mirada", Vector2.RIGHT)  # que lo tenga en el cono y lo siga viendo
	inf.set("_ultima_posicion_conocida", player.global_position)
	inf.set("_tiene_memoria", true)
	inf.agitacion = 1.0
	inf.cambiar_estado(inf.Estado.PERSECUCION)
	InputManager.set_joystick_vector(Vector2.RIGHT)
	var t: float = 0.0
	var suma_v: float = 0.0
	var n_v: int = 0
	var previa: Vector2 = inf.global_position
	while t < 0.9:
		await get_tree().physics_frame
		t += _dt
		var v: float = inf.global_position.distance_to(previa) / _dt
		previa = inf.global_position
		if t > 0.3 and inf.global_position.distance_to(player.global_position) > 60.0 and inf.estado_actual() == inf.Estado.PERSECUCION:
			suma_v += v
			n_v += 1
	InputManager.set_joystick_vector(Vector2.ZERO)
	var media: float = suma_v / maxf(n_v, 1)
	print("  velocidad media persiguiendo a más de 60 px: %.0f px/s (speed %.0f) en %d fotogramas" % [media, inf.speed, n_v])
	_assert("[RT-19] la persecución de un Player que huye no se frena (≥ 90 % de speed)", n_v >= 10 and media >= inf.speed * 0.9)
	await _desmontar(main)


# --- RT-22 --------------------------------------------------------------------

## El Player se dibuja siempre debajo de los infectados (antes que ellos en el
## árbol de World), en la primera vida y después de reaparecer.
func _caso_orden_de_dibujo() -> void:
	print("\n=== RT-22 · orden de dibujo antes y después de reaparecer ===")
	var m: Array = await _montar()
	var main: Node = m[0]
	var world: Node = main.get_node("World")
	var infectados: Array[Node] = m[2]
	var vida1: bool = _player_debajo(world, infectados)
	print("  vida 1: Player en %d, infectados en %s" % [world.get_node("Player").get_index(), str(infectados.map(func(n: Node) -> int: return n.get_index()))])
	# Muere y reaparece.
	var viejo: Node = world.get_node("Player")
	viejo.get_node("HealthComponent").take_damage(1000000.0)
	while world.get_node_or_null("Player") == null or world.get_node("Player") == viejo:
		await get_tree().physics_frame
	await get_tree().physics_frame
	var vida2: bool = _player_debajo(world, infectados)
	print("  vida 2: Player en %d, infectados en %s" % [world.get_node("Player").get_index(), str(infectados.map(func(n: Node) -> int: return n.get_index()))])
	_assert("[RT-22] vida 1: el Player se dibuja debajo de los infectados", vida1)
	_assert("[RT-22] vida 2: sigue debajo después de reaparecer", vida2)
	await _desmontar(main)


func _player_debajo(world: Node, infectados: Array[Node]) -> bool:
	var p: int = world.get_node("Player").get_index()
	return infectados.all(func(n: Node) -> bool: return n.get_index() > p)


# --- Caza terminada ------------------------------------------------------------

## Dos Hostilidad persiguen al Player y un tercero está en Rutina lejos. Al
## morir el Player, los dos perseguidores olvidan el sitio y pasan a la calma
## (Alerta sin memoria); el tercero no cambia.
func _caso_caza_terminada() -> void:
	print("
=== Caza terminada · al morir el Player, los que lo cazaban se calman ===")
	var m: Array = await _montar()
	var main: Node = m[0]
	var world: Node = main.get_node("World")
	var player: Node2D = m[1]
	var infectados: Array[Node] = m[2]
	var centro: Vector2 = _suelo_abierto(infectados[0], 100.0)
	player.global_position = centro
	for i in 2:
		var inf: CharacterBody2D = infectados[i]
		inf.set_profile(load("res://Resources/Infected/perfil_hostilidad.tres"))
		inf.global_position = centro + Vector2.from_angle(i * PI) * 45.0
		inf.set("_ultima_posicion_conocida", centro)
		inf.set("_tiene_memoria", true)
		inf.agitacion = 1.0
		inf.cambiar_estado(inf.Estado.PERSECUCION)
	var tercero: CharacterBody2D = infectados[2]
	tercero.cambiar_estado(tercero.Estado.RUTINA)
	tercero.agitacion = 0.0
	await get_tree().physics_frame
	player.get_node("HealthComponent").take_damage(1000000.0)
	for f in 3:
		await get_tree().physics_frame
	var cazadores: Array = [infectados[0], infectados[1]]
	var estados: Array = cazadores.map(func(n: Node) -> int: return n.estado_actual())
	var memorias: Array = cazadores.map(func(n: Node) -> bool: return n.tiene_memoria())
	print("  cazadores: estados %s, memoria %s · tercero: estado %d" % [str(estados), str(memorias), tercero.estado_actual()])
	_assert("[caza terminada] los que lo perseguían olvidan el sitio", not memorias.has(true))
	_assert("[caza terminada] y pasan a su fase de calma (Alerta)", estados.all(func(e: int) -> bool: return e == infectados[0].Estado.ALERTA))
	_assert("[caza terminada] el que no cazaba no cambia (sigue en Rutina)", tercero.estado_actual() == tercero.Estado.RUTINA)
	await _desmontar(main)

