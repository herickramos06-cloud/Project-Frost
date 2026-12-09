extends Node
## Test de integración real sobre main.tscn para el lote «IA y fichas de las
## fases» de la auditoría profunda del 2026-12-08:
##   RT-32  Los perfiles se validan al aplicarse: un valor absurdo se sustituye
##          por uno seguro y se avisa, en vez de romper la IA en silencio.
##   RT-14  Con daño ≤ 0 el infectado ni intenta atacar.
##   RT-33  El techo max_estado = 0 («sólo Rutina») se respeta.
##   RT-41  Aviso si search_duration se come la fase visible de calma.
##   RT-42  Aviso si la llegada de la Búsqueda alcanza el close_radius.
##   RT-46  Metadatos de fase de los marcadores: «profile», «perfil» o «fase»,
##          sin importar mayúsculas, espacios ni StringName; lo desconocido avisa.
##   RT-26  Marcadores dentro de un muro o fuera del mapa se detectan.
##   RT-48  Una holgura de malla de menos de 2 px se detecta.
##   RT-47  El suelo no tiene celdas de fuentes del TileSet que no existen, y el
##          horneado nunca cuenta una así como pisable.
##   RT-49  Si las capas de tiles se desplazan, la malla se desplaza con ellas.
##   RT-25  La Búsqueda ronda el sitio donde te perdió (decisión: anclada).
##
##   godot --headless --fixed-fps 60 res://Tests/test_perfiles_y_marcadores.tscn

const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")
const HOSTILIDAD: InfectedProfile = preload("res://Resources/Infected/perfil_hostilidad.tres")
const PERFILES: Array[String] = ["alteracion", "hostilidad", "adaptacion"]

var _passed: int = 0
var _failed: int = 0
var _dt: float = 1.0 / 60.0


