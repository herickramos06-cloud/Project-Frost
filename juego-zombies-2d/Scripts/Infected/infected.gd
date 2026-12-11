extends CharacterBody2D
## Infectado. Te detecta por la vista y por el oído, te persigue, y al perderte
## acude a la última posición donde te notó.
##
## Ve dentro de un cono hacia donde mira, más un alcance corto en redondo para
## lo que tiene encima, y un muro entre los dos lo ciega. Sin nada que perseguir
## merodea: elige un sitio cerca, se para a encararlo y va. Fuera del alcance
## corto sólo te ve si te mueves: quedarse quieto es una defensa (tarea 3.3).
##
## Oye el ruido que haces al moverte, a través de los muros (tarea 10.3). La
## vista y el oído llenan el mismo medidor de sospecha (agitacion): la vista de
## golpe, el oído poco a poco. Lleno, te persigue aunque no te haya visto.

## Las cuatro conductas. Sólo una está activa a la vez.
## Rutina      — no sabe nada de ti. Sin rutas de patrulla, merodea cerca de donde está.
## Alerta      — inquieto sin verte. Camina al último sitio donde te vio u oyó y, al llegar, lo olvida y merodea nervioso.
## Persecución — te ve, o te oye con la sospecha llena, y va hacia ti.
## Búsqueda    — te perdió. Corre a la última posición conocida y registra la zona hasta rendirse.
enum Estado { RUTINA, ALERTA, PERSECUCION, BUSQUEDA }

## Perfil de fase que gobierna los parámetros biológicos y de comportamiento.
## Se asigna desde el inspector (o se inyecta desde el spawner/world).
@export var profile: InfectedProfile

## Nivel de agitación del infectado, de 0.0 a 1.0. 
## Gobierna las transiciones entre estados.
var agitacion: float = 0.0

# --- Parámetros aplicados desde el perfil de fase (_aplicar_perfil) ---
# Tienen valores por defecto de Hostilidad para garantizar funcionamiento
# si no hay perfil asignado.

## Cuánto decae la agitación por segundo si no hay estímulos.
var agitacion_decaimiento: float = 0.08

## Velocidad en píxeles por segundo en persecución.
var speed: float = 220.0

## Velocidad en estado de Alerta, cuando camina investigando.
var alert_speed: float = 70.0

## Daño de cada golpe. Golpea al entrar el Player en su alcance y, mientras siga
## dentro, una vez por attack_cooldown; sólo en Alerta o más (decisión 2-B) y
## nunca más seguido que attack_cooldown aunque el Player entre y salga (RT-18).
var damage_amount: float = 20.0

## Intervalo en segundos entre cada golpe consecutivo mientras el Player permanezca en el área.
var attack_cooldown: float = 1.0

## Hasta dónde llega la vista dentro del cono, en píxeles.
var vision_radius: float = 190.0

## Apertura total del cono de visión, en grados.
var vision_angle: float = 100.0

## Alcance a quemarropa, en píxeles, que funciona en 360° mire donde mire. Ahí
## también oye moverse al Player aunque vaya agachado.
var close_radius: float = 64.0

## Hasta dónde oye un ruido de caminar, en píxeles. Correr llega al triple.
var hearing_radius: float = 96.0

## Ruido mínimo que le inquieta (agachado 0, caminar 1, correr 3).
var noise_threshold: float = 1.0

## Cuánto sube la agitación por segundo y por unidad de ruido mientras te oye.
var agitacion_por_ruido: float = 0.16

## Cuánto tarda en girar la cabeza, en grados por segundo.
var turn_speed: float = 150.0

## Cuánto se aleja en cada salto del merodeo, en píxeles.
var wander_radius: float = 350.0

## Cuánto se para en cada punto antes de echar a andar, en segundos.
var wander_pause: float = 1.0

## A qué ritmo merodea en Rutina y Búsqueda local.
var wander_speed: float = 120.0

## Cuánto insiste buscando antes de rendirse, en segundos.
var search_duration: float = 8.0

## Estado máximo al que puede escalar según su perfil (0 = RUTINA, 1 = ALERTA, 2 = PERSECUCION).
var max_estado: int = Estado.PERSECUCION

# --- Parámetros estructurales y de depuración (locales a la instancia) ---

## Dibuja el cono, el alcance corto y la mirada. Sólo para depurar.
## Excepción a la regla de no conservar andamiaje (decisión del 2026-12-06): el
## sprite es un círculo negro y no dice hacia dónde mira. Se retira cuando el
## arte del infectado muestre la dirección (cabeza, ojos).
@export var mostrar_vision: bool = false

## Dibuja hasta dónde oye: a quemarropa, caminando y corriendo. Sólo para
## depurar. Segunda excepción a la regla de no conservar andamiaje, pedida por
## el desarrollador el 2026-12-11 para afinar el oído jugando: encendido por
## defecto mientras se afina. Hay que apagarlo antes de medir el rendimiento en
## el teléfono (tarea 5.5) y antes de publicar.
@export var mostrar_oido: bool = true

## Qué capas cortan la línea de visión. Sólo el Mundo (capa 1).
## Player (capa 2) e Infectados (capa 3) se dejan fuera a propósito: si el rayo
## chocase con ellos, el infectado se cegaría contra el propio jugador al que
## apunta, y uno plantado delante de otro le taparía la vista al de atrás.
@export_flags_2d_physics var vision_mask: int = 1

## Cuánto de la silueta del jugador se tiene en cuenta, de 0 a 1.
##
## En 0 se lanza un solo rayo a su centro. En 1 se lanzan además dos a los
## bordes de su cuerpo, así que asomar un hombro por una esquina basta para que
## lo vean. Es un factor y no una medida en píxeles para no copiar aquí el ancho
## del Player, que es suyo y puede cambiar.
##
## Está en 1 desde la tarea 3.3. Con un solo rayo (0) podías asomarte sin que te
## vieran, pero por una frontera invisible —tu centro— que no puedes ver ni
## aprender ni apuntar: suerte, no habilidad. Con los tres rayos asomar un
## hombro te expone, y la defensa de verdad es la que sí se aprende: quedarse
## quieto. Se dejó en 0 mientras 3.3 no existía para no castigar sin alternativa.
@export_range(0.0, 1.0, 0.05) var silueta_factor: float = 1.0

## Cada cuántos segundos se vuelve a entregar el destino al agente.
## Recalcular la ruta es lo único caro de la navegación: hacerlo cada fotograma,
## multiplicado por todos los infectados, es lo que hunde el rendimiento en móvil.
@export var repath_interval: float = 0.20

## Distancia a la que dos infectados empiezan a separarse. Dos cuerpos circulares
## de radio 24 se tocan a 48 px, así que por debajo de eso ya están solapados.
@export var separation_radius: float = 48.0

## Fuerza máxima de esa separación, en píxeles por segundo. Deliberadamente
## suave: queremos que se amontonen sin fundirse, no que se eviten con cortesía.
@export var separation_strength: float = 60.0

## Segundos que espera a tener malla antes de avisar de que no llega (RT-40).
const ESPERA_MAXIMA_MALLA: float = 2.0

## Cuántas veces prueba a encontrar un sitio válido al merodear antes de
## rendirse y quedarse quieto ese ciclo. Un tope, no un bucle abierto.
const INTENTOS_MERODEO: int = 8

