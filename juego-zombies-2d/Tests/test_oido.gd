extends Node
## Test de integración real sobre main.tscn para la tarea 10.3 (Hito 010): el
## oído del infectado y el medidor de sospecha que comparte con la vista.
##   - Un ruido de nivel N se oye hasta N × hearing_radius: el radio del perfil
##     (64 · 96 · 160 px) es el de caminar y correr llega el triple de lejos. Por
##     debajo de noise_threshold (3 · 1 · 1) no inquieta: Alteración no oye caminar.
##   - El oído atraviesa muros.
##   - A quemarropa (close_radius) oye moverse al Player aunque vaya agachado.
##   - Oírte llena el medidor poco a poco; lleno, te persigue (Hostilidad y
##     Adaptación). Alteración nunca persigue.
##   - La persecución sólo termina cuando ni te ve ni te oye; entonces te busca
##     donde te oyó por última vez y, si vuelve a oírte, va otra vez a por ti.
##   - No te oye quieto, ni protegido al reaparecer.
##   - La verificación del roadmap para el Hito 010.
##
## Un solo infectado por caso. Para medir el oído sin que intervenga la vista se
## le deja «de oreja»: clavado en su sitio, sin poder girar la cabeza y de
## espaldas al Player, que está fuera de su alcance a quemarropa. El Player hace
## ruido clavado en un punto: en cada paso se mueve de verdad, así que su
## velocidad no es cero, y se le devuelve a su sitio.
##
##   godot --headless --fixed-fps 60 res://Tests/test_oido.tscn

const MAIN_SCENE: PackedScene = preload("res://Scenes/main.tscn")
const PERFILES: Array[String] = ["alteracion", "hostilidad", "adaptacion"]

## Los números de oído de cada fase: radio y umbral del GDD v2 §5, y cuánto sube
## la sospecha por segundo y por unidad de ruido (punto de partida acordado el
## 2026-12-11). Es la única comprobación atada a ellos.
const OIDO_ESPERADO: Dictionary = {
	"alteracion": {"radio": 64.0, "umbral": 3.0, "ganancia": 0.2},
	"hostilidad": {"radio": 96.0, "umbral": 1.0, "ganancia": 0.16},
	"adaptacion": {"radio": 160.0, "umbral": 1.0, "ganancia": 0.2},
}
## El ruido de cada modo en marcha, el que hace el Player (GDD v2 §4).
const RUIDO: Dictionary = {"CROUCH": 0.0, "WALK": 1.0, "RUN": 3.0}
## Dentro y fuera del alcance, con margen para lo que avanza el Player en un paso.
const DENTRO: float = 0.85
const FUERA: float = 1.15
## Pasos de tolerancia al medir cuánto tarda en llenarse el medidor.
const TOLERANCIA_PASOS: int = 3

var _passed: int = 0
var _failed: int = 0
var _dt: float = 1.0 / 60.0
var _main: Node
var _inf: CharacterBody2D
var _player: CharacterBody2D
var _mapa: RID