func _ready() -> void:
	seed(20261208)
	_dt = 1.0 / float(Engine.physics_ticks_per_second)
	await _caso_validacion_perfil()
	await _caso_dano_cero()
	await _caso_techo_cero()
	await _caso_avisos_de_perfil()
	await _caso_marcadores_de_fase()
	await _caso_marcadores_de_aparicion()
	await _caso_holgura()
	await _caso_celdas_huerfanas()
	await _caso_capas_desplazadas()
	await _caso_busqueda_anclada()
	print("\n=== RESUMEN INTEGRACION PERFILES-MARCADORES: %d PASS, %d FAIL ===" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


func _montar() -> Array:
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	var infectados: Array[Node] = get_tree().get_nodes_in_group(&"infected")
	while not infectados.all(func(n: Node) -> bool: return n.get("_navigation_started")):
		await get_tree().physics_frame
	return [main, main.get_node("World"), main.get_node("World/Player"), infectados]


func _desmontar(main: Node) -> void:
	InputManager.set_joystick_vector(Vector2.ZERO)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _uno_solo(infectados: Array[Node]) -> CharacterBody2D:
	var inf: CharacterBody2D = infectados[0]
	for otro in infectados:
		if otro != inf:
			otro.queue_free()
	return inf


## Un punto en suelo abierto con un círculo libre de `radio` px.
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
	return Vector2.ZERO


# --- RT-32 ---------------------------------------------------------------------

func _caso_validacion_perfil() -> void:
	print("\n=== RT-32 · un perfil con valores absurdos ===")
	var m: Array = await _montar()
	var inf: CharacterBody2D = _uno_solo(m[3])
	var malo: InfectedProfile = HOSTILIDAD.duplicate()
	malo.attack_cooldown = 0.0
	malo.damage_amount = NAN
	malo.agitacion_decaimiento = 0.0
	malo.speed = -5.0
	malo.search_duration = INF
	malo.vision_radius = NAN
	malo.wander_pause = -1.0
	inf.set_profile(malo)
	print("  cooldown %.3f · daño %s · decaimiento %.3f · speed %.0f · búsqueda %s · visión %s · pausa %.2f" % [
		inf.attack_cooldown, str(inf.damage_amount), inf.agitacion_decaimiento, inf.speed,
		str(inf.search_duration), str(inf.vision_radius), inf.wander_pause
	])
	_assert("[RT-32] cooldown ≤ 0 se sustituye (≥ 0,05 s)", inf.attack_cooldown >= 0.05)
	_assert("[RT-32] daño NaN se sustituye por un número finito ≥ 0", is_finite(inf.damage_amount) and inf.damage_amount >= 0.0)
	_assert("[RT-32] decaimiento 0 se sustituye (> 0)", inf.agitacion_decaimiento > 0.0)
	_assert("[RT-32] velocidad negativa se sustituye (≥ 0)", inf.speed >= 0.0)
	_assert("[RT-32] búsqueda INF y visión NaN se sustituyen", is_finite(inf.search_duration) and is_finite(inf.vision_radius))
	_assert("[RT-32] pausa negativa se sustituye (≥ 0)", inf.wander_pause >= 0.0)
	_assert("[RT-32] el perfil compartido no se modifica", malo.attack_cooldown == 0.0 and HOSTILIDAD.attack_cooldown == 1.0)
	var bueno_ok: bool = true
	for nombre in PERFILES:
		var p: InfectedProfile = load("res://Resources/Infected/perfil_%s.tres" % nombre)
		inf.set_profile(p)
		bueno_ok = bueno_ok and inf.attack_cooldown == p.attack_cooldown and inf.speed == p.speed and inf.agitacion_decaimiento == p.agitacion_decaimiento
	_assert("[RT-32] los tres perfiles reales se aplican tal cual", bueno_ok)
	await _desmontar(m[0])


# --- RT-14 ---------------------------------------------------------------------

func _caso_dano_cero() -> void:
	print("\n=== RT-14 · daño 0: ni intenta atacar ===")
	var m: Array = await _montar()
	var player: Node2D = m[2]
	var inf: CharacterBody2D = _uno_solo(m[3])
	var sin_dano: InfectedProfile = HOSTILIDAD.duplicate()
	sin_dano.damage_amount = 0.0
	inf.set_profile(sin_dano)
	var centro: Vector2 = _suelo_abierto(inf, 100.0)
	var golpes: Array = []
	player.get_node("HealthComponent").health_changed.connect(func(_c: float, _m: float) -> void: golpes.append(true))
	var t: float = 0.0
	var podia: bool = false
	while t < 2.0:
		inf.global_position = centro
		inf.agitacion = 0.9
		if inf.estado_actual() == inf.Estado.RUTINA:
			inf.cambiar_estado(inf.Estado.ALERTA)
		player.global_position = centro + Vector2(40.0, 0.0)
		await get_tree().physics_frame
		podia = podia or inf.call("_puede_golpear", player)
		t += _dt
	print("  golpes %d · alguna vez «puede golpear»: %s" % [golpes.size(), str(podia)])
	_assert("[RT-14] con daño 0 no golpea ni lo intenta", golpes.is_empty() and not podia)
	await _desmontar(m[0])


# --- RT-33 ---------------------------------------------------------------------

func _caso_techo_cero() -> void:
	print("\n=== RT-33 · techo max_estado = 0 («sólo Rutina») ===")
	var m: Array = await _montar()
	var player: Node2D = m[2]
	var inf: CharacterBody2D = _uno_solo(m[3])
	var dormido: InfectedProfile = HOSTILIDAD.duplicate()
	dormido.max_estado = 0
	inf.set_profile(dormido)
	var centro: Vector2 = _suelo_abierto(inf, 100.0)
	var golpes: Array = []
	player.get_node("HealthComponent").health_changed.connect(func(_c: float, _m: float) -> void: golpes.append(true))
	var estados: Dictionary = {}
	var t: float = 0.0
	var lado: float = 1.0
	while t < 2.0:
		inf.global_position = centro
		# El Player se mueve a 40 px: dentro del alcance a quemarropa y del golpe.
		player.global_position = centro + Vector2(40.0, 0.0).rotated(t * 2.0)
		InputManager.set_joystick_vector(Vector2.RIGHT * lado)
		lado = -lado
		await get_tree().physics_frame
		estados[inf.estado_actual()] = true
		t += _dt
	InputManager.set_joystick_vector(Vector2.ZERO)
	print("  estados vistos: %s · golpes %d" % [str(estados.keys()), golpes.size()])
	_assert("[RT-33] con techo 0 nunca sale de Rutina", estados.keys() == [inf.Estado.RUTINA])
	_assert("[RT-33] con techo 0 no golpea", golpes.is_empty())
	await _desmontar(m[0])


# --- RT-41, RT-42 y la velocidad frente a DISTANCIA_PUNTO_RUTA -----------------

func _caso_avisos_de_perfil() -> void:
	print("\n=== RT-41 / RT-42 · avisos de incoherencia del perfil ===")
	var m: Array = await _montar()
	var inf: CharacterBody2D = _uno_solo(m[3])
	var limpios: bool = true
	for nombre in PERFILES:
		var avisos: Array = inf.call("_avisos_de_perfil", load("res://Resources/Infected/perfil_%s.tres" % nombre))
		if not avisos.is_empty():
			print("  %s: %s" % [nombre, str(avisos)])
		limpios = limpios and avisos.is_empty()
	_assert("[avisos] los tres perfiles reales no dan ningún aviso", limpios)

	var sin_calma: InfectedProfile = HOSTILIDAD.duplicate()
	sin_calma.search_duration = 13.0  # 1/0,08 = 12,5 s: la calma desaparece
	var a41: Array = inf.call("_avisos_de_perfil", sin_calma)
	print("  search_duration 13: %s" % str(a41))
	_assert("[RT-41] avisa si search_duration se come la calma", a41.size() == 1)

	var miope: InfectedProfile = HOSTILIDAD.duplicate()
	miope.close_radius = 50.0  # la Búsqueda se para a 60 px: quedarse quieto salvaría
	var a42: Array = inf.call("_avisos_de_perfil", miope)
	print("  close_radius 50: %s" % str(a42))
	_assert("[RT-42] avisa si la llegada de la Búsqueda alcanza el close_radius", a42.size() == 1)

	var rapido: InfectedProfile = HOSTILIDAD.duplicate()
	rapido.speed = 600.0  # 10 px por fotograma > DISTANCIA_PUNTO_RUTA (8)
	var av: Array = inf.call("_avisos_de_perfil", rapido)
	print("  speed 600: %s" % str(av))
	_assert("[DISTANCIA_PUNTO_RUTA] avisa si una velocidad la deja corta", av.size() == 1)
	await _desmontar(m[0])


# --- RT-46 ---------------------------------------------------------------------

func _caso_marcadores_de_fase() -> void:
	print("\n=== RT-46 · metadatos de fase en los marcadores ===")
	var m: Array = await _montar()
	var world: Node = m[1]
	var casos: Array = [
		["perfil", "adaptacion", "perfil_adaptacion.tres"],
		["profile", "Alteracion ", "perfil_alteracion.tres"],
		["fase", &"HOSTILIDAD", "perfil_hostilidad.tres"],
		["fase", "Adaptación", "perfil_adaptacion.tres"],
	]
	var todos: bool = true
	for c in casos:
		var marcador := Marker2D.new()
		marcador.set_meta(c[0], c[1])
		var p: InfectedProfile = world.call("_resolver_perfil_para_marcador", marcador)
		var ok: bool = p != null and p.resource_path.get_file() == c[2]
		print("  %s = %s → %s" % [c[0], var_to_str(c[1]), p.resource_path.get_file() if p else "null"])
		todos = todos and ok
		marcador.free()
	_assert("[RT-46] «perfil», mayúsculas, espacios, tildes y StringName se entienden", todos)
	_assert("[RT-46] una errata se reconoce como desconocida (y se avisa)", world.call("_perfil_por_nombre", "hostilida") == null)
	await _desmontar(m[0])


# --- RT-26 ---------------------------------------------------------------------

func _caso_marcadores_de_aparicion() -> void:
	print("\n=== RT-26 · marcadores de aparición ===")
	var m: Array = await _montar()
	var world: Node = m[1]
	var malos: Array = [Vector2(862, 52), Vector2(1456, 880), Vector2(862, 14)]
	var detectados: bool = true
	for p in malos:
		var problema: String = world.call("_problema_de_marcador", p, 24.0)
		print("  %s → %s" % [str(p), problema if problema != "" else "sin problema"])
		detectados = detectados and problema != ""
	_assert("[RT-26] un marcador dentro de un muro o fuera del mapa se detecta", detectados)
	var reales: bool = world.call("_problema_de_marcador", world.get_node("PlayerSpawn").global_position, 26.0) == ""
	for marcador in world.get_node("InfectedSpawns").get_children():
		var problema: String = world.call("_problema_de_marcador", marcador.global_position, 24.0)
		if problema != "":
			print("  %s: %s" % [marcador.name, problema])
		reales = reales and problema == ""
	_assert("[RT-26] los marcadores reales del mapa son válidos (Spawn1 ya no toca el muro)", reales)
	await _desmontar(m[0])


# --- RT-48 ---------------------------------------------------------------------

func _caso_holgura() -> void:
	print("\n=== RT-48 · holgura de la malla ===")
	var m: Array = await _montar()
	var world: Node = m[1]
	var r24: bool = world.call("_holgura_suficiente", 24.0)
	var r25: bool = world.call("_holgura_suficiente", 25.0)
	var r26: bool = world.call("_holgura_suficiente", 26.0)
	print("  radio 24 → %s · 25 → %s · 26 → %s" % [str(r24), str(r25), str(r26)])
	_assert("[RT-48] el cuerpo actual (24 px, 2 px de holgura) es suficiente", r24)
	_assert("[RT-48] 25 y 26 px (holgura < 2) se detectan", not r25 and not r26)
	await _desmontar(m[0])


# --- RT-25 ---------------------------------------------------------------------

## Un Hostilidad te pierde a 150 px; tras llegar al punto, debe rondarlo durante
## la búsqueda: casi siempre a menos de su vision_radius de él.
func _caso_busqueda_anclada() -> void:
	print("\n=== RT-25 · la Búsqueda ronda donde te perdió ===")
	var resultados: Array[String] = []
	var dentro_total: int = 0
	var total: int = 0
	var max_lejos: float = 0.0
	var validas: int = 0
	for semilla in [1, 2, 3, 4]:
		seed(semilla)
		var m: Array = await _montar()
		for p in get_tree().get_nodes_in_group(&"player"):
			p.remove_from_group(&"player")
		var inf: CharacterBody2D = _uno_solo(m[3])
		inf.set_profile(HOSTILIDAD)
		var centro: Vector2 = _suelo_abierto(inf, 100.0)
		inf.global_position = centro + Vector2(-90.0, 0.0)
		var memoria: Vector2 = centro + Vector2(60.0, 0.0)
		inf.set("_ultima_posicion_conocida", memoria)
		inf.set("_tiene_memoria", true)
		inf.agitacion = 1.0
		inf.cambiar_estado(inf.Estado.BUSQUEDA)
		var dentro: int = 0
		var n: int = 0
		var lejos: float = 0.0
		while inf.estado_actual() == inf.Estado.BUSQUEDA:
			await get_tree().physics_frame
			if inf.get("_ya_en_la_memoria"):
				var d: float = inf.global_position.distance_to(memoria)
				n += 1
				if d <= inf.vision_radius + 32.0:
					dentro += 1
				lejos = maxf(lejos, d)
		resultados.append("semilla %d: %d %% dentro, máx. %.0f px" % [semilla, int(100.0 * dentro / maxf(n, 1)), lejos])
		dentro_total += dentro
		total += n
		if n > 0:
			validas += 1
		max_lejos = maxf(max_lejos, lejos)
		await _desmontar(m[0])
	var pct: float = 100.0 * dentro_total / maxf(total, 1)
	print("  " + " · ".join(resultados))
	_assert("[RT-25] escenario válido: llega al punto en las 4 semillas (%d)" % validas, validas == 4)
	_assert("[RT-25] ronda el sitio: ≥ 95 %% del tiempo a menos de vision_radius + 32 px (%.0f %%)" % pct, pct >= 95.0)
	_assert("[RT-25] nunca se va lejos: máximo ≤ vision_radius + 80 px (%.0f px)" % max_lejos, max_lejos <= HOSTILIDAD.vision_radius + 80.0)


# --- RT-47 ---------------------------------------------------------------------

func _caso_celdas_huerfanas() -> void:
	print("
=== RT-47 · celdas del suelo de fuentes inexistentes ===")
	var m: Array = await _montar()
	var world: Node = m[1]
	var ground: TileMapLayer = world.get_node("Ground")
	var walls: TileMapLayer = world.get_node("Walls")
	var huerfanas: int = 0
	for celda in ground.get_used_cells():
		if not ground.tile_set.has_source(ground.get_cell_source_id(celda)):
			huerfanas += 1
	var rect_suelo: Rect2i = ground.get_used_rect()
	var rect_muros: Rect2i = walls.get_used_rect()
	print("  celdas del suelo %d, huérfanas %d · rectángulo del suelo %s · de los muros %s" % [
		ground.get_used_cells().size(), huerfanas, str(rect_suelo), str(rect_muros)
	])
	_assert("[RT-47] el suelo no tiene celdas de fuentes que no existen (%d)" % huerfanas, huerfanas == 0)
	_assert("[RT-47] el suelo no se sale del rectángulo de los muros", rect_muros.encloses(rect_suelo))
	# La guardia del horneado: una celda de una fuente inexistente nunca es pisable.
	var prueba := TileMapLayer.new()
	prueba.tile_set = ground.tile_set
	prueba.set_cell(Vector2i(500, 500), 7, Vector2i.ZERO)
	var vacia := TileMapLayer.new()
	vacia.tile_set = walls.tile_set
	var pisable: bool = world.get_node("Navigation").call("_es_pisable", prueba, vacia, Vector2i(500, 500))
	print("  celda de la fuente 7 (inexistente) pisable: %s" % str(pisable))
	_assert("[RT-47] el horneado no cuenta como pisable una celda de una fuente inexistente", not pisable)
	prueba.free()
	vacia.free()
	await _desmontar(m[0])


# --- RT-49 ---------------------------------------------------------------------

## Las capas Ground y Walls se desplazan 16 px a la derecha (el nodo Navigation
## no): la malla horneada tiene que desplazarse lo mismo, o dejará de coincidir
## con los muros.
func _caso_capas_desplazadas() -> void:
	print("
=== RT-49 · capas de tiles desplazadas ===")
	var normal := MAIN_SCENE.instantiate()
	add_child(normal)
	await get_tree().physics_frame
	var antes: PackedVector2Array = normal.get_node("World/Navigation").navigation_polygon.get_vertices()
	normal.queue_free()
	await get_tree().process_frame
	var movido := MAIN_SCENE.instantiate()
	for capa in ["World/Ground", "World/Walls"]:
		(movido.get_node(capa) as Node2D).position += Vector2(16, 0)
	add_child(movido)
	await get_tree().physics_frame
	var despues: PackedVector2Array = movido.get_node("World/Navigation").navigation_polygon.get_vertices()
	var coincide: bool = antes.size() == despues.size() and antes.size() > 0
	for i in mini(antes.size(), despues.size()):
		coincide = coincide and despues[i].is_equal_approx(antes[i] + Vector2(16, 0))
	print("  vértices %d → %d · primero %s → %s" % [antes.size(), despues.size(), str(antes[0]) if antes.size() > 0 else "-", str(despues[0]) if despues.size() > 0 else "-"])
	_assert("[RT-49] la malla se desplaza con las capas (+16 px en x)", coincide)
	movido.queue_free()
	await get_tree().process_frame