## A qué distancia da por alcanzado cada punto intermedio de la ruta y gira
## hacia el siguiente, en píxeles. El valor por defecto del agente (20) le hacía
## girar demasiado pronto y recortar las esquinas, pero la malla sólo deja 2 px
## de holgura contra el muro (26 de encogido − 24 de cuerpo): chocaba y, ya
## pegado, se saltaba el punto de la esquina y empujaba la pared hacia el
## destino. Medido: 255 roces en 5 partidas con 20, ninguno largo con 8.
## Más bajo deja poco margen a Adaptación, que recorre 4,7 px por fotograma.
const DISTANCIA_PUNTO_RUTA: float = 8.0

## Por debajo de esta distancia no se actualiza la mirada: la dirección a un
## punto que tienes casi debajo es ruido, no una intención.
const MIRADA_MINIMA: float = 30.0

## La sospecha mínima con la que se queda al oírte. Lo justo para que se le vea
## girarse e ir a mirar, y para que un ruido suelto no lo haga saltar de Rutina a
## Alerta y vuelta en un par de fotogramas. Con el decaimiento de cada fase son
## 1,2 s de Alerta en Alteración, 3,75 s en Hostilidad y 10 s en Adaptación.
const AGITACION_AL_OIR: float = 0.3

## Cómo suena a quemarropa moverse agachado: como caminar. Lo que tiene encima
## lo oye aunque no haga ruido, igual que lo ve aunque esté quieto.
const RUIDO_A_QUEMARROPA: float = 1.0

## A qué distancia del Player deja de avanzar un perseguidor, en píxeles (RT-19,
## RT-23). Más cerca sólo actúa la separación entre infectados, que los reparte
## a tu alrededor en vez de fundirlos en tu centro, y ya no rebasan el punto
## cada fotograma (la vibración). Tiene que quedar por debajo del alcance del
## golpe (radio del AttackArea + media silueta del Player: 28 + 26 = 54) o
## dejarían de golpear, y por encima de MIRADA_MINIMA para seguir mirándote.
## Si se rompe lo primero, se avisa al arrancar (_comprobar_contacto).
const DISTANCIA_CONTACTO: float = 40.0

## Sólo para el dibujo de depuración: de dónde sale la V y con cuántos tramos se
## traza el arco.
const RADIO_CUERPO: float = 24.0
const TRAMOS_CONO: int = 48

## Amarillo limpio, ni naranja ni lima. El fondo del juego es un azul casi negro
## (#070d14), así que un amarillo saturado es lo que más separa el cono del suelo
## sin teñirlo. El relleno va muy bajo para que se lea la silueta, no la mancha.
const AMARILLO_BORDE := Color(1.0, 0.86, 0.20, 0.55)
const AMARILLO_RELLENO := Color(1.0, 0.86, 0.20, 0.10)
const ROJO_CERCA := Color(1.0, 0.35, 0.30, 0.55)

## Sólo para el dibujo del oído. Azul, para no confundirse con el amarillo del
## cono ni con el rojo del alcance corto: más marcado lo que oye caminando, más
## tenue lo que oye corriendo. Saturado para que se lea tanto sobre el suelo
## claro como sobre el fondo oscuro.
const AZUL_OIDO := Color(0.15, 0.55, 1.0, 0.80)
const AZUL_OIDO_TENUE := Color(0.15, 0.55, 1.0, 0.50)
const TRAMOS_OIDO: int = 64

## Perfil del que salen los valores de respaldo cuando uno del perfil asignado
## no es válido (RT-32), y el que se usa si no se asigna ninguno.
const PERFIL_RESPALDO: InfectedProfile = preload("res://Resources/Infected/perfil_hostilidad.tres")

## Grupo al que se apuntan todos los infectados, para poder separarse entre sí.
const GROUP: StringName = &"infected"

## Grupo por el que se localiza al Player. Lo declara player.gd en su _ready().
const PLAYER_GROUP: StringName = &"player"

@onready var _agent: NavigationAgent2D = $NavigationAgent2D
@onready var _attack_area: Area2D = get_node_or_null("AttackArea")

# El destino sólo se entrega al agente una vez que el mapa está sincronizado y
# la malla ya está dentro (ver _try_start_navigation).
var _navigation_started: bool = false

# La región de navegación de SU mundo (RT-34). La pone World al crearlo con
# usar_region_de_navegacion(). Al recargar la escena, el mapa conserva un
# instante la región de la carga anterior: sin saber cuál es la suya, el
# arranque se fiaba de ella y el primer merodeo volvía a ser (0, 0).
var _region_esperada: RID = RID()
var _region_asignada: bool = false

# Cuánto lleva esperando a que haya malla, y si ya avisó de que no llega (RT-40).
var _esperando_malla: float = 0.0
var _aviso_sin_malla_dado: bool = false

# Cuenta atrás hasta el siguiente recálculo. Arranca con un desfase propio
# para que varios infectados no recalculen todos en el mismo fotograma.
var _repath_countdown: float = 0.0

# Si el agente ha recibido ya algún destino. Hasta entonces su target_position
# vale (0,0), que no significa «la esquina del mapa» sino «todavía nada»:
# caminar hacia ahí mandaría al infectado en diagonal hacia arriba a la
# izquierda durante el desfase inicial. Prefiere quedarse quieto, que además se
# lee como un cuarto de segundo de reacción antes de arrancar.
var _ruta_entregada: bool = false

var _estado: Estado = Estado.RUTINA

# A dónde quiere ir la conducta activa. Sin destino (una pausa, o nada elegido)
# el infectado se queda parado.
var _destino: Vector2 = Vector2.ZERO
var _tiene_destino: bool = false

# Perseguir no tiene «llegada»; buscar sí. Lo decide cada conducta.
var _detenerse_al_llegar: bool = true

# La memoria. Un Vector2 copiado, no una referencia que siga al Player: cuando
# deja de detectarlo, esto se queda exactamente donde estaba.
# Es también el destino de la búsqueda: un solo dato, no dos que puedan divergir.
var _ultima_posicion_conocida: Vector2 = Vector2.ZERO
var _tiene_memoria: bool = false

var _search_countdown: float = 0.0

# Hacia dónde mira. Es un dato propio y no se deduce de la velocidad en el
# momento: si se dedujera, al pararse la velocidad valdría cero y la mirada se
# quedaría indefinida. Arranca mirando hacia abajo, hacia la cámara.
var _mirada: Vector2 = Vector2.DOWN

# A dónde intenta ir la navegación, sin contar la repulsión de los compañeros.
# La mirada sigue la intención y no los empujones: un infectado apartado de un
# codazo no se gira a mirar a quien lo apartó.
var _rumbo: Vector2 = Vector2.ZERO

# A qué ritmo quiere ir la conducta activa. Cada una lo fija, igual que fija a
# dónde va y si se detiene al llegar: merodear es mucho más lento que cazar.
var _velocidad_actual: float = 0.0

# A dónde va el merodeo. Aparte de `_destino` porque durante la parada ya está
# elegido pero el cuerpo todavía no camina hacia él — sólo lo encara.
var _destino_merodeo: Vector2 = Vector2.ZERO
var _tiene_merodeo: bool = false

# Lo que le queda de parada. Mientras corre, está quieto girando la cabeza.
var _pausa_restante: float = 0.0

# Si la búsqueda ya alcanzó el punto recordado. Es un interruptor y no un final:
# a partir de ahí deja de correr hacia él y se pone a registrar la zona.
var _ya_en_la_memoria: bool = false

