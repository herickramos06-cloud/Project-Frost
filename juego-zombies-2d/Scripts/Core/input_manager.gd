extends Node
## Único puente entre la entrada y la jugabilidad (GDD v2 §09, convención 05).
## El Player pregunta aquí qué quiere hacer el jugador y nunca lee el teclado ni
## el joystick por su cuenta: añadir una fuente de entrada (los botones táctiles
## de la tarea 10.4, un mando) no toca al Player.
##
## Dos fuentes que se combinan, no se eligen:
## - Táctil: el joystick y, desde la 10.4, los botones empujan su estado con los
##   set_*. Cada control táctil se suelta solo al perder el foco, pausar u
##   ocultarse (RT-09, RT-21): quien empuja un estado es quien lo limpia.
## - Teclado: se lee aquí, a demanda, a través de las acciones de project.godot
##   (decisión del 2026-12-08: probar en PC y dejar abierta la vía PC).
##
## Entrega intenciones («quiere correr»), no modos de marcha: qué modo resulta y
## con qué prioridad lo decide el Player, que es quien sabe si puede correr o
## agacharse (tarea 10.1).

## Acciones de la sección [input] de project.godot. Si se renombran allí, hay que
## renombrarlas aquí; el motor avisa en cada consulta de una acción que no existe.
const ACCION_IZQUIERDA: StringName = &"move_left"
const ACCION_DERECHA: StringName = &"move_right"
const ACCION_ARRIBA: StringName = &"move_up"
const ACCION_ABAJO: StringName = &"move_down"
## Shift.
const ACCION_CORRER: StringName = &"run"
## Ctrl.
const ACCION_AGACHARSE: StringName = &"crouch"

var _joystick_direction: Vector2 = Vector2.ZERO
var _correr_tactil: bool = false
var _agacharse_tactil: bool = false


## El joystick táctil entrega aquí su vector, de longitud 0 a 1.
func set_joystick_vector(direction: Vector2) -> void:
	_joystick_direction = direction


## Hacia dónde quiere moverse el jugador: joystick y teclado sumados y limitados a
## longitud 1. Sigue siendo analógica (medio joystick, media velocidad), y el
## límite impide que las dos fuentes a la vez den más velocidad que una sola.
## La diagonal del teclado ya llega normalizada.
func get_move_direction() -> Vector2:
	var teclado: Vector2 = Input.get_vector(ACCION_IZQUIERDA, ACCION_DERECHA, ACCION_ARRIBA, ACCION_ABAJO)
	return (_joystick_direction + teclado).limit_length(1.0)


## Intención táctil de correr. La usará el botón de la tarea 10.4, que, como el
## joystick, tendrá que soltarla él mismo al perder el foco.
func set_run_intent(active: bool) -> void:
	_correr_tactil = active


## Intención táctil de agacharse. Igual que set_run_intent(): el botón decide si
## se mantiene pulsado o funciona como interruptor, y aquí sólo llega el estado.
func set_crouch_intent(active: bool) -> void:
	_agacharse_tactil = active


## Si el jugador pide correr, por cualquier fuente.
func is_run_requested() -> bool:
	return _correr_tactil or Input.is_action_pressed(ACCION_CORRER)


## Si el jugador pide agacharse, por cualquier fuente.
func is_crouch_requested() -> bool:
	return _agacharse_tactil or Input.is_action_pressed(ACCION_AGACHARSE)
