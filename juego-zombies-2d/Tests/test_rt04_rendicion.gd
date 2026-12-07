extends Node
## Test de integración real sobre main.tscn para RT-04.
## Mide qué hace un infectado DESPUÉS de rendirse (fin de `search_duration`) y
## comprueba la conducta que eligió el desarrollador, la opción (d):
##   1. Se rinde cuando se agota `search_duration`, ni antes ni después.
##   2. Al rendirse olvida dónde te vio.
##   3. La agitación que le queda se gasta en Alerta deambulando nervioso: se le
##      ve calmarse, y esa fase dura lo que tarda en vaciarse el medidor.
##   4. En Alerta nunca se para más que una pausa nerviosa, y después de rendirse
##      ninguna parada pasa de la que se encadena al calmarse en mitad de una.
##   5. Acaba en Rutina.
##
## Se ejecuta como escena principal; `--fixed-fps 60` lo hace ir más rápido que
## el tiempo real sin alterar el paso de física:
##   godot --headless --fixed-fps 60 res://Tests/test_rt04_rendicion.tscn
## Con otra semilla, para comprobar que no depende del azar:
##   godot --headless --fixed-fps 60 res://Tests/test_rt04_rendicion.tscn -- --semilla=7

const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")
const PERFILES: Array[String] = ["hostilidad", "adaptacion"]
const NOMBRES_ESTADO: Array[String] = ["RUTINA", "ALERTA", "PERSECUCION", "BUSQUEDA"]