# Objetivo dentro del área de ataque y temporizador de cooldown entre impactos.
var _target_in_range: Node2D = null
var _attack_timer: float = 0.0

# Si ya se comprobó que DISTANCIA_CONTACTO queda dentro del alcance del golpe.
var _contacto_comprobado: bool = false


## Asigna e inyecta un perfil de fase al infectado.
## Si el nodo ya está listo en el árbol, sincroniza sus parámetros de inmediato.
func set_profile(new_profile: InfectedProfile) -> void:
	if new_profile == null:
		push_warning("Infectado '%s': se intentó asignar un perfil nulo." % name)
		return
	profile = new_profile
	if is_node_ready():
		_aplicar_perfil()


## Copia los parámetros del perfil de fase a las variables locales.
## Si no hay perfil asignado, carga Hostilidad como respaldo seguro.
func _aplicar_perfil() -> void:
	if profile == null:
		profile = PERFIL_RESPALDO
		push_warning("Infectado '%s': sin perfil asignado, usando Hostilidad por defecto." % name)
	# --- RT-32: cada valor se valida al copiarlo ---
	# @export_range sólo limita el inspector. Un valor fuera de rango (cooldown
	# 0, decaimiento 0, NaN...) no rompe nada visible: produce un infectado que
	# golpea en cada fotograma o no se calma nunca. Se sustituye y se avisa.
	var r: InfectedProfile = PERFIL_RESPALDO
	speed = _valor_seguro("speed", profile.speed, 0.0, r.speed)
	alert_speed = _valor_seguro("alert_speed", profile.alert_speed, 0.0, r.alert_speed)
	wander_speed = _valor_seguro("wander_speed", profile.wander_speed, 0.0, r.wander_speed)
	turn_speed = _valor_seguro("turn_speed", profile.turn_speed, 0.0, r.turn_speed)
	vision_radius = _valor_seguro("vision_radius", profile.vision_radius, 0.0, r.vision_radius)
	vision_angle = _valor_seguro("vision_angle", profile.vision_angle, 10.0, r.vision_angle, 360.0)
	close_radius = _valor_seguro("close_radius", profile.close_radius, 0.0, r.close_radius)
	hearing_radius = _valor_seguro("hearing_radius", profile.hearing_radius, 0.0, r.hearing_radius)
	noise_threshold = _valor_seguro("noise_threshold", profile.noise_threshold, 0.0, r.noise_threshold)
	agitacion_por_ruido = _valor_seguro("agitacion_por_ruido", profile.agitacion_por_ruido, 0.0, r.agitacion_por_ruido)
	wander_radius = _valor_seguro("wander_radius", profile.wander_radius, 0.0, r.wander_radius)
	wander_pause = _valor_seguro("wander_pause", profile.wander_pause, 0.0, r.wander_pause)
	search_duration = _valor_seguro("search_duration", profile.search_duration, 0.0, r.search_duration)
	agitacion_decaimiento = _valor_seguro("agitacion_decaimiento", profile.agitacion_decaimiento, 0.001, r.agitacion_decaimiento)
	damage_amount = _valor_seguro("damage_amount", profile.damage_amount, 0.0, r.damage_amount)
	attack_cooldown = _valor_seguro("attack_cooldown", profile.attack_cooldown, 0.05, r.attack_cooldown)
	max_estado = clampi(profile.max_estado, Estado.RUTINA, Estado.PERSECUCION)

	# Valores válidos uno a uno pero incoherentes entre sí: también se avisa.
	for aviso in _avisos_de_perfil(profile):
		push_warning("Infectado '%s' (%s): %s" % [name, profile.resource_path.get_file(), aviso])

	# El dibujo del oído depende del perfil y de nada más: se rehace aquí, no en
	# cada fotograma.
	queue_redraw()

	# Si el nuevo perfil impone un techo inferior al estado actual, reajustar
	# inmediatamente (RT-33: también Alerta cuando el techo es Rutina).
	# Con techo 2 caben todos los estados (Búsqueda, que vale 3, incluida).
	if max_estado < Estado.PERSECUCION and _estado > max_estado:
		cambiar_estado(Estado.ALERTA if max_estado >= Estado.ALERTA else Estado.RUTINA)


## `valor` si es finito y está en [minimo, maximo]; si no, `por_defecto` y un aviso.
func _valor_seguro(campo: String, valor: float, minimo: float, por_defecto: float, maximo: float = INF) -> float:
	if is_finite(valor) and valor >= minimo and valor <= maximo:
		return valor
	push_warning(
		"Infectado '%s': el perfil '%s' tiene %s = %s, fuera de rango (mínimo %s); se usa %s."
		% [name, profile.resource_path.get_file(), campo, str(valor), str(minimo), str(por_defecto)]
	)
	return por_defecto


## Incoherencias entre campos del perfil que lo dejan funcionando pero mal, sin
## ningún error. Devuelve un texto por cada una; vacío si el perfil está bien.
func _avisos_de_perfil(p: InfectedProfile) -> Array[String]:
	var avisos: Array[String] = []
	if p.max_estado >= Estado.PERSECUCION:
		# RT-41: la calma visible (RT-04 d) dura lo que le queda de agitación al
		# rendirse, 1/decaimiento − search_duration. Si es ≤ 0, desaparece.
		if p.agitacion_decaimiento > 0.0 and p.search_duration >= 1.0 / p.agitacion_decaimiento:
			avisos.append(
				"search_duration (%.1f s) ≥ 1/agitacion_decaimiento (%.1f s): al rendirse ya no le queda agitación y desaparece la fase visible de calma."
				% [p.search_duration, 1.0 / p.agitacion_decaimiento]
			)
		# RT-42: la Búsqueda se para a _distancia_llegada() del punto. Si eso
		# alcanza el close_radius, un Player quieto en ese punto ya no se detecta.
		if _distancia_llegada() >= p.close_radius:
			avisos.append(
				"la Búsqueda se para a %.0f px del punto y close_radius es %.0f: quedarse quieto pasaría a salvar del todo (cambia el sigilo)."
				% [_distancia_llegada(), p.close_radius]
			)
	# DISTANCIA_PUNTO_RUTA se calculó con el paso por fotograma de Adaptación
	# (4,7 px). Una velocidad que lo supere se salta los puntos de la ruta.
	var paso: float = maxf(p.speed, maxf(p.alert_speed, p.wander_speed)) / float(Engine.physics_ticks_per_second)
	if paso > DISTANCIA_PUNTO_RUTA:
		avisos.append(
			"recorre %.1f px por fotograma, más que DISTANCIA_PUNTO_RUTA (%.0f px): rebasará los puntos de la ruta."
			% [paso, DISTANCIA_PUNTO_RUTA]
		)
	return avisos


## A qué distancia da por alcanzado su destino final. TIENE que ser mayor que el
## radio de separación (convención 4); ver _ready().
func _distancia_llegada() -> float:
	return separation_radius * 1.25


