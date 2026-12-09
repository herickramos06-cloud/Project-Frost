extends SceneTree
## ============================================================
## TEST COMPLEMENTARIO: Hardening de HealthComponent
## Cubre RA-01, RA-04, RA-02 y regresión completa de RT-01.
##
## Ejecutar con:
##   godot --headless -s res://Tests/test_health_component_hardening.gd
## ============================================================

const HEALTH_SCRIPT: GDScript = preload("res://Scripts/Player/health_component.gd")

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	print("\n=== TEST HARDENING DE HEALTH COMPONENT (RA-01, RA-04, RA-02 + RT-01) ===\n")

	_run_ra01_tests()
	_run_ra04_tests()
	_run_ra02_tests()
	_run_rt01_regression_tests()
	_run_rt16_grant_tests()
	_run_rt44_tests()
	_run_rt43_tests()

	print("\n=== RESUMEN: %d PASS, %d FAIL ===" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _make_hc(initial_max: float = 100.0, initial_invuln: float = 0.0) -> Node:
	var hc: Node = Node.new()
	hc.set_script(HEALTH_SCRIPT)
	hc.max_health = initial_max
	hc.invulnerability_duration = initial_invuln
	hc._ready()
	return hc


func _assert(label: String, condition: bool) -> void:
	if condition:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s" % label)


# ---------------------------------------------------------------------------
# RA-01: Protección de max_health (pre y post _ready)
# ---------------------------------------------------------------------------
func _run_ra01_tests() -> void:
	print("[RA-01] Protección de max_health")

	# 1. Modificación válida de 100 a 150 post-_ready
	var hc := _make_hc(100.0)
	var signal_log: Array = []
	hc.health_changed.connect(func(cur: float, maximum: float): signal_log.append([cur, maximum]))
	hc.max_health = 150.0
	_assert(
		"RA-01: modificación válida 100 -> 150 actualiza max_health y mantiene current_health=100",
		hc.max_health == 150.0 and hc.current_health() == 100.0 and signal_log.size() == 1 and signal_log[0] == [100.0, 150.0]
	)

	# 2. Rechazo de valor negativo post-_ready (debe conservar 150.0)
	hc.max_health = -50.0
	_assert(
		"RA-01: rechazo de max_health = -50.0 mantiene valor válido 150.0",
		hc.max_health == 150.0 and hc.current_health() == 100.0 and is_finite(hc.current_health())
	)

	# 3. Rechazo de cero post-_ready
	hc.max_health = 0.0
	_assert(
		"RA-01: rechazo de max_health = 0.0 mantiene 150.0",
		hc.max_health == 150.0 and hc.current_health() == 100.0
	)

	# 4. Rechazo de NAN post-_ready
	hc.max_health = NAN
	_assert(
		"RA-01: rechazo de max_health = NAN mantiene 150.0 sin corromper estado",
		hc.max_health == 150.0 and is_finite(hc.max_health) and hc.current_health() == 100.0
	)

	# 5. Rechazo de INF y -INF post-_ready
	hc.max_health = INF
	var after_pos_inf: float = hc.max_health
	hc.max_health = -INF
	var after_neg_inf: float = hc.max_health
	_assert(
		"RA-01: rechazo de INF y -INF mantiene 150.0",
		after_pos_inf == 150.0 and after_neg_inf == 150.0 and is_finite(hc.current_health())
	)

	# 6. Reducción válida de max_health recorta _current_health al nuevo máximo
	hc.max_health = 60.0
	_assert(
		"RA-01: reducción válida 150 -> 60 acota _current_health de 100 a 60",
		hc.max_health == 60.0 and hc.current_health() == 60.0
	)

	# 7. Incremento válido con vida parcial no cura gratuitamente
	hc.take_damage(20.0) # current = 40
	hc.max_health = 120.0
	_assert(
		"RA-01: incremento 60 -> 120 con vida=40 mantiene current_health=40",
		hc.max_health == 120.0 and hc.current_health() == 40.0
	)

	# 8. Rechazo antes de _ready también funciona via set()
	var hc_pre := Node.new()
	hc_pre.set_script(HEALTH_SCRIPT)
	hc_pre.set("max_health", -50.0)
	hc_pre.set("max_health", NAN)
	hc_pre.set("max_health", INF)
	hc_pre._ready()
	_assert(
		"RA-01: asignaciones inválidas previas a _ready() se rechazan y mantienen 100.0",
		hc_pre.max_health == 100.0 and hc_pre.current_health() == 100.0
	)

	hc.free()
	hc_pre.free()


# ---------------------------------------------------------------------------
# RA-04: Protección de invulnerability_duration
# ---------------------------------------------------------------------------
func _run_ra04_tests() -> void:
	print("\n[RA-04] Protección de invulnerability_duration")

	var hc := _make_hc(100.0, 0.0)

	# 1. Duración válida de 1.5s post-_ready
	hc.invulnerability_duration = 1.5
	_assert(
		"RA-04: asignación válida post-_ready invulnerability_duration = 1.5",
		hc.invulnerability_duration == 1.5
	)

	# 2. Rechazo de valores negativos (-1.0) mantiene 1.5
	hc.invulnerability_duration = -1.0
	_assert(
		"RA-04: rechazo de -1.0 mantiene 1.5",
		hc.invulnerability_duration == 1.5
	)

	# 3. Rechazo de NAN mantiene 1.5
	hc.invulnerability_duration = NAN
	_assert(
		"RA-04: rechazo de NAN mantiene 1.5",
		hc.invulnerability_duration == 1.5 and is_finite(hc.invulnerability_duration)
	)

	# 4. Rechazo de INF y -INF mantiene 1.5
	hc.invulnerability_duration = INF
	var after_inf: float = hc.invulnerability_duration
	hc.invulnerability_duration = -INF
	var after_neg_inf: float = hc.invulnerability_duration
	_assert(
		"RA-04: rechazo de INF y -INF mantiene 1.5",
		after_inf == 1.5 and after_neg_inf == 1.5
	)

	# 5. Duración válida de 0.0 desactiva invulnerabilidad
	hc.invulnerability_duration = 0.0
	var hit1: bool = hc.take_damage(10.0)
	var hit2: bool = hc.take_damage(10.0)
	_assert(
		"RA-04: duración 0.0 permite golpes consecutivos inmediatos",
		hc.invulnerability_duration == 0.0 and hit1 and hit2 and hc.current_health() == 80.0
	)

	# 6. Asignación inválida pre-_ready
	var hc_pre := _make_hc(100.0, INF)
	_assert(
		"RA-04: INF pre-_ready rechazado, mantiene default 0.0",
		hc_pre.invulnerability_duration == 0.0
	)

	hc.free()
	hc_pre.free()


# ---------------------------------------------------------------------------
# RA-02: Limpieza del temporizador en reset()
# ---------------------------------------------------------------------------
func _run_ra02_tests() -> void:
	print("\n[RA-02] Limpieza de _invulnerability_timer en reset()")

	var hc := _make_hc(100.0, 2.0)
	var first_hit: bool = hc.take_damage(25.0)
	_assert(
		"RA-02 (setup): primer daño activa invulnerabilidad (timer=2.0)",
		first_hit and hc._invulnerable == true and hc._invulnerability_timer == 2.0
	)

	# Mientras está invulnerable, otro daño debe ser bloqueado
	var blocked_hit: bool = hc.take_damage(25.0)
	_assert(
		"RA-02 (setup): daño bloqueado durante invulnerabilidad",
		blocked_hit == false and hc.current_health() == 75.0
	)

	# Ejecutar reset() estando bajo invulnerabilidad
	hc.reset()
	_assert(
		"RA-02: reset() limpia _dead, _invulnerable, _invulnerability_timer == 0.0 y restaura salud",
		hc.is_dead() == false and hc._invulnerable == false and hc._invulnerability_timer == 0.0 and hc.current_health() == 100.0
	)

	# Confirmar que puede recibir daño inmediatamente después del reset()
	var post_reset_hit: bool = hc.take_damage(15.0)
	_assert(
		"RA-02: recibe daño inmediatamente después de reset()",
		post_reset_hit == true and hc.current_health() == 85.0
	)

	hc.free()


# ---------------------------------------------------------------------------
# Regresión completa RT-01 (funcionalidades previas)
# ---------------------------------------------------------------------------
func _run_rt01_regression_tests() -> void:
	print("\n[RT-01] Regresión de funcionalidades previas")

	# Daño positivo
	var hc := _make_hc(100.0, 0.0)
	_assert("RT-01: daño positivo", hc.take_damage(30.0) == true and hc.current_health() == 70.0)

	# Rechazo de daño negativo, cero, NAN, INF, -INF
	_assert("RT-01: rechazo daño negativo", hc.take_damage(-20.0) == false and hc.current_health() == 70.0)
	_assert("RT-01: rechazo daño cero", hc.take_damage(0.0) == false and hc.current_health() == 70.0)
	_assert("RT-01: rechazo daño NAN", hc.take_damage(NAN) == false and hc.current_health() == 70.0)
	_assert("RT-01: rechazo daño +INF", hc.take_damage(INF) == false and hc.current_health() == 70.0)
	_assert("RT-01: rechazo daño -INF", hc.take_damage(-INF) == false and hc.current_health() == 70.0)

	# Sobredaño, muerte y emisión única de died
	var died_events: Array = []
	hc.died.connect(func(): died_events.append(1))
	var lethal: bool = hc.take_damage(999.0)
	var after_dead: bool = hc.take_damage(10.0)
	_assert(
		"RT-01: sobredaño clampea a 0, muerte y emisión única de died",
		lethal == true and after_dead == false and hc.current_health() == 0.0 and hc.is_dead() == true and died_events.size() == 1
	)

	# Reinicio tras muerte
	hc.reset()
	_assert(
		"RT-01: reset() tras muerte restaura salud y permite volver a morir",
		hc.current_health() == 100.0 and not hc.is_dead() and hc.take_damage(100.0) == true and died_events.size() == 2
	)
	hc.free()

	# Invulnerabilidad normal (expira con _physics_process)
	var hc_inv := _make_hc(100.0, 0.5)
	hc_inv.take_damage(10.0)
	var blocked: bool = hc_inv.take_damage(10.0)
	hc_inv._physics_process(0.3)
	var still_blocked: bool = hc_inv.take_damage(10.0)
	hc_inv._physics_process(0.25)
	var after_expiry: bool = hc_inv.take_damage(10.0)
	_assert(
		"RT-01: invulnerabilidad normal bloquea durante 0.5s y expira tras delta acumulado",
		blocked == false and still_blocked == false and after_expiry == true and hc_inv.current_health() == 80.0
	)
	hc_inv.free()



# ---------------------------------------------------------------------------
# RT-16: invulnerabilidad pedida desde fuera (protección al reaparecer)
# ---------------------------------------------------------------------------
func _run_rt16_grant_tests() -> void:
	print("[RT-16] grant_invulnerability()")

	# Bloquea el daño mientras dura y expira con el tiempo acumulado.
	var hc := _make_hc(100.0)
	hc.grant_invulnerability(3.0)
	var bloqueado: bool = hc.take_damage(10.0)
	hc._physics_process(2.9)
	var aun_bloqueado: bool = hc.take_damage(10.0)
	hc._physics_process(0.2)
	var tras_expirar: bool = hc.take_damage(10.0)
	_assert(
		"RT-16: grant_invulnerability(3) bloquea 3 s y expira (salud 90, is_invulnerable=false)",
		bloqueado == false and aun_bloqueado == false and tras_expirar == true
		and hc.current_health() == 90.0 and not hc.is_invulnerable()
	)
	hc.free()

	# No acorta una invulnerabilidad que ya dura más.
	var hc_largo := _make_hc(100.0)
	hc_largo.grant_invulnerability(3.0)
	hc_largo.grant_invulnerability(1.0)
	hc_largo._physics_process(2.0)
	_assert(
		"RT-16: una concesión más corta no acorta la que ya había (sigue invulnerable a los 2 s)",
		hc_largo.is_invulnerable() and hc_largo.take_damage(10.0) == false
	)
	hc_largo.free()

	# Rechaza valores inválidos y no hace nada estando muerto.
	var hc_mal := _make_hc(100.0)
	hc_mal.grant_invulnerability(0.0)
	hc_mal.grant_invulnerability(-1.0)
	hc_mal.grant_invulnerability(NAN)
	hc_mal.grant_invulnerability(INF)
	_assert(
		"RT-16: 0, negativo, NaN e INF se rechazan (no queda invulnerable)",
		not hc_mal.is_invulnerable() and hc_mal.take_damage(10.0) == true
	)
	hc_mal.take_damage(999.0)
	hc_mal.grant_invulnerability(3.0)
	_assert("RT-16: muerto, grant_invulnerability() no hace nada", hc_mal.is_dead() and not hc_mal.is_invulnerable())
	hc_mal.free()


# ---------------------------------------------------------------------------
# RT-43: un solo reloj de protección
# ---------------------------------------------------------------------------
func _run_rt43_tests() -> void:
	print("[RT-43] protección en un solo reloj")

	# La protección bloquea el daño, caduca y no la acorta otra más corta.
	var hc := _make_hc(100.0)
	hc.grant_protection(3.0)
	hc.grant_protection(1.0)
	var bloqueado: bool = hc.take_damage(10.0)
	hc._physics_process(2.9)
	var aun_protegido: bool = hc.is_protected()
	hc._physics_process(0.2)
	var tras_caducar: bool = hc.take_damage(10.0)
	_assert(
		"RT-43: grant_protection(3) bloquea 3 s, una más corta no la acorta y caduca (salud 90)",
		bloqueado == false and aun_protegido and not hc.is_protected() and tras_caducar and hc.current_health() == 90.0
	)
	_assert("RT-43: la protección no cuenta como invulnerabilidad por golpe", not hc.is_invulnerable())

	# Valores inválidos, muerto y reset().
	hc.grant_protection(0.0)
	hc.grant_protection(-1.0)
	hc.grant_protection(NAN)
	hc.grant_protection(INF)
	_assert("RT-43: 0, negativo, NaN e INF se rechazan", not hc.is_protected())
	hc.grant_protection(2.0)
	hc.reset()
	_assert("RT-43: reset() también quita la protección", not hc.is_protected() and hc.protection_remaining() == 0.0)
	hc.take_damage(999.0)
	hc.grant_protection(3.0)
	_assert("RT-43: a un muerto no se le protege", hc.is_dead() and not hc.is_protected())
	hc.free()


# ---------------------------------------------------------------------------
# RT-44: todo el estado se fija antes de avisar
# ---------------------------------------------------------------------------
func _run_rt44_tests() -> void:
	print("[RT-44] oyentes reentrantes de health_changed")

	# Un oyente de health_changed que vuelve a dañar no provoca un died doble.
	var hc2 := _make_hc(10.0)
	var muertes: Array = []
	hc2.died.connect(func(): muertes.append(true))
	hc2.health_changed.connect(func(_c: float, _m: float): hc2.take_damage(5.0))
	hc2.take_damage(10.0)
	_assert("RT-44: un oyente reentrante no duplica died (%d emisión)" % muertes.size(), muertes.size() == 1 and hc2.is_dead())
	hc2.free()

	# RT-44: con i-frames, el oyente reentrante no salta la invulnerabilidad.
	var hc3 := _make_hc(100.0, 0.5)
	var aplicados: Array = []
	hc3.health_changed.connect(func(_c: float, _m: float): aplicados.append(hc3.take_damage(5.0)))
	hc3.take_damage(10.0)
	_assert("RT-44: el oyente reentrante respeta los i-frames (salud 90)", hc3.current_health() == 90.0)
	hc3.free()

