extends Node
## Componente de salud. Gestiona puntos de vida, recepción de daño e
## invulnerabilidad temporal tras cada golpe.
##
## Se conecta al nodo padre mediante señales: el componente no sabe qué es su
## dueño ni qué hace al morir. Eso lo decide quien escuche `died`.

## Emitida cada vez que la salud cambia. Incluye el valor nuevo y el máximo
## para que un HUD futuro pueda pintar la barra sin preguntar nada más.
signal health_changed(current: float, maximum: float)

## Emitida una sola vez cuando la salud llega a cero. No se vuelve a emitir
## aunque se siga llamando a take_damage después.
signal died

const DEFAULT_MAX_HEALTH: float = 100.0
const DEFAULT_INVULNERABILITY_DURATION: float = 0.0

## Salud máxima. Editable desde el inspector para poder ajustarla por perfil
## o por dificultad sin tocar código.
@export var max_health: float = DEFAULT_MAX_HEALTH:
	set(value):
		if not _is_valid_max_health(value):
			if not _is_valid_max_health(max_health):
				max_health = DEFAULT_MAX_HEALTH
			push_warning(
				"HealthComponent: max_health inválida (%s), se mantiene %.2f."
				% [str(value), max_health]
			)
			return
		if max_health == value:
			return
		max_health = value
		if _initialized:
			if not is_finite(_current_health):
				_current_health = 0.0
			_current_health = clampf(_current_health, 0.0, max_health)
			health_changed.emit(_current_health, max_health)

## Segundos de invulnerabilidad tras recibir un golpe. Impide que varias
## fuentes de daño simultáneas descuenten vida en el mismo instante.
## En 0.0 la invulnerabilidad está desactivada: el cooldown vive en el
## atacante, no en la víctima.
@export var invulnerability_duration: float = DEFAULT_INVULNERABILITY_DURATION:
	set(value):
		if not _is_valid_invulnerability_duration(value):
			if not _is_valid_invulnerability_duration(invulnerability_duration):
				invulnerability_duration = DEFAULT_INVULNERABILITY_DURATION
			push_warning(
				"HealthComponent: invulnerability_duration inválida (%s), se mantiene %.2f."
				% [str(value), invulnerability_duration]
			)
			return
		invulnerability_duration = value

var _current_health: float = DEFAULT_MAX_HEALTH
var _dead: bool = false
var _invulnerable: bool = false
var _invulnerability_timer: float = 0.0
var _initialized: bool = false

# Protección: segundos en los que no recibe daño y los infectados no lo ven
# (ver grant_protection). Es el ÚNICO reloj de la protección (RT-43): antes
# había otro en el Player y podían discrepar. Va aparte de la invulnerabilidad
# por golpe para que reset() y los i-frames no se pisen.
var _proteccion_restante: float = 0.0


func _ready() -> void:
	_sanitize_max_health()
	_sanitize_invulnerability_duration()
	_current_health = max_health
	_initialized = true


func _physics_process(delta: float) -> void:
	if _proteccion_restante > 0.0:
		_proteccion_restante = maxf(_proteccion_restante - delta, 0.0)
	if not _invulnerable:
		return
	_invulnerability_timer -= delta
	if _invulnerability_timer <= 0.0:
		_invulnerable = false


## Resta `amount` puntos de salud. Respeta la invulnerabilidad y la protección,
## y no hace nada si ya está muerto. Rechaza cantidades negativas, cero y no
## finitas (NaN, INF). Devuelve true si el daño se aplicó.
func take_damage(amount: float) -> bool:
	# --- RT-01: rechazo de valores inválidos ---
	if not is_finite(amount) or amount <= 0.0:
		push_warning(
			"HealthComponent: take_damage() rechazó amount = %s (debe ser un float positivo finito)."
			% str(amount)
		)
		return false
	if _dead or _invulnerable or is_protected():
		return false

	# --- RT-44: todo el estado se fija ANTES de avisar ---
	# Un oyente de health_changed que volviera a dañar (un HUD, un sangrado)
	# entraba con _dead aún en false y provocaba un died doble.
	_current_health = clampf(_current_health - amount, 0.0, max_health)
	var murio: bool = _current_health <= 0.0
	if murio:
		_dead = true
	if invulnerability_duration > 0.0:
		_invulnerable = true
		_invulnerability_timer = invulnerability_duration

	health_changed.emit(_current_health, max_health)
	if murio:
		died.emit()

	return true