func _ready() -> void:
	_aplicar_perfil()
	add_to_group(GROUP)
	_velocidad_actual = speed

	# Una máscara a cero no choca con nada, así que la línea de visión queda
	# desactivada y el infectado vuelve a verte a través de las paredes. Es un
	# ajuste legítimo para depurar, pero apaga en silencio una subetapa entera:
	# tiene que notarse en consola.
	if vision_mask == 0:
		push_warning("Infectado: vision_mask está a 0, no hay línea de visión. Te detecta a través de los muros.")

	# El radio de llegada TIENE que ser mayor que el de separación, o aparece
	# un bucle: llego -> la repulsión me empuja fuera -> ya no cuento como
	# llegado -> vuelvo a caminar -> me empuja otra vez. El infectado rebota
	# en el sitio indefinidamente.
	#
	# Sólo afecta a la búsqueda: la persecución ignora la llegada a propósito.
	_agent.target_desired_distance = _distancia_llegada()

	# Los puntos intermedios, en cambio, se alcanzan casi encima: así dobla las
	# esquinas en vez de recortarlas contra el muro (ver DISTANCIA_PUNTO_RUTA).
	_agent.path_desired_distance = DISTANCIA_PUNTO_RUTA

	if _attack_area != null:
		_attack_area.body_entered.connect(_on_attack_area_body_entered)
		_attack_area.body_exited.connect(_on_attack_area_body_exited)


func _physics_process(delta: float) -> void:
	_procesar_ataque(delta)

	if not _navigation_started:
		_try_start_navigation(delta)
		return

	# Decaimiento del medidor de agitación
	agitacion -= agitacion_decaimiento * delta
	agitacion = clampf(agitacion, 0.0, 1.0)

	# Primero la vista: si te ve, ya lo sabe todo. Si no, escucha. Al Player se le
	# busca una sola vez (_jugador()) y se le pasa a los dos sentidos.
	var jugador: Node2D = _jugador()
	var visto: bool = _percibir(jugador)
	var oido: bool = false if visto else _oir(jugador, delta)
	_evaluar_transiciones(visto, oido)

	# Cada conducta decide únicamente A DÓNDE quiere ir y si se detiene al
	# llegar. El movimiento en sí es común a las cuatro y vive en _avanzar().
	match _estado:
		Estado.RUTINA:
			_conducta_rutina(delta)
		Estado.ALERTA:
			_conducta_alerta(delta)
		Estado.PERSECUCION:
			_conducta_persecucion()
		Estado.BUSQUEDA:
			_conducta_busqueda(delta)

	_avanzar(delta)
	_actualizar_mirada(delta)

	if mostrar_vision:
		queue_redraw()


## Cambia de conducta. Pública porque la usan la percepción y las pruebas.
func cambiar_estado(nuevo: Estado) -> void:
	# Respetar el techo de conducta del perfil asignado.
	if max_estado < Estado.PERSECUCION:
		if nuevo == Estado.PERSECUCION:
			nuevo = Estado.ALERTA if max_estado >= Estado.ALERTA else Estado.RUTINA
		elif nuevo == Estado.BUSQUEDA:
			nuevo = Estado.RUTINA
		elif nuevo == Estado.ALERTA and max_estado < Estado.ALERTA:
			# RT-33: techo 0 = «sólo Rutina». Un infectado decorativo o dormido
			# no reacciona, y en Rutina tampoco puede golpear (decisión 2-B).
			nuevo = Estado.RUTINA

	if nuevo == _estado:
		return

	_estado = nuevo

	if _estado == Estado.BUSQUEDA:
		_search_countdown = search_duration

	# El merodeo es de cada episodio, no del infectado: al cambiar de conducta
	# se olvida del destino que llevaba y elige uno nuevo desde donde esté.
	#
	# La tarea 2.4 decidió «volver a la rutina desde donde esté»: el siguiente
	# paseo sale de su posición actual. En la Búsqueda, además, cada destino se
	# elige alrededor del sitio donde te perdió (RT-25).
	_tiene_merodeo = false
	_ya_en_la_memoria = false


## El Player al que perseguía o buscaba ha muerto: lo avisa World. Da la caza
## por terminada como al rendirse (RT-04 d): olvida el sitio y, con la agitación
## que le queda, pasa a su fase visible de calma deambulando nervioso. Sin esto,
## la búsqueda anclada (RT-25) lo dejaba rondando el sitio de la muerte, que suele
## ser el punto de reaparición (decisión del desarrollador, 2026-12-08).
## Los que no estaban cazando (Rutina, Alerta) no cambian.
func dar_caza_por_terminada() -> void:
	if _estado != Estado.PERSECUCION and _estado != Estado.BUSQUEDA:
		return
	_tiene_memoria = false
	cambiar_estado(Estado.RUTINA)


func estado_actual() -> Estado:
	return _estado


## La última posición donde vio al Player. Sólo válida si tiene_memoria().
func ultima_posicion_conocida() -> Vector2:
	return _ultima_posicion_conocida


func tiene_memoria() -> bool:
	return _tiene_memoria


## Hacia dónde mira, como vector unitario. Es el eje del cono de visión.
func mirada() -> Vector2:
	return _mirada


# --- Mirada ------------------------------------------------------------------

## Gira la cabeza hacia donde toca, sin pasar de `turn_speed` grados por segundo.
## Si no hay nada que mirar, la mirada **se queda donde estaba**: un infectado
## parado sigue encarando lo último que encaraba, que es lo que un cuerpo hace.
func _actualizar_mirada(delta: float) -> void:
	var deseada: Vector2 = _mirada_deseada()
	if deseada.is_zero_approx():
		return

	var giro_maximo: float = deg_to_rad(turn_speed) * delta
	_mirada = _mirada.rotated(clampf(_mirada.angle_to(deseada), -giro_maximo, giro_maximo))


## Qué querría estar mirando ahora mismo. Vector cero significa «nada nuevo».
func _mirada_deseada() -> Vector2:
	# Persiguiendo mira a su objetivo y no a su marcha. Si mirase hacia donde
	# camina, al rodear un obstáculo el jugador le saldría fuera del cono, lo
	# perdería, lo recuperaría al fotograma siguiente, y tendrías un parpadeo
	# permanente entre Persecución y Búsqueda. Persiguiéndote te mira: sólo un
	# muro te salva.
	if _estado == Estado.PERSECUCION and _tiene_memoria:
		# Encima del objetivo la dirección se vuelve ruido: un vector unitario
		# sacado de un píxel de diferencia apunta a cualquier sitio, y la cabeza
		# se pone a girar sola mientras te tiene debajo. No se puede encarar algo
		# sobre lo que estás, así que se queda mirando lo último que encaraba.
		if global_position.distance_to(_ultima_posicion_conocida) < MIRADA_MINIMA:
			return Vector2.ZERO
		return global_position.direction_to(_ultima_posicion_conocida)

	# Merodeando y parado: encara ya el sitio al que va, aunque todavía no camine.
	# Es el giro anunciado, y es lo único que hace legible un recorrido al azar.
	if _tiene_merodeo and _pausa_restante > 0.0:
		return global_position.direction_to(_destino_merodeo)

	# Si no, mira hacia donde intenta ir. Sin rumbo la mirada no se toca.
	return _rumbo


# --- Percepción --------------------------------------------------------------