## Segundos que se observa al infectado tras rendirse. Cubre la fase de
## calmarse más larga (Adaptación: 1/0,03 − 20 ≈ 13,3 s) y unos segundos de Rutina.
const VENTANA_TRAS_RENDIRSE: float = 18.0
## Distancia a la que se coloca el punto recordado, para que la búsqueda tenga
## que correr hasta él y luego rondar.
const DISTANCIA_MEMORIA: float = 150.0
## Cuánto puede quedar separado de la malla un infectado recién nacido: un tile.
## La malla está encogida 26 px contra los muros, así que un marcador pegado a
## uno queda unos píxeles fuera de ella.
const MARGEN_MALLA: float = 32.0
## Margen de unos fotogramas sobre la parada más larga que la conducta puede
## decidir: la pausa · 1,2, más un `repath_interval` (al acabar la pausa, el
## destino nuevo tarda hasta ese intervalo en llegar al agente y mientras tanto
## no echa a andar). Cubre los fotogramas de llegada a cada punto.
const MARGEN_PARADA: float = 0.1
## Tolerancia sobre los tiempos previstos (rendirse, calmarse): unos fotogramas.
const TOLERANCIA_TIEMPO: float = 0.1
## Semilla fija para que el recorrido sea reproducible. Se puede cambiar con
## `-- --semilla=N` para comprobar que el resultado no depende del azar.
const SEMILLA: int = 20261202

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	var semilla: int = _semilla()
	print("Semilla: %d" % semilla)
	seed(semilla)
	for nombre in PERFILES:
		await _medir_perfil(nombre)
	print("\n=== RESUMEN INTEGRACION RT-04: %d PASS, %d FAIL ===" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


## La malla está dentro del mapa cuando la consulta devuelve un punto bajo los
## pies del infectado, que nace sobre suelo pisable, y no el (0, 0) del mapa vacío.
## Antes de que arranque su navegación no se pregunta: el mapa aún no se ha
## sincronizado nunca y la consulta sólo daría un error.
func _malla_lista(inf: Node2D, mapa: RID) -> bool:
	if not inf.get("_navigation_started"):
		return false
	var punto: Vector2 = NavigationServer2D.map_get_closest_point(mapa, inf.global_position)
	return punto.distance_to(inf.global_position) <= MARGEN_MALLA


## Un punto sobre la malla a `distancia` exacta del infectado. Prueba ocho rumbos
## y se queda con el primero que la malla devuelve intacto, es decir, que ya era
## navegable. Si ninguno lo es, devuelve el (0, 0) y la aserción lo delata.
func _punto_navegable(inf: Node2D, mapa: RID, distancia: float) -> Vector2:
	for k in 8:
		var tanteo: Vector2 = inf.global_position + Vector2.from_angle(k * TAU / 8.0) * distancia
		var punto: Vector2 = NavigationServer2D.map_get_closest_point(mapa, tanteo)
		if punto.distance_to(tanteo) < 1.0:
			return punto
	return Vector2.ZERO


## Si la conducta ha decidido no moverse: el rumbo que pide a la navegación es
## nulo (pausa de merodeo, sin destino o plantado al llegar). Se mide la decisión
## y no el desplazamiento a propósito: un infectado que roza una esquina y avanza
## despacio quiere moverse, y ese es otro problema, de navegación, no de RT-04.
func _parado_por_decision(inf: Node2D) -> bool:
	return Vector2(inf.get("_rumbo")).is_zero_approx()


func _semilla() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--semilla="):
			return int(arg.get_slice("=", 1))
	return SEMILLA


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


func _medir_perfil(nombre: String) -> void:
	var perfil: InfectedProfile = load("res://Resources/Infected/perfil_%s.tres" % nombre)
	print("\n=== RT-04 · %s (search_duration %.1f s, decaimiento %.2f/s, wander_pause %.1f s) ===" % [
		nombre, perfil.search_duration, perfil.agitacion_decaimiento, perfil.wander_pause
	])

	var main := MAIN_SCENE.instantiate()
	add_child(main)

	# El Player sale del grupo: nadie puede detectarlo, así que la búsqueda
	# nunca se reanuda y lo que se mide es la rendición pura.
	await get_tree().physics_frame
	for p in get_tree().get_nodes_in_group(&"player"):
		p.remove_from_group(&"player")

	# Un solo infectado: sin compañeros no hay repulsión que lo mueva estando quieto.
	var infectados := get_tree().get_nodes_in_group(&"infected")
	var inf: CharacterBody2D = infectados[0]
	for otro in infectados:
		if otro != inf:
			otro.queue_free()
	inf.set_profile(perfil)

	# Esperar a que la malla horneada esté DENTRO del mapa, no sólo a que el mapa
	# se haya sincronizado una vez. En Godot 4.6 las regiones se integran de forma
	# asíncrona: con `map_get_iteration_id() == 1` el mapa todavía puede estar
	# vacío y cualquier consulta devuelve (0, 0) (medido: iteración 1 vacía,
	# iteración 2 con la malla).
	var mapa: RID = inf.get_node("NavigationAgent2D").get_navigation_map()
	var esperas: int = 0
	while not _malla_lista(inf, mapa) and esperas < 600:
		await get_tree().physics_frame
		esperas += 1
	_assert(
		"[%s] malla de navegación dentro del mapa (%d fotogramas)" % [nombre, esperas],
		_malla_lista(inf, mapa)
	)

	# Te acaba de perder: memoria a 150 px sobre la malla, agitación al máximo, Búsqueda.
	var memoria: Vector2 = _punto_navegable(inf, mapa, DISTANCIA_MEMORIA)
	var distancia_memoria: float = inf.global_position.distance_to(memoria)
	_assert(
		"[%s] punto recordado sobre la malla a %.0f px %s" % [nombre, distancia_memoria, str(memoria)],
		absf(distancia_memoria - DISTANCIA_MEMORIA) < 1.0
	)
	inf.set("_ultima_posicion_conocida", memoria)
	inf.set("_tiene_memoria", true)
	inf.agitacion = 1.0
	inf.cambiar_estado(inf.Estado.BUSQUEDA)

	# Fase 1: la búsqueda, hasta que se rinde.
	var t: float = 0.0
	var dt: float = 1.0 / float(Engine.physics_ticks_per_second)
	while inf.estado_actual() == inf.Estado.BUSQUEDA and t < perfil.search_duration + 2.0:
		await get_tree().physics_frame
		t += dt
	var memoria_tras_rendirse: bool = inf.tiene_memoria()
	print("  se rinde a t=%.2f s · agitación restante %.2f · a %.0f px del punto recordado" % [
		t, inf.agitacion, inf.global_position.distance_to(memoria)
	])

	# Fase 2: lo que hace tras rendirse.
	var tiempo_en: Dictionary = {}
	var vmax_en: Dictionary = {}
	var t_rutina_estable: float = -1.0
	var parado: float = 0.0
	var max_parado: float = 0.0
	var max_parado_estado: String = ""
	var max_parado_pos: Vector2 = Vector2.ZERO
	var parado_alerta: float = 0.0
	var max_parado_alerta: float = 0.0
	var transiciones: Array[String] = []
	var estado_previo: int = -1
	var recorrido: float = 0.0
	var pos_previa: Vector2 = inf.global_position
	var muestras: Array[String] = []
	var siguiente_muestra: float = 0.0
	var t2: float = 0.0

	while t2 < VENTANA_TRAS_RENDIRSE:
		await get_tree().physics_frame
		t2 += dt
		var estado: int = inf.estado_actual()
		var nombre_estado: String = NOMBRES_ESTADO[estado]
		tiempo_en[nombre_estado] = tiempo_en.get(nombre_estado, 0.0) + dt
		if estado != estado_previo:
			transiciones.append("%s@%.2f" % [nombre_estado, t2])
			estado_previo = estado
			t_rutina_estable = t2 if estado == inf.Estado.RUTINA else -1.0

		recorrido += inf.global_position.distance_to(pos_previa)
		pos_previa = inf.global_position

		var v: float = inf.velocity.length()
		vmax_en[nombre_estado] = maxf(vmax_en.get(nombre_estado, 0.0), v)

		if _parado_por_decision(inf):
			parado += dt
			if parado > max_parado:
				max_parado = parado
				max_parado_estado = nombre_estado
				max_parado_pos = inf.global_position
			if estado == inf.Estado.ALERTA:
				parado_alerta += dt
				max_parado_alerta = maxf(max_parado_alerta, parado_alerta)
			else:
				parado_alerta = 0.0
		else:
			parado = 0.0
			parado_alerta = 0.0

		if t2 >= siguiente_muestra:
			muestras.append("%4.1f %-7s v=%5.1f ag=%.2f" % [t2, nombre_estado, v, inf.agitacion])
			siguiente_muestra += 0.5

	print("  transiciones: %s" % ", ".join(transiciones))
	var tiempos: Array[String] = []
	for k in tiempo_en:
		tiempos.append("%s %.2f s (máx. %.0f px/s)" % [k, tiempo_en[k], vmax_en[k]])
	print("  tiempo por estado en %.0f s: %s" % [VENTANA_TRAS_RENDIRSE, ", ".join(tiempos)])
	print("  recorrido tras rendirse: %.0f px" % recorrido)
	print("  parada más larga: %.2f s en %s, a %.0f px del punto recordado · en ALERTA: %.2f s" % [
		max_parado, max_parado_estado, max_parado_pos.distance_to(memoria), max_parado_alerta
	])
	print("  muestras cada 0,5 s:")
	for m in muestras:
		print("    " + m)

	var calma_prevista: float = maxf(0.0, 1.0 / perfil.agitacion_decaimiento - perfil.search_duration)
	var calma_medida: float = tiempo_en.get("ALERTA", 0.0)
	var pausa_nerviosa: float = perfil.wander_pause * 0.5 * 1.2
	var pausa_rutina: float = perfil.wander_pause * 1.2
	var parada_nerviosa: float = pausa_nerviosa + inf.repath_interval + MARGEN_PARADA
	# La parada más larga que la conducta puede encadenar tras rendirse está en la
	# costura entre Alerta y Rutina: si se calma en mitad de una pausa nerviosa,
	# cambiar de conducta elige un destino nuevo y empieza una pausa de Rutina
	# entera (medido: 0,38 s ya parado en Alerta + 1,03 s de pausa de Rutina +
	# 0,12 s hasta recibir la ruta).
	var parada_costura: float = pausa_nerviosa + pausa_rutina + inf.repath_interval + MARGEN_PARADA

	_assert(
		"[%s] se rinde al agotar search_duration (%.2f s, previsto %.2f s)" % [nombre, t, perfil.search_duration],
		absf(t - perfil.search_duration) <= TOLERANCIA_TIEMPO
	)
	_assert(
		"[%s] al rendirse olvida dónde te vio (tiene_memoria = %s)" % [nombre, str(memoria_tras_rendirse)],
		not memoria_tras_rendirse
	)
	_assert(
		"[%s] se calma en Alerta lo que tarda en vaciarse la agitación (%.2f s, previsto %.2f s)" % [nombre, calma_medida, calma_prevista],
		absf(calma_medida - calma_prevista) <= TOLERANCIA_TIEMPO
	)
	_assert(
		"[%s] se calma moviéndose: en Alerta ninguna parada supera la pausa nerviosa (%.2f s ≤ %.2f s)" % [nombre, max_parado_alerta, parada_nerviosa],
		max_parado_alerta <= parada_nerviosa
	)
	_assert(
		"[%s] tras rendirse ninguna parada supera la de calmarse en mitad de una pausa (%.2f s ≤ %.2f s)" % [nombre, max_parado, parada_costura],
		max_parado <= parada_costura
	)
	_assert(
		"[%s] termina en RUTINA dentro de la ventana (desde t=%.2f s)" % [nombre, t_rutina_estable],
		t_rutina_estable >= 0.0
	)

	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