## Invulnerabilidad pedida desde fuera, no causada por un golpe: al reaparecer
## (RT-16) y, más adelante, al volver de un checkpoint o de una cinemática.
## Nunca acorta una invulnerabilidad que ya dure más. Rechaza segundos no
## positivos o no finitos, y no hace nada si ya está muerto.
func grant_invulnerability(seconds: float) -> void:
	if not is_finite(seconds) or seconds <= 0.0:
		push_warning(
			"HealthComponent: grant_invulnerability() rechazó seconds = %s (debe ser un float positivo finito)."
			% str(seconds)
		)
		return
	if _dead:
		return
	_invulnerability_timer = maxf(_invulnerability_timer, seconds) if _invulnerable else seconds
	_invulnerable = true


## Si ahora mismo no puede recibir daño por invulnerabilidad (la de cada golpe
## o la de grant_invulnerability). La protección se pregunta con is_protected().
func is_invulnerable() -> bool:
	return _invulnerable


## Protección al reaparecer (RT-16) y, más adelante, al volver de un checkpoint
## o de una cinemática: durante `seconds` no recibe daño y los infectados no lo
## perciben ni le atacan (lo preguntan a través de Player.is_protected()).
## Nunca acorta una protección que ya dure más. Rechaza segundos no positivos o
## no finitos con un aviso, y no hace nada si ya está muerto: un «muerto
## protegido» no tiene sentido (RT-43).
func grant_protection(seconds: float) -> void:
	if not is_finite(seconds) or seconds <= 0.0:
		push_warning(
			"HealthComponent: grant_protection() rechazó seconds = %s (debe ser un float positivo finito)."
			% str(seconds)
		)
		return
	if _dead:
		return
	_proteccion_restante = maxf(_proteccion_restante, seconds)


## Si está protegido ahora mismo (ver grant_protection()).
func is_protected() -> bool:
	return _proteccion_restante > 0.0


## Segundos de protección que quedan; 0 si no está protegido.
func protection_remaining() -> float:
	return _proteccion_restante


## Salud actual. Lectura externa sin exponer el campo.
func current_health() -> float:
	return _current_health


## Si ya ha muerto.
func is_dead() -> bool:
	return _dead


## Deja el componente como recién creado: salud al máximo, sin muerte, sin
## invulnerabilidad y sin protección. No revive al Player por sí solo (no le
## devuelve el grupo ni la física): hoy la reaparición crea un Player nuevo
## (RT-06), y un revivir futuro tendrá que hacer también esa parte (RT-43).
func reset() -> void:
	_sanitize_max_health()
	_sanitize_invulnerability_duration()
	_dead = false
	_invulnerable = false
	_invulnerability_timer = 0.0
	_proteccion_restante = 0.0
	_current_health = max_health
	health_changed.emit(_current_health, max_health)


func _is_valid_max_health(value: float) -> bool:
	return is_finite(value) and value > 0.0


func _is_valid_invulnerability_duration(value: float) -> bool:
	return is_finite(value) and value >= 0.0


## Garantiza que max_health sea un valor finito y positivo.
## Si alguien lo fijó a 0, negativo, NaN o INF desde el inspector o por
## código, se restaura al valor por defecto y se avisa en consola.
func _sanitize_max_health() -> void:
	if _is_valid_max_health(max_health):
		return
	push_warning(
		"HealthComponent: max_health inválida (%s), restaurada a 100.0."
		% str(max_health)
	)
	max_health = DEFAULT_MAX_HEALTH


## Garantiza que invulnerability_duration sea un valor finito y no negativo.
## Si alguien lo fijó a negativo, NaN o INF, se restaura a 0.0 y se avisa en consola.
func _sanitize_invulnerability_duration() -> void:
	if _is_valid_invulnerability_duration(invulnerability_duration):
		return
	push_warning(
		"HealthComponent: invulnerability_duration inválida (%s), restaurada a 0.0."
		% str(invulnerability_duration)
	)
	invulnerability_duration = DEFAULT_INVULNERABILITY_DURATION