## La vista. Si ve al Player ahora mismo y, de paso, refresca la memoria. El
## Player lo entrega _jugador(), el único sitio del script que sabe que existe.
func _percibir(jugador: Node2D) -> bool:
	if jugador == null:
		return false
	_comprobar_contacto(jugador)

	var distancia: float = global_position.distance_to(jugador.global_position)

	# Quedarse quieto te salva (sigilo), a menos que estés a quemarropa. Si se
	# mueve lo dice el Player (is_moving()), con el mismo criterio que su ruido:
	# lo que el ojo ve moverse es lo que el oído oye.
	if distancia > close_radius and not jugador.is_moving():
		return false

	# La geometría va antes que el rayo a propósito: es la comprobación barata y
	# hace de filtro. Con el jugador lejos o a la espalda no se lanza ni un rayo,
	# que es lo que mantiene plano el coste el día que haya veinte en pantalla.
	if not _esta_en_mi_campo(jugador.global_position):
		return false

	# Un muro en medio lo ciega. Como la memoria se escribe DESPUÉS, al taparte
	# deja de refrescarse y queda congelada en el último sitio donde te vio.
	if not _lo_veo(jugador):
		return false

	# Mientras lo detecta, la memoria se refresca. Al dejar de detectarlo
	# simplemente deja de escribirse, y lo que queda es una copia del último
	# sitio donde estuvo — no un puntero que lo siga.
	_ultima_posicion_conocida = jugador.global_position
	_tiene_memoria = true
	return true


## El oído. Si oye al Player ahora mismo. Al oírlo recuerda el sitio del ruido
## y le sube la sospecha poco a poco: un ruido sostenido acaba llenando el
## medidor y lo lleva a perseguirte sin haberte visto (decisión del
## 2026-12-11). La vista lo llena de golpe; el oído, a agitacion_por_ruido ×
## ruido por segundo, contra el decaimiento de siempre.
##
## Atraviesa muros: sólo cuenta la distancia. Un ruido de nivel N se oye hasta
## N × hearing_radius, y por debajo de noise_threshold no le inquieta. A
## quemarropa oye moverse al Player aunque vaya agachado.
func _oir(jugador: Node2D, delta: float) -> bool:
	if jugador == null or not jugador.is_moving():
		return false
	var distancia: float = global_position.distance_to(jugador.global_position)
	var ruido: float = jugador.noise_level()
	var alcance: float = hearing_radius * ruido
	if distancia <= close_radius:
		ruido = maxf(ruido, RUIDO_A_QUEMARROPA)
		alcance = maxf(alcance, close_radius)
	if ruido <= 0.0 or ruido < noise_threshold or distancia > alcance:
		return false

	# Como con la vista, la memoria es una copia del sitio, no el nodo.
	_ultima_posicion_conocida = jugador.global_position
	_tiene_memoria = true
	agitacion = minf(maxf(agitacion, AGITACION_AL_OIR) + agitacion_por_ruido * ruido * delta, 1.0)
	return true


func _jugador() -> Node2D:
	# Se consulta el grupo cada fotograma en lugar de cachear la referencia.
	# Cachearla obligaría a revalidarla, e is_instance_valid() NO basta: un nodo
	# sacado del árbol sin liberar sigue pasando esa comprobación y devuelve una
	# posición obsoleta. El grupo deja de contenerlo en cuanto sale del árbol.
	#
	# El coste es una consulta por infectado y fotograma, muy por debajo del
	# bucle que _separation() ya paga contra todos los demás.
	var nodos: Array = get_tree().get_nodes_in_group(PLAYER_GROUP)
	if nodos.is_empty():
		return null
	# Recién reaparecido y protegido (RT-16): para la percepción no existe. Los
	# que lo mataron lo pierden de vista y se dispersan buscándolo.
	if _esta_protegido(nodos[0]):
		return null
	return nodos[0] as Node2D


## Si un punto cae dentro de lo que el infectado podría ver, sin contar muros.
## Es pura geometría: el cono hacia donde mira, más el alcance corto de 360°.
##
## No sustituye a la línea de visión, la precede. El alcance corto **también**
## respeta las paredes: es vista a quemarropa, no un sexto sentido.
func _esta_en_mi_campo(punto: Vector2) -> bool:
	var distancia: float = global_position.distance_to(punto)

	# Lo que tiene encima lo nota mire donde mire.
	if distancia <= close_radius:
		return true

	if distancia > vision_radius:
		return false

	# A 360° el cono lo abarca todo. Se atiende aparte para que apagarlo sea
	# exacto: con el ángulo justo en el límite, el redondeo podría decidir.
	if vision_angle >= 360.0:
		return true

	var desvio: float = absf(_mirada.angle_to(global_position.direction_to(punto)))
	return desvio <= deg_to_rad(vision_angle) / 2.0


## Si alcanza a ver alguna parte del jugador.
##
## El rayo al centro va primero y resuelve solo la mayoría de las veces:
## persiguiéndote estás a la vista, así que el caso normal —y el único que
## importa el día que haya veinte infectados— cuesta un único rayo. Los dos
## costados existen sólo para rescatar un «no» del centro, que es justo cuando
## asomas medio cuerpo por una esquina.
func _lo_veo(jugador: Node2D) -> bool:
	if _hay_linea_de_vision(jugador.global_position):
		return true

	if silueta_factor <= 0.0:
		return false

	# Los costados salen perpendiculares a la línea que os une, no fijos a los
	# lados de la pantalla. Si fueran fijos, al mirarte desde arriba los dos
	# rayos caerían uno detrás del otro y no medirían absolutamente nada.
	#
	# El ancho se lo pregunta al Player en lugar de guardarlo: un número copiado
	# aquí se desincronizaría en silencio el día que su cuerpo cambie de tamaño.
	var media: float = jugador.media_silueta() * silueta_factor
	var costado: Vector2 = global_position.direction_to(jugador.global_position).orthogonal() * media

	return (
		_hay_linea_de_vision(jugador.global_position + costado)
		or _hay_linea_de_vision(jugador.global_position - costado)
	)


## Si hay línea recta y limpia entre el infectado y un punto. Una sola pregunta
## al motor de física: ¿el segmento choca con algo de `vision_mask`?
##
## No hace falta lista de exclusiones: como la máscara es sólo la capa 1, ni el
## Player ni los otros infectados pueden aparecer en la respuesta.
##
## Sólo puede llamarse desde el proceso de física. Fuera de él el espacio está
## bloqueado y la consulta falla.
func _hay_linea_de_vision(destino: Vector2) -> bool:
	var consulta := PhysicsRayQueryParameters2D.create(
		global_position, destino, vision_mask
	)
	return get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()


## `visto`: lo ve ahora mismo. `oido`: no lo ve, pero lo oye.
func _evaluar_transiciones(visto: bool, oido: bool) -> void:
	if visto:
		agitacion = 1.0

	match _estado:
		Estado.RUTINA:
			if agitacion >= 1.0:
				var destino: Estado = Estado.PERSECUCION if max_estado >= Estado.PERSECUCION else Estado.ALERTA
				cambiar_estado(destino)
			elif agitacion > 0.0:
				cambiar_estado(Estado.ALERTA)
		Estado.ALERTA:
			if agitacion >= 1.0 and max_estado >= Estado.PERSECUCION:
				cambiar_estado(Estado.PERSECUCION)
			elif agitacion <= 0.0:
				cambiar_estado(Estado.RUTINA)
		Estado.PERSECUCION:
			# Sigue mientras te vea o te oiga. Agacharte lejos, o callarte con un
			# muro de por medio, corta el rastro; agacharte a quemarropa, no. Al
			# perderte te busca donde te notó por última vez, y el medidor baja
			# despacio: si vuelve a oírte, se llena otra vez y vuelve a por ti.
			if not visto and not oido:
				cambiar_estado(Estado.BUSQUEDA)
		Estado.BUSQUEDA:
			if visto or agitacion >= 1.0:
				cambiar_estado(Estado.PERSECUCION)
			# Si se agota el tiempo de búsqueda, _conducta_busqueda() olvida el punto
			# recordado y pasa a RUTINA. Con agitación restante, RUTINA lo pasa a
			# ALERTA en el fotograma siguiente y, como ya no sabe dónde te vio,
			# Alerta deambula nervioso hasta que el medidor se vacía. Es a propósito:
			# es la fase en la que se le ve calmarse después de rendirse.


