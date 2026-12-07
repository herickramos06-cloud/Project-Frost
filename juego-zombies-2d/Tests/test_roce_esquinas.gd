extends Node
## Medición sobre main.tscn: infectados que se quedan rozando un muro.
## Un «roce» es un tramo en el que el infectado QUIERE moverse (pide un rumbo no
## nulo) pero avanza a menos de la mitad de la velocidad que pide, durante al
## menos DURACION_MINIMA. Es lo que se ve como «se pega al muro y avanza muy
## lento». Las paradas que decide la conducta (pausas) no cuentan.
##
## Partidas largas con los tres infectados merodeando (el Player fuera del grupo:
## nadie persigue a nadie) para cada fase, con varias semillas.
##
##   godot --headless --fixed-fps 60 res://Tests/test_roce_esquinas.tscn

const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")
const PERFILES: Array[String] = ["alteracion", "hostilidad", "adaptacion"]
const SEMILLAS: Array[int] = [1, 2, 3, 4, 5]
const DURACION_PARTIDA: float = 90.0
## Por debajo de esta fracción de la velocidad pedida se considera que roza.
const FRACCION_LENTA: float = 0.5
## Tramos más cortos no se ven: arrancar, girar en una esquina.
const DURACION_MINIMA: float = 0.25
## Lo que se considera aceptable: un roce más largo ya se ve torpe.
const DURACION_ACEPTABLE: float = 0.5

var _passed: int = 0
var _failed: int = 0
var _episodios: Array[Dictionary] = []
var _tiempo_moviendose: float = 0.0


func _ready() -> void:
	for perfil in PERFILES:
		for semilla in SEMILLAS:
			await _partida(perfil, semilla)
	_resumen()
	get_tree().quit(1 if _failed > 0 else 0)


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


func _partida(perfil: String, semilla: int) -> void:
	seed(semilla)
	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().physics_frame
	for p in get_tree().get_nodes_in_group(&"player"):
		p.remove_from_group(&"player")
	var infectados: Array[Node] = get_tree().get_nodes_in_group(&"infected")
	for inf in infectados:
		inf.set_profile(load("res://Resources/Infected/perfil_%s.tres" % perfil))
	while not infectados.all(func(n: Node) -> bool: return n.get("_navigation_started")):
		await get_tree().physics_frame
	var mapa: RID = (infectados[0].get_node("NavigationAgent2D") as NavigationAgent2D).get_navigation_map()

	var dt: float = 1.0 / float(Engine.physics_ticks_per_second)
	var previa: Dictionary = {}
	var abierto: Dictionary = {}   # infectado -> episodio en curso
	for inf in infectados:
		previa[inf] = (inf as Node2D).global_position

	var t: float = 0.0
	var antes: int = _episodios.size()
	while t < DURACION_PARTIDA:
		await get_tree().physics_frame
		t += dt
		for inf in infectados:
			var n: CharacterBody2D = inf
			var pos: Vector2 = n.global_position
			var v_real: float = pos.distance_to(previa[inf]) / dt
			previa[inf] = pos
			var rumbo: Vector2 = n.get("_rumbo")
			var v_pedida: float = n.get("_velocidad_actual")
			var quiere: bool = not rumbo.is_zero_approx() and v_pedida > 0.0
			if quiere:
				_tiempo_moviendose += dt
			var roza: bool = quiere and v_real < v_pedida * FRACCION_LENTA
			if roza:
				if not abierto.has(inf):
					abierto[inf] = _abrir(n, mapa, perfil, semilla, t)
				var ep: Dictionary = abierto[inf]
				ep.duracion += dt
				ep.suma_v += v_real
				ep.fotogramas += 1
			elif abierto.has(inf):
				var ep: Dictionary = abierto[inf]
				abierto.erase(inf)
				if ep.duracion >= DURACION_MINIMA:
					_episodios.append(ep)
	print("  %s · semilla %d: %d roces de ≥ %.2f s en %.0f s × %d infectados" % [
		perfil, semilla, _episodios.size() - antes, DURACION_MINIMA, DURACION_PARTIDA, infectados.size()
	])
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## Fotografía del momento en que empieza a rozar.
func _abrir(n: CharacterBody2D, mapa: RID, perfil: String, semilla: int, t: float) -> Dictionary:
	var pos: Vector2 = n.global_position
	var rumbo: Vector2 = n.get("_rumbo")
	var agente: NavigationAgent2D = n.get_node("NavigationAgent2D")
	var ruta: PackedVector2Array = agente.get_current_navigation_path()
	var indice: int = agente.get_current_navigation_path_index()
	var siguiente: Vector2 = ruta[indice] if indice >= 0 and indice < ruta.size() else pos
	var normal: Vector2 = Vector2.ZERO
	for i in n.get_slide_collision_count():
		normal += n.get_slide_collision(i).get_normal()
	if not normal.is_zero_approx():
		normal = normal.normalized()
	var separacion: Vector2 = n.call("_separation")
	return {
		"perfil": perfil, "semilla": semilla, "t": t, "duracion": 0.0, "suma_v": 0.0, "fotogramas": 0,
		"estado": ["RUT", "ALE", "PER", "BUS"][n.estado_actual()],
		"pos": pos,
		"v_pedida": float(n.get("_velocidad_actual")),
		"fuera_de_malla": NavigationServer2D.map_get_closest_point(mapa, pos).distance_to(pos),
		"choca": n.get_slide_collision_count() > 0,
		"normal": normal,
		"empuje_contra_muro": -rumbo.dot(normal) if not normal.is_zero_approx() else 0.0,
		"separacion": separacion.length(),
		"a_siguiente": pos.distance_to(siguiente),
		"puntos_ruta": ruta.size() - indice,
		"a_destino": pos.distance_to(Vector2(n.get("_destino"))),
	}


