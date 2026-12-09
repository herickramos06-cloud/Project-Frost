extends CharacterBody2D
## Controla el movimiento top-down del jugador en 8 direcciones.

## Emitida cuando el jugador muere. World la escucha para gestionar la
## reaparición (crea un Player nuevo, protegido, en el punto de reaparición).
signal player_died

## Velocidad en píxeles por segundo. Editable desde el inspector.
@export var speed: float = 180.0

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

	_health.died.connect(_on_died)


func _process(_delta: float) -> void:
	_actualizar_parpadeo()


func _physics_process(_delta: float) -> void:
	# Lee el vector unificado de movimiento a través del InputManager global
	var direction := InputManager.get_move_direction()

	velocity = direction * speed
	move_and_slide()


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
	# Desactiva el movimiento: el jugador deja de responder al joystick.
	set_physics_process(false)
	velocity = Vector2.ZERO

	# Sale del grupo para que los infectados dejen de percibirlo al instante.
	# Sin esto, _jugador() seguiría devolviéndolo y la percepción leería
	# una posición que ya no se actualiza.
	remove_from_group(GROUP)

	player_died.emit()