# --- Conductas ---------------------------------------------------------------

## Sin nada de qué preocuparse, merodea.
func _conducta_rutina(delta: float) -> void:
	_velocidad_actual = wander_speed
	_merodear(delta, wander_pause)


## Agitado pero sin objetivo visual claro.
func _conducta_alerta(delta: float) -> void:
	_velocidad_actual = alert_speed
	_detenerse_al_llegar = true
	
	if not _tiene_memoria:
		# Si no sabe a dónde ir, simplemente deambula nervioso con menos pausas.
		_merodear(delta, wander_pause * 0.5)
		return
		
	# Camina despacio hacia la última posición conocida
	_destino = _ultima_posicion_conocida
	_tiene_destino = true

	# Llegó a investigar y no estás (decisión 3-B del desarrollador): olvida el
	# sitio y desde el fotograma siguiente deambula nervioso hasta calmarse, en
	# vez de quedarse plantado mirando a un punto fijo hasta que se le pase. De
	# paso la memoria no sobrevive a la investigación (RT-05).
	if _llego_a(_ultima_posicion_conocida):
		_tiene_memoria = false


## Merodear: elegir un sitio cerca, pararse a encararlo, ir, y repetir.
##
## El orden importa. Girar **durante la parada** es lo que hace legible un
## recorrido al azar: no puedes aprender a dónde va, pero siempre ves cuándo
## va a cambiar. Si camina, puedes cruzar por detrás; si se ha parado, no.
##
## Lo usan dos conductas, y cada una decide a qué velocidad y con qué pausa.
##
## Rutina se para: es tranquila y tiene que poder leerse para que planifiques.
## Búsqueda **no se para**, porque acaba de perderte y ahí ese contrato no
## aplica — pararse dos segundos en ese momento se lee como «ha dejado de
## buscarme», que es justo lo contrario de lo que está pasando.
##
## `anclado`: los destinos se eligen alrededor del sitio donde te perdió, no
## alrededor de donde está él (la Búsqueda; ver _elegir_merodeo).
func _merodear(delta: float, pausa: float, anclado: bool = false) -> void:
	_detenerse_al_llegar = true

	if not _tiene_merodeo:
		var elegido: bool = (
			_elegir_merodeo(_ultima_posicion_conocida, vision_radius, true) if anclado
			else _elegir_merodeo(global_position, wander_radius, false)
		)
		if not elegido:
			# Ningún sitio válido cerca: se queda quieto y lo reintenta al
			# fotograma siguiente. El peor caso es quedarse parado.
			_tiene_destino = false
			return
		# Un poco de azar en la parada: desincroniza a los infectados entre sí
		# y evita que el ritmo suene a metrónomo.
		_pausa_restante = pausa * randf_range(0.8, 1.2)

	if _pausa_restante > 0.0:
		_pausa_restante -= delta
		# Parado, pero ya encarando el sitio al que va. El cono barre aquí.
		_tiene_destino = false
		return

	_destino = _destino_merodeo
	_tiene_destino = true

	if _llego_a(_destino_merodeo):
		_tiene_merodeo = false


## Elige un punto al azar cerca, sobre la malla. Devuelve si lo consiguió.
##
## En anillo y no en disco: con una distancia mínima, para que no dé saltitos de
## veinte píxeles que se leerían como un temblor en vez de como merodeo.
##
## El anillo se centra en `centro` con radio `radio`: en Rutina y Alerta es su
## propia posición y wander_radius, así que va derivando por el mapa. En la
## Búsqueda (RT-25, decisión del desarrollador) es el sitio donde te perdió y su
## vision_radius: ronda ese sitio y no se aleja de él. Con `anclado`, además, un
## punto que la malla desplace fuera del círculo se descarta.
func _elegir_merodeo(centro: Vector2, radio: float, anclado: bool) -> bool:
	var mapa: RID = _agent.get_navigation_map()
	var minimo: float = radio * 0.5

	for _intento in INTENTOS_MERODEO:
		var rumbo := Vector2.from_angle(randf() * TAU)
		var tanteo: Vector2 = centro + rumbo * randf_range(minimo, radio)

		# La malla devuelve el punto navegable más cercano al tanteo, que puede
		# quedarse pegado al infectado si el tanteo cayó dentro de un muro.
		var punto: Vector2 = NavigationServer2D.map_get_closest_point(mapa, tanteo)
		# Un punto que no es de su malla (mapa vacío o de la carga anterior,
		# RT-34) no es un destino: es el (0, 0) de «todavía no sé».
		if not _es_de_mi_malla(mapa, punto):
			continue
		if anclado and punto.distance_to(centro) > radio:
			continue
		if global_position.distance_to(punto) >= minimo:
			_destino_merodeo = punto
			_tiene_merodeo = true
			return true

	return false


## Si el agente ya ha terminado su ruta HACIA ESE PUNTO en concreto.
##
## La segunda mitad de la condición no es un detalle: preguntada antes de
## entregarle el destino, la navegación contesta «terminada» simplemente porque
## todavía no tiene nada que recorrer.
func _llego_a(punto: Vector2) -> bool:
	# Sin ninguna ruta entregada todavía, el agente tiene target_position (0,0) y
	# se da por terminado: «llegar» a (0,0) salía cierto por casualidad (RT-34).
	return _ruta_entregada and _agent.target_position.is_equal_approx(punto) and _agent.is_navigation_finished()


func _conducta_persecucion() -> void:
	_velocidad_actual = speed

	# La percepción acaba de refrescar la memoria con la posición del Player,
	# así que perseguir es sencillamente ir a la memoria.
	_destino = _ultima_posicion_conocida
	_tiene_destino = true

	# Perseguir no tiene llegada: el infectado sigue viniendo mientras te
	# detecte. Si se detuviera al «llegar», se aparcaría a la distancia de
	# tolerancia del agente y no te alcanzaría nunca.
	_detenerse_al_llegar = false


func _conducta_busqueda(delta: float) -> void:
	if not _tiene_memoria:
		# Nunca llegó a ver al Player: no hay nada que buscar.
		cambiar_estado(Estado.RUTINA)
		return

	# El tiempo es la ÚNICA autoridad sobre cuándo se rinde.
	#
	# Llegar al punto recordado NO termina la búsqueda. Si lo hiciera, bastaría
	# con perderle de vista estando encima de él —lo que pasa en cuanto sales de
	# su cono sin alejarte— para que se rindiera en el primer fotograma: la
	# memoria ya está donde él está, así que «he llegado» es cierto de entrada.
	# Y de paso, los segundos que el GDD asigna a cada fase no gobernarían nada.
	_search_countdown -= delta
	if _search_countdown <= 0.0:
		# Al rendirse olvida dónde te vio. La agitación que le queda lo devolverá
		# a Alerta, y con memoria Alerta volvería caminando al punto recordado
		# antes de calmarse; sin memoria, esa agitación se gasta deambulando
		# nervioso desde donde está: se le ve calmarse (RT-04 d).
		_tiene_memoria = false
		cambiar_estado(Estado.RUTINA)
		return

	_detenerse_al_llegar = true

	if not _ya_en_la_memoria:
		# Corriendo hacia donde te vio, a velocidad de caza.
		_velocidad_actual = speed
		_destino = _ultima_posicion_conocida
		_tiene_destino = true
		_ya_en_la_memoria = _llego_a(_ultima_posicion_conocida)
		return

	# Está donde te vio y no te ha encontrado. Afloja el paso y registra la zona
	# hasta que se le acabe la memoria. Merodear alrededor del punto es buscar:
	# cada destino se elige alrededor de ese punto, a lo que alcanza su vista,
	# así que ronda el sitio sin irse (RT-25).
	_velocidad_actual = wander_speed
	_merodear(delta, 0.0, true)