func _ready() -> void:
	_dt = 1.0 / float(Engine.physics_ticks_per_second)
	print("\n=== TEST INTEGRACION · OÍDO DEL INFECTADO (main.tscn real) ===")
	await _montar()
	_caso_perfiles()
	await _caso_alcance()
	await _caso_a_traves_del_muro()
	await _caso_quemarropa()
	await _caso_medidor()
	await _caso_persecucion_de_oido()
	await _caso_sin_ruido()
	await _caso_roadmap()
	_entrada("QUIETO", Vector2.ZERO)
	print("\n=== RESUMEN INTEGRACION OÍDO: %d PASS, %d FAIL ===" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _assert(label: String, cond: bool) -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


# --- Montaje ---------------------------------------------------------------------

## Monta main.tscn con un solo infectado. Sirva cualquier número de marcadores:
## se queda con el primero y retira los demás.
func _montar() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	var infectados: Array[Node] = get_tree().get_nodes_in_group(&"infected")
	while not infectados.all(func(n: Node) -> bool: return n.get("_navigation_started")):
		await get_tree().physics_frame
	_inf = infectados[0]
	for otro in infectados:
		if otro != _inf:
			otro.queue_free()
	_player = _main.get_node("World/Player")
	_mapa = (_inf.get_node("NavigationAgent2D") as NavigationAgent2D).get_navigation_map()
	# Que ningún golpe a quemarropa lo mate a mitad de una medida.
	var salud: Node = _player.get_node("HealthComponent")
	salud.max_health = 1000000.0
	salud.reset()
	await get_tree().physics_frame


## Perfil de la fase, en Rutina, sin sospecha ni memoria. De oreja: sin moverse
## ni girar la cabeza.
func _preparar(fase: String, de_oreja: bool = true) -> void:
	_inf.set_profile(load("res://Resources/Infected/perfil_%s.tres" % fase))
	_inf.cambiar_estado(_inf.Estado.RUTINA)
	_inf.agitacion = 0.0
	_inf.set("_tiene_memoria", false)
	if de_oreja:
		_inf.speed = 0.0
		_inf.alert_speed = 0.0
		_inf.wander_speed = 0.0
		_inf.turn_speed = 0.0


## De espaldas al punto: fuera de su cono. Con turn_speed 0 ya no se gira.
func _de_espaldas(oreja: Vector2, punto: Vector2) -> void:
	_inf.set("_mirada", punto.direction_to(oreja))


func _en_malla(p: Vector2) -> bool:
	return NavigationServer2D.map_get_closest_point(_mapa, p).distance_to(p) < 0.5


## Un punto de suelo abierto: todo el círculo de `radio` a su alrededor es navegable.
func _suelo_abierto(radio: float) -> Vector2:
	for y in range(100, 900, 32):
		for x in range(100, 1250, 32):
			var centro := Vector2(x, y)
			var libre: bool = _en_malla(centro)
			var r: float = 20.0
			while libre and r <= radio:
				for k in 16:
					if not _en_malla(centro + Vector2.from_angle(k * TAU / 16.0) * r):
						libre = false
						break
				r += 20.0
			if libre:
				return centro
	return Vector2.ZERO


## Un punto pisable a `distancia` exacta de `desde`, en la primera de 32
## direcciones que caiga en la malla. Puede haber muros en medio: el oído los
## atraviesa. ZERO si no hay ninguno.
func _punto_a(desde: Vector2, distancia: float) -> Vector2:
	for k in 32:
		var p: Vector2 = desde + Vector2.from_angle(k * TAU / 32.0) * distancia
		if _en_malla(p):
			return p
	return Vector2.ZERO


## Dos puntos pisables a una distancia entre `dmin` y `dmax` con un muro en
## medio. Se llama justo después de un paso de física. Vacío si no hay.
func _par_con_muro(dmin: float, dmax: float) -> Array:
	var espacio: PhysicsDirectSpaceState2D = _inf.get_world_2d().direct_space_state
	for y in range(100, 900, 32):
		for x in range(100, 1250, 32):
			var a := Vector2(x, y)
			if not _en_malla(a):
				continue
			for k in 16:
				for d in [dmin, (dmin + dmax) * 0.5, dmax]:
					var b: Vector2 = a + Vector2.from_angle(k * TAU / 16.0) * d
					if _en_malla(b) and not espacio.intersect_ray(PhysicsRayQueryParameters2D.create(a, b, 1)).is_empty():
						return [a, b]
	return []


## El extremo izquierdo de una franja horizontal navegable de `largo` px y
## `medio_ancho` px a cada lado (mismo criterio que test_combate_grupo).
func _franja_libre(largo: float, medio_ancho: float) -> Vector2:
	for y in range(80, 900, 16):
		for x in range(60, 1300 - int(largo), 16):
			var libre: bool = true
			var d: float = 0.0
			while libre and d <= largo:
				for dy in [-medio_ancho, 0.0, medio_ancho]:
					if not _en_malla(Vector2(x + d, y + dy)):
						libre = false
						break
				d += 16.0
			if libre:
				return Vector2(x, y)
	return Vector2.ZERO


## Hacia dónde puede dar un paso el Player desde `punto` sin chocar.
func _direccion_libre(punto: Vector2) -> Vector2:
	var espacio: PhysicsDirectSpaceState2D = _inf.get_world_2d().direct_space_state
	for k in 8:
		var dir: Vector2 = Vector2.from_angle(k * TAU / 8.0)
		if espacio.intersect_ray(PhysicsRayQueryParameters2D.create(punto, punto + dir * 40.0, 1)).is_empty():
			return dir
	return Vector2.RIGHT


func _longitud_ruta(desde: Vector2, hasta: Vector2) -> float:
	var ruta: PackedVector2Array = NavigationServer2D.map_get_path(_mapa, desde, hasta, true)
	var total: float = 0.0
	for i in range(1, ruta.size()):
		total += ruta[i - 1].distance_to(ruta[i])
	return total


# --- Entrada y ruido ---------------------------------------------------------------

## Lo que pide el Player: QUIETO, CROUCH, WALK o RUN hacia `direccion`.
func _entrada(modo: String, direccion: Vector2) -> void:
	InputManager.set_joystick_vector(Vector2.ZERO if modo == "QUIETO" else direccion)
	InputManager.set_run_intent(modo == "RUN")
	InputManager.set_crouch_intent(modo == "CROUCH")


## Durante `segundos`, el Player hace el ruido de `modo` clavado en `punto`, y el
## infectado, si se le pasa `oreja`, se queda clavado allí. Devuelve un registro
## por paso: [estado, agitación].
func _ruido_en(punto: Vector2, modo: String, segundos: float, oreja: Variant = null) -> Array:
	# Antes de nada se coloca todo y se espera un paso en silencio: sin esto, el
	# primer paso de la medida oía al Player donde y como lo dejó el caso anterior.
	_entrada("QUIETO", Vector2.ZERO)
	if oreja != null:
		_inf.global_position = oreja
	_player.global_position = punto
	_player.velocity = Vector2.ZERO
	await get_tree().physics_frame
	_entrada(modo, _direccion_libre(punto))
	var registro: Array = []
	for i in int(round(segundos / _dt)):
		if oreja != null:
			_inf.global_position = oreja
		_player.global_position = punto
		await get_tree().physics_frame
		registro.append([_inf.estado_actual(), _inf.agitacion])
	return registro


## Primer paso del registro en el que el infectado está en `estado`, o -1.
func _primer_paso(registro: Array, estado: int) -> int:
	for i in registro.size():
		if registro[i][0] == estado:
			return i
	return -1


## Los valores de oído que el infectado aplicó de su perfil.
func _oido() -> Dictionary:
	return {
		"radio": _inf.get("hearing_radius"),
		"umbral": _inf.get("noise_threshold"),
		"ganancia": _inf.get("agitacion_por_ruido"),
	}


## Si `valor` es un número igual a `esperado`. Sin el oído todavía, los campos no
## existen y `valor` llega nulo: la comprobación falla en vez de romperse.
func _es(valor: Variant, esperado: float) -> bool:
	return valor is float and is_equal_approx(valor, esperado)


## Si lo que dejó el registro dice que lo oyó: tiene memoria, algo de sospecha y
## ha salido de Rutina.
func _lo_oyo() -> bool:
	return _inf.tiene_memoria() and _inf.agitacion > 0.0 and _inf.estado_actual() != _inf.Estado.RUTINA


func _nombre(estado: int) -> String:
	return str((_inf.get("Estado") as Dictionary).find_key(estado))


# --- Casos ---------------------------------------------------------------------------

func _caso_perfiles() -> void:
	print("\n=== Perfiles: números de oído y validación ===")
	for fase in PERFILES:
		var p: Resource = load("res://Resources/Infected/perfil_%s.tres" % fase)
		var esperado: Dictionary = OIDO_ESPERADO[fase]
		var tiene: Dictionary = {"radio": p.get("hearing_radius"), "umbral": p.get("noise_threshold"), "ganancia": p.get("agitacion_por_ruido")}
		print("  %s: %s" % [fase, str(tiene)])
		_assert("[perfil] %s oye a %.0f px caminando, con umbral %.0f y sospecha %.2f por segundo y unidad de ruido" % [fase, esperado["radio"], esperado["umbral"], esperado["ganancia"]],
			_es(tiene["radio"], esperado["radio"]) and _es(tiene["umbral"], esperado["umbral"]) and _es(tiene["ganancia"], esperado["ganancia"]))

	# RT-32: los valores fuera de rango se sustituyen por los de Hostilidad, con aviso.
	var malo: Resource = load("res://Resources/Infected/perfil_hostilidad.tres").duplicate()
	malo.set("hearing_radius", NAN)
	malo.set("noise_threshold", -1.0)
	malo.set("agitacion_por_ruido", INF)
	_inf.set_profile(malo)
	var aplicado: Dictionary = _oido()
	print("  perfil con NaN, -1 e INF: aplica %s (avisos esperados arriba)" % str(aplicado))
	_assert("[perfil] los valores de oído fuera de rango se sustituyen por los de Hostilidad",
		_es(aplicado["radio"], 96.0) and _es(aplicado["umbral"], 1.0) and _es(aplicado["ganancia"], 0.16))


## Cada fase con cada ruido, justo dentro y justo fuera de su alcance.
func _caso_alcance() -> void:
	print("\n=== Alcance: cada fase con cada ruido, dentro y fuera ===")
	var oreja: Vector2 = _suelo_abierto(40.0)
	for fase in PERFILES:
		_preparar(fase)
		var radio: float = OIDO_ESPERADO[fase]["radio"]
		var umbral: float = OIDO_ESPERADO[fase]["umbral"]
		var cerca: float = _inf.close_radius
		for modo in ["WALK", "RUN", "CROUCH"]:
			var ruido: float = RUIDO[modo]
			var oye: bool = ruido > 0.0 and ruido >= umbral
			var alcance: float = radio * ruido
			# Agachado no tiene alcance: se mide fuera del alcance a quemarropa.
			var distancias: Array = [cerca * 1.5] if ruido == 0.0 else [alcance * DENTRO, alcance * FUERA]
			for d in distancias:
				var dentro: bool = ruido > 0.0 and d <= alcance
				var punto: Vector2 = _punto_a(oreja, d)
				if punto == Vector2.ZERO:
					_assert("[%s · %s] hay un punto pisable a %.0f px" % [fase, modo, d], false)
					continue
				_preparar(fase)
				_de_espaldas(oreja, punto)
				await _ruido_en(punto, modo, 0.25, oreja)
				var esperado: bool = oye and dentro
				print("  %s · %s a %.0f px (alcance %.0f): estado %s, sospecha %.2f, memoria %s" % [
					fase, modo, d, alcance, _nombre(_inf.estado_actual()), _inf.agitacion, str(_inf.tiene_memoria())])
				_assert("[%s · %s a %.0f px] %s" % [fase, modo, d, "lo oye" if esperado else "no lo oye"], _lo_oyo() == esperado)
	_entrada("QUIETO", Vector2.ZERO)


func _caso_a_traves_del_muro() -> void:
	print("\n=== A través de un muro: lo oye sin verlo ===")
	await get_tree().physics_frame
	var par: Array = _par_con_muro(120.0, 240.0)
	_assert("hay dos puntos con un muro en medio", not par.is_empty())
	if par.is_empty():
		return
	_preparar("hostilidad")
	_inf.turn_speed = 150.0  # puede girar: el muro es lo único que le tapa
	await _ruido_en(par[1], "RUN", 0.3, par[0])
	print("  muro entre %s y %s (%.0f px): estado %s, sospecha %.2f, memoria en %s" % [
		str(par[0]), str(par[1]), (par[0] as Vector2).distance_to(par[1]), _nombre(_inf.estado_actual()), _inf.agitacion, str(_inf.ultima_posicion_conocida())])
	_assert("lo oye correr a través del muro", _lo_oyo())
	_assert("y no lo ha visto: la sospecha no se llenó de golpe", _inf.agitacion < 1.0)
	_assert("recuerda el sitio del ruido", _inf.ultima_posicion_conocida().distance_to(par[1]) < 10.0)
	_entrada("QUIETO", Vector2.ZERO)


## A quemarropa la vista ya te ve aunque te muevas agachado, así que aquí se
## mira el oído solo, preguntándole directamente si oye.
func _caso_quemarropa() -> void:
	print("\n=== A quemarropa: oye moverse aunque vayas agachado ===")
	if not _inf.has_method("_oir"):
		_assert("el infectado tiene oído (_oir)", false)
		return
	var oreja: Vector2 = _suelo_abierto(60.0)
	for caso in [["hostilidad", 0.75, true], ["hostilidad", 1.5, false], ["alteracion", 0.75, false]]:
		_preparar(caso[0])
		var d: float = _inf.close_radius * caso[1]
		var punto: Vector2 = _punto_a(oreja, d)
		_inf.global_position = oreja
		_player.global_position = punto
		_entrada("CROUCH", _direccion_libre(punto))
		await get_tree().physics_frame
		await get_tree().physics_frame
		_inf.global_position = oreja
		var oye: bool = _inf.call("_oir", _player, _dt)
		print("  %s, agachado a %.0f px (a quemarropa hasta %.0f): oye %s" % [caso[0], d, _inf.close_radius, str(oye)])
		var que: String = "lo oye" if caso[2] else "no lo oye"
		_assert("[%s] agachado a %.0f px %s" % [caso[0], d, que], oye == caso[2])
	_entrada("QUIETO", Vector2.ZERO)


## Oírte llena el medidor poco a poco: primero se inquieta (Alerta) y, si sigue
## oyéndote, al llenarse te persigue. Lo que tarda sale de su perfil: el primer
## paso lo deja en la sospecha al oír más un paso de ganancia, y desde ahí sube
## (ganancia × ruido − decaimiento) por segundo hasta 1.
func _caso_medidor() -> void:
	print("\n=== Medidor de sospecha: de Alerta a Persecución sólo oyéndote ===")
	var oreja: Vector2 = _suelo_abierto(40.0)
	var piso: Variant = _inf.get("AGITACION_AL_OIR")
	for caso in [["hostilidad", "WALK"], ["hostilidad", "RUN"], ["adaptacion", "WALK"], ["adaptacion", "RUN"]]:
		var fase: String = caso[0]
		var modo: String = caso[1]
		_preparar(fase)
		var punto: Vector2 = _punto_a(oreja, maxf(OIDO_ESPERADO[fase]["radio"] * RUIDO[modo] * 0.6, _inf.close_radius * 1.3))
		_de_espaldas(oreja, punto)
		var registro: Array = await _ruido_en(punto, modo, 12.0, oreja)
		var alerta: int = _primer_paso(registro, _inf.Estado.ALERTA)
		var caza: int = _primer_paso(registro, _inf.Estado.PERSECUCION)
		var esperado: float = -1.0
		if piso is float and _inf.get("agitacion_por_ruido") is float:
			var ganancia: float = _inf.agitacion_por_ruido * RUIDO[modo]
			esperado = (1.0 - piso - ganancia * _dt) / (ganancia - _inf.agitacion_decaimiento)
		var medido: float = (caza - alerta) * _dt if alerta >= 0 and caza >= 0 else -1.0
		print("  %s · %s: Alerta en el paso %d, Persecución en el %d → %.2f s (esperado %.2f s)" % [fase, modo, alerta, caza, medido, esperado])
		_assert("[%s · %s] primero se inquieta: Alerta antes que Persecución" % [fase, modo], alerta >= 0 and (caza < 0 or alerta < caza))
		_assert("[%s · %s] oyéndote sin parar, te persigue a los %.2f s" % [fase, modo, esperado],
			caza >= 0 and esperado > 0.0 and absf(medido - esperado) <= TOLERANCIA_PASOS * _dt)

	# Alteración se inquieta, pero nunca persigue.
	_preparar("alteracion")
	var punto_alt: Vector2 = _punto_a(oreja, OIDO_ESPERADO["alteracion"]["radio"] * 3.0 * 0.6)
	_de_espaldas(oreja, punto_alt)
	var reg_alt: Array = await _ruido_en(punto_alt, "RUN", 6.0, oreja)
	var estados_alt: Dictionary = {}
	for r in reg_alt:
		estados_alt[_nombre(r[0])] = true
	print("  alteración, 6 s oyéndote correr: estados %s, sospecha %.2f" % [str(estados_alt.keys()), _inf.agitacion])
	_assert("[alteracion] te oye correr y se inquieta, pero nunca te persigue",
		estados_alt.has("ALERTA") and not estados_alt.has("PERSECUCION"))
	_entrada("QUIETO", Vector2.ZERO)


## Persiguiéndote de oído: sigue mientras te oye; si dejas de sonar te busca
## donde te oyó, y si vuelve a oírte va otra vez a por ti.
func _caso_persecucion_de_oido() -> void:
	print("\n=== Persecución de oído: sigue, te pierde y vuelve ===")
	var oreja: Vector2 = _suelo_abierto(40.0)
	_preparar("hostilidad")
	var lejos: Vector2 = _punto_a(oreja, 96.0 * 3.0 * 0.6)
	_de_espaldas(oreja, lejos)
	var reg: Array = await _ruido_en(lejos, "RUN", 3.0, oreja)
	var cazando: bool = _inf.estado_actual() == _inf.Estado.PERSECUCION
	var siguio: bool = cazando and _primer_paso(reg.slice(reg.size() - 30), _inf.Estado.BUSQUEDA) < 0
	print("  tras 3 s oyéndote correr: %s · sospecha %.2f" % [_nombre(_inf.estado_actual()), _inf.agitacion])
	_assert("oyéndote correr, sin verte, te persigue", cazando)
	_assert("mientras te sigue oyendo, sigue persiguiéndote", siguio)

	# Agachado y lejos deja de oírte: pasa a buscarte donde te oyó.
	await _ruido_en(lejos, "CROUCH", 0.1, oreja)
	print("  agachado a %.0f px: %s · memoria a %.1f px del sitio" % [oreja.distance_to(lejos), _nombre(_inf.estado_actual()), _inf.ultima_posicion_conocida().distance_to(lejos)])
	_assert("si dejas de sonar, te busca", _inf.estado_actual() == _inf.Estado.BUSQUEDA)
	_assert("y te busca donde te oyó por última vez", _inf.ultima_posicion_conocida().distance_to(lejos) < 10.0)

	# Vuelves a caminar a su alcance: el medidor sigue alto y va otra vez a por ti.
	var cerca: Vector2 = _punto_a(oreja, 96.0 * 0.8)
	_de_espaldas(oreja, cerca)
	var reg2: Array = await _ruido_en(cerca, "WALK", 2.0, oreja)
	var vuelta: int = _primer_paso(reg2, _inf.Estado.PERSECUCION)
	print("  caminando a %.0f px: vuelve a perseguirte en el paso %d (%.2f s)" % [oreja.distance_to(cerca), vuelta, vuelta * _dt])
	_assert("si vuelve a oírte, va otra vez a por ti en menos de 1 s", vuelta >= 0 and vuelta * _dt < 1.0)
	_entrada("QUIETO", Vector2.ZERO)


func _caso_sin_ruido() -> void:
	print("\n=== Sin ruido: quieto, o protegido al reaparecer ===")
	var oreja: Vector2 = _suelo_abierto(40.0)
	_preparar("hostilidad")
	var punto: Vector2 = _punto_a(oreja, 96.0 * 0.7)
	_de_espaldas(oreja, punto)
	await _ruido_en(punto, "QUIETO", 1.0, oreja)
	print("  quieto a %.0f px: %s, sospecha %.2f" % [oreja.distance_to(punto), _nombre(_inf.estado_actual()), _inf.agitacion])
	_assert("quieto no lo oye", not _lo_oyo() and _inf.agitacion == 0.0)

	_preparar("hostilidad")
	_player.proteger(5.0)
	var lejos: Vector2 = _punto_a(oreja, 96.0 * 3.0 * 0.5)
	_de_espaldas(oreja, lejos)
	await _ruido_en(lejos, "RUN", 1.0, oreja)
	print("  protegido y corriendo a %.0f px: %s, sospecha %.2f" % [oreja.distance_to(lejos), _nombre(_inf.estado_actual()), _inf.agitacion])
	_assert("protegido al reaparecer no lo oye", not _lo_oyo() and _inf.agitacion == 0.0)
	# Que la protección no siga en los casos siguientes.
	_player.get_node("HealthComponent").reset()
	_entrada("QUIETO", Vector2.ZERO)


## La verificación que fija el roadmap para el Hito 010.
func _caso_roadmap() -> void:
	print("\n=== Verificación del roadmap ===")
	# 1. Correr junto a un muro con un Hostilidad al otro lado lo pone en Alerta y
	#    lo trae al sitio sin que te haya visto. El par está lejos (200–270 px, dentro
	#    de su alcance corriendo) para que en 2 s no haya llegado todavía al sitio.
	await get_tree().physics_frame
	var par: Array = _par_con_muro(200.0, 270.0)
	if par.is_empty():
		_assert("[roadmap 1] hay dos puntos con un muro en medio", false)
	else:
		_preparar("hostilidad", false)
		_inf.global_position = par[0]
		await _ruido_en(par[1], "RUN", 0.5)
		var estado: String = _nombre(_inf.estado_actual())
		var sospecha: float = _inf.agitacion
		var ruta_0: float = _longitud_ruta(_inf.global_position, par[1])
		await _ruido_en(par[1], "QUIETO", 2.0)
		var ruta_2: float = _longitud_ruta(_inf.global_position, par[1])
		print("  tras 0,5 s corriendo al otro lado del muro: %s, sospecha %.2f · ruta hasta el sitio %.0f px → %.0f px en 2 s, al final %s con sospecha %.2f" % [
			estado, sospecha, ruta_0, ruta_2, _nombre(_inf.estado_actual()), _inf.agitacion])
		_assert("[roadmap 1] correr al otro lado de un muro lo pone en Alerta sin que te haya visto", estado == "ALERTA")
		_assert("[roadmap 1] y lo trae al sitio: se ha acercado por la ruta", ruta_0 - ruta_2 >= 80.0)

	# 2. Agachado a 70 px de un Alteración, nada.
	var oreja: Vector2 = _suelo_abierto(40.0)
	_preparar("alteracion")
	var punto: Vector2 = _punto_a(oreja, 70.0)
	_de_espaldas(oreja, punto)
	await _ruido_en(punto, "CROUCH", 3.0, oreja)
	print("  agachado a 70 px de un Alteración durante 3 s: %s, sospecha %.2f" % [_nombre(_inf.estado_actual()), _inf.agitacion])
	_assert("[roadmap 2] agachado a 70 px de un Alteración, nada", _inf.estado_actual() == _inf.Estado.RUTINA and _inf.agitacion == 0.0)

	# 3. Corriendo en campo abierto se le abre distancia a un Hostilidad.
	var inicio: Vector2 = _franja_libre(360.0, 30.0)
	if inicio == Vector2.ZERO:
		_assert("[roadmap 3] hay una franja libre de 360 px", false)
	else:
		_preparar("hostilidad", false)
		_inf.global_position = inicio
		_player.global_position = inicio + Vector2(100.0, 0.0)
		_inf.set("_mirada", Vector2.RIGHT)
		_inf.set("_ultima_posicion_conocida", _player.global_position)
		_inf.set("_tiene_memoria", true)
		_inf.agitacion = 1.0
		_inf.cambiar_estado(_inf.Estado.PERSECUCION)
		_entrada("RUN", Vector2.RIGHT)
		var d0: float = _inf.global_position.distance_to(_player.global_position)
		for i in int(round(0.7 / _dt)):
			await get_tree().physics_frame
		var d1: float = _inf.global_position.distance_to(_player.global_position)
		print("  huyendo 0,7 s a 320 px/s de un Hostilidad que te persigue: distancia %.0f → %.0f px" % [d0, d1])
		_assert("[roadmap 3] corriendo en campo abierto se le abre distancia", d1 - d0 >= 50.0)
	_entrada("QUIETO", Vector2.ZERO)
