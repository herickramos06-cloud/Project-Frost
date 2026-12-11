extends CharacterBody2D
## Controla el movimiento top-down del jugador en 8 direcciones, con tres modos
## de marcha (agachado, caminando y corriendo, tarea 10.1) y el ruido que hace
## cada uno (tarea 10.2).
##
## La dirección y la intención de correr o agacharse llegan sólo por el
## InputManager: el Player no sabe si vienen del teclado, del joystick o de un
## botón táctil. Lo que sí decide el Player es qué modo resulta de esas
## intenciones (ver _resolver_modo()), y si se mueve y cuánto ruido hace: quien
## quiera saberlo le pregunta (is_moving(), noise_level()).

## Emitida cuando el jugador muere. World la escucha para gestionar la
## reaparición (crea un Player nuevo, protegido, en el punto de reaparición).
signal player_died

## Modos de marcha (GDD v2 §4). Sólo uno a la vez, resuelto en cada paso de física.
enum MoveMode { CROUCH, WALK, RUN }

## Las tres velocidades viven aquí y en ningún otro sitio, en píxeles por segundo.
## Los valores son los del GDD v2 §4, pendientes de afinar en el teléfono.
##
## Velocidad caminando, el modo por defecto.
@export_range(0.0, 1000.0, 1.0, "or_greater") var speed: float = 180.0
## Velocidad agachado: el modo lento y silencioso.
@export_range(0.0, 1000.0, 1.0, "or_greater") var crouch_speed: float = 90.0
## Velocidad corriendo: la huida. Abre distancia a un Hostilidad (220 px/s),
## pero hace ruido.
@export_range(0.0, 1000.0, 1.0, "or_greater") var run_speed: float = 320.0

## El ruido de cada modo mientras se mueve, en la escala del GDD v2 §4, que es la
## misma con la que cada fase compara su umbral de oído. Quieto, 0 en cualquier
## modo (ver noise_level()). Viven aquí, junto a las velocidades.
##
## Ruido agachado: el sigilo.
@export_range(0.0, 10.0, 0.1, "or_greater") var crouch_noise: float = 0.0
## Ruido caminando.
@export_range(0.0, 10.0, 0.1, "or_greater") var walk_noise: float = 1.0
## Ruido corriendo. En el GDD es el único que llega al umbral de un Alteración.
@export_range(0.0, 10.0, 0.1, "or_greater") var run_noise: float = 3.0

## Grupo por el que los infectados localizan al jugador.
## Un grupo en lugar de una ruta escrita a mano: el infectado no necesita saber
## dónde vive el Player dentro del árbol, y si el Player sale del árbol el grupo
## deja de contenerlo solo, sin referencias obsoletas que revalidar.
const GROUP: StringName = &"player"

## Parpadeo PROVISIONAL mientras está protegido (RT-27, RT-54): sin una señal
## visual los 3 s de protección no se perciben. Se sustituirá por el efecto
## definitivo cuando llegue el arte. Periodo de un ciclo completo, en segundos.
const PARPADEO_PERIODO: float = 0.2
## Opacidad del sprite en la fase «apagada» del parpadeo.
const PARPADEO_ALFA: float = 0.35

## Por debajo de esta velocidad al cuadrado, en px²/s², el Player está quieto.
## Es el mismo umbral que usa hoy la vista del infectado cuando le lee la
## velocidad: lo que el ojo ve moverse es lo que el oído oye. Cuando la vista
## pase a preguntar is_moving(), el número vivirá sólo aquí.
const MOVIMIENTO_MINIMO_CUADRADO: float = 0.001

var _move_mode: MoveMode = MoveMode.WALK

@onready var _colision: CollisionShape2D = $CollisionShape2D
@onready var _health: Node = $HealthComponent
@onready var _sprite: CanvasItem = get_node_or_null("Sprite2D")


func _ready() -> void:
	add_to_group(GROUP)

	# La percepción del infectado pide una media silueta y la usa mire desde
	# donde mire. Eso sólo vale con un cuerpo redondo: una cápsula alta se ve
	# casi el doble de ancha desde el lado que desde arriba, y ahí un solo
	# número deja de describirla.
	if not (_colision.shape is CircleShape2D):
		push_warning("Player: el cuerpo no es un círculo, así que su silueta cambia según desde dónde se le mire y la línea de visión del infectado la medirá mal.")

	_comprobar_ajustes_de_marcha()
	_health.died.connect(_on_died)


func _process(_delta: float) -> void:
	_actualizar_parpadeo()


func _physics_process(_delta: float) -> void:
	_move_mode = _resolver_modo()
	velocity = InputManager.get_move_direction() * _velocidad_de(_move_mode)
	move_and_slide()


## El modo de marcha de ahora mismo. Lo usa noise_level() y lo leerá el
## indicador de la tarea 10.5. Se conserva aunque esté quieto: agachado y
## quieto sigue agachado, aunque quieto no hace ruido.
func move_mode() -> MoveMode:
	return _move_mode


## Si se está moviendo de verdad: con la velocidad que le queda después de
## chocar, no con la que pide la entrada. Empujar un muro de frente es estar
## quieto; deslizarse a lo largo de él, moverse.
func is_moving() -> bool:
	return velocity.length_squared() > MOVIMIENTO_MINIMO_CUADRADO