# --- Movimiento común --------------------------------------------------------

func _avanzar(delta: float) -> void:
	var deseada: Vector2 = Vector2.ZERO

	if _tiene_destino:
		_tick_repath(delta)

		var parar: bool = _detenerse_al_llegar and _agent.is_navigation_finished()
		if _ruta_entregada and not parar:
			# El agente devuelve el siguiente punto de la ruta que ya calculó.
			# Mismo patrón de movimiento que player.gd; lo único que cambia es
			# de dónde viene la dirección: allí del joystick, aquí de la navegación.
			var next_point: Vector2 = _agent.get_next_path_position()
			deseada = global_position.direction_to(next_point) * _velocidad_actual

	# Ya te tiene al alcance: no se mete en tu centro (ver DISTANCIA_CONTACTO).
	if _estado == Estado.PERSECUCION and global_position.distance_to(_ultima_posicion_conocida) < DISTANCIA_CONTACTO:
		deseada = Vector2.ZERO

	# Se guarda antes de sumar la repulsión, porque esto es a dónde QUIERE ir.
	# La mirada lee este dato y no la velocidad final: si leyera la velocidad,
	# un empujón de un compañero le giraría la cabeza.
	_rumbo = deseada.normalized()

	# La separación se aplica siempre, incluso parado: si no, se apilarían unos
	# encima de otros al llegar o al quedarse en rutina.
	velocity = deseada + _separation()
	move_and_slide()


## Dibujo de depuración: el oído debajo y la vista encima. En espacio local, que
## aquí coincide con el global porque el nodo nunca rota: lo que gira es la
## mirada, no el cuerpo.
func _draw() -> void:
	if mostrar_oido:
		_dibujar_oido()
	if mostrar_vision:
		_dibujar_vision()


## Hasta dónde oye: a quemarropa (moverse agachado), caminando y corriendo. Sólo
## los ruidos que llegan a su umbral, así que Alteración sólo tiene el círculo de
## correr. Los ruidos de caminar y correr se los pregunta al Player en vez de
## copiarlos, para que el dibujo no mienta si se afinan; sin Player a la vista
## (protegido o muerto) usa la escala del GDD, 1 y 3.
func _dibujar_oido() -> void:
	var caminar: float = 1.0
	var correr: float = 3.0
	var jugador: Node2D = _jugador()
	if jugador != null and jugador.get("walk_noise") is float and jugador.get("run_noise") is float:
		caminar = jugador.get("walk_noise")
		correr = jugador.get("run_noise")
	if RUIDO_A_QUEMARROPA >= noise_threshold:
		draw_arc(Vector2.ZERO, close_radius, 0.0, TAU, 32, AZUL_OIDO, 1.0)
	if caminar > 0.0 and caminar >= noise_threshold:
		draw_arc(Vector2.ZERO, hearing_radius * caminar, 0.0, TAU, TRAMOS_OIDO, AZUL_OIDO, 2.0)
	if correr > 0.0 and correr >= noise_threshold:
		draw_arc(Vector2.ZERO, hearing_radius * correr, 0.0, TAU, TRAMOS_OIDO, AZUL_OIDO_TENUE, 1.5)


## El cono en V saliendo de los ojos, el alcance corto y el alcance total.
##
## La V arranca en el borde del cuerpo y no en su centro, que es donde de verdad
## se mide el ángulo. Son 24 px de diferencia en el vértice, imperceptibles, y a
## cambio se lee como una mirada en vez de como un gráfico de sectores.
func _dibujar_vision() -> void:
	var encara: float = _mirada.angle()
	var medio_cono: float = deg_to_rad(vision_angle) / 2.0

	if vision_angle >= 360.0:
		draw_arc(Vector2.ZERO, vision_radius, 0.0, TAU, TRAMOS_CONO, AMARILLO_BORDE, 1.5)
		draw_arc(Vector2.ZERO, close_radius, 0.0, TAU, 32, ROJO_CERCA, 2.0)
		return

	# La cuña: el vértice en los ojos y el borde exterior siguiendo el arco.
	var ojos: Vector2 = _mirada * RADIO_CUERPO
	var cunya := PackedVector2Array([ojos])
	for k in TRAMOS_CONO + 1:
		var avance: float = float(k) / float(TRAMOS_CONO)
		var angulo: float = encara - medio_cono + 2.0 * medio_cono * avance
		cunya.append(Vector2.from_angle(angulo) * vision_radius)

	draw_colored_polygon(cunya, AMARILLO_RELLENO)
	draw_line(ojos, Vector2.from_angle(encara - medio_cono) * vision_radius, AMARILLO_BORDE, 1.5)
	draw_line(ojos, Vector2.from_angle(encara + medio_cono) * vision_radius, AMARILLO_BORDE, 1.5)
	draw_arc(Vector2.ZERO, vision_radius, encara - medio_cono, encara + medio_cono,
		TRAMOS_CONO, AMARILLO_BORDE, 1.5)

	# El alcance corto, que no depende de hacia dónde mire.
	draw_arc(Vector2.ZERO, close_radius, 0.0, TAU, 32, ROJO_CERCA, 2.0)


## Pone la región de navegación de su mundo (la llama World al crearlo). RID()
## vacío significa «mi mundo no tiene malla»: no arrancará y lo avisará (RT-40).
## Un infectado colocado a mano, sin esta llamada, acepta cualquier región.
func usar_region_de_navegacion(region: RID) -> void:
	_region_esperada = region
	_region_asignada = true


## Si `punto` está sobre la malla de SU mundo. Sincronizado no significa que ya
## tenga suelo: en Godot 4.6 la malla entra en el mapa de forma asíncrona y la
## primera iteración puede llegar vacía, con map_get_closest_point() devolviendo
## (0,0) (FIX-NAV-01). Y tras recargar la escena, el suelo que aparece puede ser
## el de la carga anterior (RT-34): por eso, si World dijo cuál es su región,
## el dueño del punto más cercano tiene que ser ésa.
func _es_de_mi_malla(mapa: RID, punto: Vector2) -> bool:
	var dueno: RID = NavigationServer2D.map_get_closest_point_owner(mapa, punto)
	if not dueno.is_valid():
		return false
	if _region_asignada:
		return _region_esperada.is_valid() and dueno == _region_esperada
	return true