func _resumen() -> void:
	print("\n=== ROCE CON ESQUINAS · %d episodios ===" % _episodios.size())
	if _episodios.is_empty():
		_assert("ningún roce de más de %.1f s" % DURACION_ACEPTABLE, true)
		return
	_episodios.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.duracion > b.duracion)
	var total: float = 0.0
	var largos: int = 0
	var con_choque: int = 0
	var fuera: int = 0
	var con_separacion: int = 0
	var por_estado: Dictionary = {}
	var por_zona: Dictionary = {}
	for ep in _episodios:
		total += ep.duracion
		if ep.duracion > DURACION_ACEPTABLE:
			largos += 1
		if ep.choca:
			con_choque += 1
		if ep.fuera_de_malla > 1.0:
			fuera += 1
		if ep.separacion > 15.0:
			con_separacion += 1
		por_estado[ep.estado] = por_estado.get(ep.estado, 0) + 1
		var zona: Vector2i = Vector2i(int(ep.pos.x / 64.0), int(ep.pos.y / 64.0))
		por_zona[zona] = por_zona.get(zona, 0) + 1
	var n: int = _episodios.size()
	print("  tiempo rozando: %.1f s de %.1f s moviéndose (%.1f %%)" % [total, _tiempo_moviendose, 100.0 * total / _tiempo_moviendose])
	print("  más largos de %.1f s: %d · el más largo: %.2f s" % [DURACION_ACEPTABLE, largos, _episodios[0].duracion])
	print("  chocando con un muro al empezar: %d de %d (%.0f %%)" % [con_choque, n, 100.0 * con_choque / n])
	print("  con el centro fuera de la malla (> 1 px): %d de %d (%.0f %%)" % [fuera, n, 100.0 * fuera / n])
	print("  con separación de un compañero > 15 px/s: %d de %d" % [con_separacion, n])
	print("  por estado: %s" % str(por_estado))
	var zonas: Array = por_zona.keys()
	zonas.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return por_zona[a] > por_zona[b])
	var top: Array[String] = []
	for z in zonas.slice(0, 6):
		top.append("(%d-%d, %d-%d): %d" % [z.x * 64, z.x * 64 + 64, z.y * 64, z.y * 64 + 64, por_zona[z]])
	print("  zonas con más roces: %s" % ", ".join(top))
	print("  los 12 más largos:")
	for ep in _episodios.slice(0, 12):
		print("    %.2f s · %s s%d t=%.1f · %s · pos (%.0f,%.0f) · v %.0f de %.0f · fuera de malla %.1f px · choca %s · empuje contra muro %.2f · separación %.0f · a siguiente punto %.0f px (%d puntos) · a destino %.0f px" % [
			ep.duracion, ep.perfil, ep.semilla, ep.t, ep.estado, ep.pos.x, ep.pos.y,
			ep.suma_v / maxf(ep.fotogramas, 1), ep.v_pedida, ep.fuera_de_malla, str(ep.choca),
			ep.empuje_contra_muro, ep.separacion, ep.a_siguiente, ep.puntos_ruta, ep.a_destino
		])
	_assert("ningún roce de más de %.1f s (%d)" % [DURACION_ACEPTABLE, largos], largos == 0)