## Cuánto ruido hace ahora mismo: el de su modo si se mueve, 0 si está quieto.
## El infectado lo preguntará (tarea 10.3) igual que pregunta media_silueta():
## el Player no sabe quién escucha.
##
## Sale del modo y no de la velocidad (decisión del 2026-12-09): con medio
## joystick se camina a la velocidad de agachado, y aun así suena a caminar.
## Agacharse es la acción de sigilo que el jugador elige y puede ver; la
## inclinación exacta del pulgar no se ve ni se controla bien en un teléfono.
## Si el ruido dependiera de la velocidad, agacharse sobraría con joystick.
func noise_level() -> float:
	if not is_moving():
		return 0.0
	return _ruido_de(_move_mode)


## Qué modo resulta de lo que pide el jugador. Prioridad: correr > agacharse > caminar.
##
## Correr gana porque es la huida: quien lo pide lo pide en peligro, y un botón
## de huir que no responde es lo peor que puede pasar en un juego de sigilo.
## Además, si agacharse acaba siendo un interruptor en el táctil (recomendación
## para la 10.4), es la única prioridad que deja huir sin quitarlo antes. Al
## soltar correr, si sigue pidiendo agacharse, vuelve a agacharse.
##
## Aquí se añadirá lo que impida un modo (aguante, un conducto donde no cabe de
## pie): es el Player quien sabe si puede, no la entrada.
func _resolver_modo() -> MoveMode:
	if InputManager.is_run_requested():
		return MoveMode.RUN
	if InputManager.is_crouch_requested():
		return MoveMode.CROUCH
	return MoveMode.WALK


## Única correspondencia entre modo y velocidad.
func _velocidad_de(modo: MoveMode) -> float:
	match modo:
		MoveMode.CROUCH:
			return crouch_speed
		MoveMode.RUN:
			return run_speed
	return speed


## Única correspondencia entre modo y ruido en marcha.
func _ruido_de(modo: MoveMode) -> float:
	match modo:
		MoveMode.CROUCH:
			return crouch_noise
		MoveMode.RUN:
			return run_noise
	return walk_noise


## Velocidades y ruidos sólo tienen sentido ordenados. Si se desordenan al
## afinarlos (agachado más rápido o más ruidoso que caminando, correr más lento
## o más silencioso) no se rompe nada: los modos pierden su razón de ser y el
## juego se siente mal. Por eso se avisa al arrancar.
func _comprobar_ajustes_de_marcha() -> void:
	if not (0.0 < crouch_speed and crouch_speed < speed and speed < run_speed and is_finite(run_speed)):
		push_warning("Player: las velocidades deben cumplir 0 < agachado < caminar < correr, y son %s · %s · %s." % [str(crouch_speed), str(speed), str(run_speed)])
	if not (0.0 <= crouch_noise and crouch_noise < walk_noise and walk_noise < run_noise and is_finite(run_noise)):
		push_warning("Player: los ruidos deben cumplir 0 ≤ agachado < caminar < correr, y son %s · %s · %s." % [str(crouch_noise), str(walk_noise), str(run_noise)])


## Cuánto sobresale el cuerpo a cada lado de su centro, en píxeles.
##
## La forma del Player es asunto del Player: el infectado pregunta en vez de
## leerle el CollisionShape2D por dentro. Así este número no acaba copiado en
## otro archivo, donde podría desincronizarse en silencio el día que el cuerpo
## cambie de tamaño.
func media_silueta() -> float:
	var forma: Shape2D = _colision.shape
	if forma is CircleShape2D:
		return (forma as CircleShape2D).radius
	if forma is CapsuleShape2D:
		return (forma as CapsuleShape2D).radius
	return 0.0


## Punto de entrada para recibir daño desde cualquier fuente. El infectado
## llama aquí; el Player delega en su HealthComponent. Si algún día hay más
## fuentes de daño (trampas, frío), todas pasan por el mismo sitio.
func receive_damage(amount: float) -> void:
	_health.take_damage(amount)


## Protege al jugador durante `segundos`: no recibe daño y los infectados no lo
## perciben ni le atacan. Es lo que hace World al reaparecer (RT-16) y lo que
## usarán los checkpoints de los capítulos.
##
## Protegerlo no lo saca del grupo: la cámara y todo lo que lo localiza por
## grupo lo sigue encontrando. Son los infectados los que preguntan
## is_protected() y deciden ignorarlo.
##
## El reloj vive en el HealthComponent, que es quien valida los segundos y no
## protege a un muerto: un solo reloj, sin dos versiones que discrepen (RT-43).
func proteger(segundos: float) -> void:
	_health.grant_protection(segundos)


## Si está protegido ahora mismo (ver proteger()).
func is_protected() -> bool:
	return _health.is_protected()


## Mientras está protegido el sprite parpadea; al acabar vuelve a ser opaco.
func _actualizar_parpadeo() -> void:
	if _sprite == null:
		return
	if is_protected():
		var encendido: bool = fmod(_health.protection_remaining(), PARPADEO_PERIODO) >= PARPADEO_PERIODO * 0.5
		_sprite.modulate.a = 1.0 if encendido else PARPADEO_ALFA
	elif _sprite.modulate.a != 1.0:
		_sprite.modulate.a = 1.0


## El HealthComponent avisa de que la salud llegó a cero.
func _on_died() -> void:
	# Desactiva el movimiento: el jugador deja de responder a la entrada.
	set_physics_process(false)
	velocity = Vector2.ZERO

	# Sale del grupo para que los infectados dejen de percibirlo al instante.
	# Sin esto, _jugador() seguiría devolviéndolo y la percepción leería
	# una posición que ya no se actualiza.
	remove_from_group(GROUP)

	player_died.emit()