## RT-40: no distinguir «la malla aún no ha entrado» de «no hay malla» dejaba a
## los infectados como estatuas ciegas para siempre y sin ningún aviso. Pasado
## ESPERA_MAXIMA_MALLA avisa una vez con el motivo; sigue esperando por si llega.
func _vigilar_espera_de_malla(mapa: RID, delta: float) -> void:
	_esperando_malla += delta
	if _aviso_sin_malla_dado or _esperando_malla < ESPERA_MAXIMA_MALLA:
		return
	_aviso_sin_malla_dado = true
	var motivo: String = "la malla de su mundo no ha entrado en el mapa de navegación"
	if _region_asignada and not _region_esperada.is_valid():
		motivo = "su mundo no tiene nodo Navigation"
	elif NavigationServer2D.map_get_regions(mapa).is_empty():
		motivo = "el mapa de navegación no tiene ninguna región"
	push_warning(
		"Infectado '%s': lleva %.1f s sin malla de navegación (%s). No se moverá ni percibirá hasta que la haya."
		% [name, _esperando_malla, motivo]
	)


func _try_start_navigation(delta: float) -> void:
	# El servidor de navegación no está operativo al arrancar: necesita varios
	# fotogramas de física para sincronizar el mapa. Antes de eso, cualquier
	# consulta devuelve (0,0) — que parece «aquí no hay suelo» y en realidad
	# significa «todavía no sé dónde estás».
	#
	# Contar fotogramas sería frágil: el número cambia según el contexto y el
	# dispositivo. map_get_iteration_id() vale 0 hasta la primera sincronización,
	# así que preguntamos al servidor en lugar de adivinar.
	var mapa: RID = _agent.get_navigation_map()
	if NavigationServer2D.map_get_iteration_id(mapa) == 0 or not _es_de_mi_malla(mapa, global_position):
		_vigilar_espera_de_malla(mapa, delta)
		return

	# Desfase inicial aleatorio dentro del propio intervalo: reparte a los
	# infectados por distintos fotogramas en lugar de sincronizarlos a todos.
	_repath_countdown = randf_range(0.0, repath_interval)
	_navigation_started = true


func _tick_repath(delta: float) -> void:
	# El temporizador es la ÚNICA autoridad sobre cuándo se recalcula la ruta.
	# Ningún cambio de conducta lo adelanta: si lo hiciera, oscilar en el borde
	# del radio de detección forzaría un recálculo por fotograma —60 por segundo
	# en vez de 4— y además sincronizaría a todos los infectados que detectasen
	# al Player a la vez, anulando el desfase de arriba.
	_repath_countdown -= delta
	if _repath_countdown > 0.0:
		return

	_repath_countdown = repath_interval
	_agent.target_position = _destino
	_ruta_entregada = true


func _separation() -> Vector2:
	# Los infectados no chocan físicamente entre sí: comparten capa propia y
	# sólo colisionan con el mundo. Sin esto se solaparían hasta parecer uno solo.
	#
	# Coste: cada infectado mira a los demás, así que crece con el cuadrado de
	# cuántos haya. Con los 4 a 20 previstos son unas pocas restas por fotograma.
	var push: Vector2 = Vector2.ZERO

	for otro in get_tree().get_nodes_in_group(GROUP):
		if otro == self:
			continue

		var hacia: Vector2 = global_position - (otro as Node2D).global_position
		var distancia: float = hacia.length()
		if distancia <= 0.0 or distancia >= separation_radius:
			continue

		# Cuanto más cerca, más empuja: nulo al borde del radio, máximo al centro.
		push += hacia.normalized() * (1.0 - distancia / separation_radius)

	return push * separation_strength


# --- Ataque y Daño -----------------------------------------------------------

func _procesar_ataque(delta: float) -> void:
	# El temporizador mide el tiempo desde el último golpe y corre SIEMPRE,
	# esté el Player dentro o fuera del alcance (RT-18). Antes se ponía a cero al
	# salir, así que salir y volver a entrar daba un golpe nuevo al instante: la
	# cadencia la marcaban las reentradas y no attack_cooldown.
	_attack_timer = maxf(_attack_timer - delta, 0.0)

	if _target_in_range == null:
		return

	if not is_instance_valid(_target_in_range) or not _target_in_range.is_in_group(PLAYER_GROUP):
		_target_in_range = null
		return

	# Lo tiene encima pero no puede golpearle (no le ha notado, o está
	# protegido). Como el temporizador sigue corriendo, el golpe llega en cuanto
	# puede, sin esperar otro cooldown. Sin esto, quien ya estuviera encima no
	# le pegaría nunca: body_entered sólo se dispara al entrar.
	if not _puede_golpear(_target_in_range):
		return

	if _attack_timer <= 0.0:
		_attack_timer = attack_cooldown
		_aplicar_dano_al_objetivo()


## Una vez por infectado, la primera vez que percibe al Player: el alcance del
## golpe (radio del AttackArea + media silueta del Player) vive en dos escenas
## distintas, y si DISTANCIA_CONTACTO lo alcanza, al perseguir se pararía sin
## llegar a golpear. No rompe nada visible, así que tiene que gritar (convención 7).
func _comprobar_contacto(jugador: Node2D) -> void:
	if _contacto_comprobado:
		return
	_contacto_comprobado = true
	if _attack_area == null or not jugador.has_method("media_silueta"):
		return
	var forma := _attack_area.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if forma == null or not (forma.shape is CircleShape2D):
		return
	var alcance: float = (forma.shape as CircleShape2D).radius + jugador.media_silueta()
	if DISTANCIA_CONTACTO >= alcance:
		push_warning(
			"Infectado: DISTANCIA_CONTACTO (%.0f px) no queda por debajo del alcance del golpe (%.0f px): al perseguir se parará sin llegar a golpear."
			% [DISTANCIA_CONTACTO, alcance]
		)


## Si el Player está protegido tras reaparecer (RT-16): ni se le percibe ni se
## le ataca. Se pregunta al Player en vez de leerle el estado por dentro.
func _esta_protegido(jugador: Node) -> bool:
	return jugador.has_method("is_protected") and jugador.is_protected()


## Sólo golpea quien te ha notado (RT-02, decisión 2-B del desarrollador): tiene
## que estar en Alerta o más. Detectarte ya lo pone ahí en el mismo fotograma,
## así que «haberte detectado» queda incluido. Pasar a su espalda sin que te
## note no te hace daño, en ninguna fase. Y nunca a un Player protegido (RT-16).
func _puede_golpear(jugador: Node) -> bool:
	# RT-14: con daño 0 (un infectado inofensivo) ni lo intenta; si no,
	# HealthComponent rechazaría cada golpe con un aviso en consola.
	return damage_amount > 0.0 and _estado != Estado.RUTINA and not _esta_protegido(jugador)


func _aplicar_dano_al_objetivo() -> void:
	if not is_instance_valid(_target_in_range):
		return

	if _target_in_range.has_method("receive_damage"):
		_target_in_range.receive_damage(damage_amount)
	elif _target_in_range.has_node("HealthComponent"):
		var health: Node = _target_in_range.get_node("HealthComponent")
		if health.has_method("take_damage"):
			health.take_damage(damage_amount)


func _on_attack_area_body_entered(body: Node2D) -> void:
	if not body.is_in_group(PLAYER_GROUP):
		return

	_target_in_range = body
	# El primer contacto golpea al instante (tarea 4.1), pero sólo si ya pasó
	# el cooldown desde el último golpe: volver a entrar no lo salta (RT-18).
	if not _puede_golpear(body) or _attack_timer > 0.0:
		return
	_attack_timer = attack_cooldown
	_aplicar_dano_al_objetivo()


func _on_attack_area_body_exited(body: Node2D) -> void:
	# Salir del alcance ya no reinicia el temporizador (RT-18): sigue contando
	# el tiempo desde el último golpe.
	if body == _target_in_range:
		_target_in_range = null
