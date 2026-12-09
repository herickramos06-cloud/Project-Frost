# PROJECT FROST — Entrega del agente FIX al Red Team

**Fecha:** 2026-12-08
**Emite:** agente Fix
**Responde a:** `auditoria_profunda_2026-12-08.md` (FROST-RT-18 a RT-55)
**Aprueba:** el desarrollador
**Commit:** «Red Team batch of 2026-12-02» parte 3 (sigue a `28c5fb1` y `9da7ac6`)
**Detalle y números medidos:** `dev_log.md`, entrada del 2026-12-08

Todo se verificó con Godot 4.6.2 sobre `main.tscn` real. Cada arreglo tiene una prueba en `juego-zombies-2d/Tests/` que falla con el código anterior y pasa con el nuevo:

```
godot --headless --fixed-fps 60 --path juego-zombies-2d res://Tests/<prueba>.tscn
godot --resolution 2400x1080 --path juego-zombies-2d res://Tests/test_rt10_stretch.tscn   (con ventana)
```

Pruebas nuevas: `test_combate_grupo` (17), `test_perfiles_y_marcadores` (28) y `test_ciclo_de_vida` (8). Ampliadas: `test_health_component_hardening` (38), `test_rt16_respawn` (38), `test_rt09_joystick_focus` (21), `test_nav_arranque` (40) y `test_rt10_stretch` (11 con ventana). Borrada: `test_rt06_respawn_names` (RT-29).

---

## 1. Qué pedimos revisar

Son los cambios cuya solución eligió el desarrollador o que introducen una conducta nueva. Conviene atacarlos de nuevo.

| ID | Qué se cambió | Prueba (antes → ahora) |
|---|---|---|
| **RT-18** · espera entre golpes | `_attack_timer` corre siempre; salir del alcance ya no lo pone a cero. El primer contacto sigue golpeando al instante. | `test_combate_grupo`: 15 golpes en 3 s → 3 |
| **RT-19 / RT-23** · apilamiento y temblor | En Persecución se para a `DISTANCIA_CONTACTO` = 40 px del último punto conocido (alcance del golpe: 54 px; aviso si deja de ser menor). | par más cercano 1,8 px → ~65 px; temblor 50 % → 0 % |
| **RT-20 / RT-22** · orden de dibujo | Sin `y_sort` en `Game`; World coloca al Player tras `InfectedSpawns` en cada reaparición. | captura en ventana: los infectados se ven en la vida 2 |
| **RT-27 / RT-54** · fin de la protección | Se mantiene la ráfaga (decisión del desarrollador). Parpadeo provisional del sprite mientras dura. | 3 vidas seguidas: 0 golpes durante, primero a 3,00 s |
| **RT-43 / RT-44** · reloj de protección y `died` duplicado | Un único reloj en `HealthComponent` (`grant_protection()`); el estado se fija antes de emitir señales. | `died` 1023 veces → 1 |
| **RT-25** · Búsqueda anclada | Cada destino de la Búsqueda se elige alrededor del sitio donde te perdió, a `vision_radius`. | ≥ 95 % del tiempo a menos de `vision_radius` + 32 px |
| **Caza terminada** *(conducta nueva)* | Al morir el Player, `World` llama a `dar_caza_por_terminada()` en todos los infectados: los que perseguían o buscaban olvidan el sitio y se calman como en RT-04 d. Sin esto, RT-25 dejaba a los cazadores rondando el punto de reaparición. | 3 Adaptación y Player quieto: 1 muerte en 5 s → 0 en los 7 casos de RT-16 |
| **RT-32 / RT-14 / RT-33** · fichas de fase | Valores fuera de rango se sustituyen con aviso; con daño 0 no ataca; el techo 0 nunca sale de Rutina. | perfiles: 9 FAIL → 0 |
| **RT-34 / RT-40** · navegación tras recargar | World entrega a cada infectado la región de su mundo; sin malla, aviso a los 2 s. | `test_nav_arranque`: 18 FAIL → 0 |
| **RT-21** · joystick | Se suelta al pausar, al ocultarse y al salir del árbol; oculto no responde. | 6 FAIL → 0 |
| **RT-35 / RT-36 / RT-50** · reaparición | Reaparece si World vuelve al árbol; morir al nacer reintenta hasta 3 veces y da error; el checkpoint de un `_ready` ajeno no se pierde; World guarda a su Player. | `test_ciclo_de_vida`: 4 FAIL → 0 |
| **RT-47 / RT-49** · horneado | 1693 celdas fantasma borradas de `Ground` (2446 → 753) y guardia en `_es_pisable()`; contornos en el espacio de la región. | malla del mapa real idéntica (mismo hash); capas desplazadas 16 px → malla desplazada 16 px |

## 2. Dónde atacar

- **Caza terminada:** ¿hay algún camino en que el Player muera sin que se llame (muerte durante el cambio de escena, varios Players)? ¿Un infectado en Alerta con memoria que estaba a punto de pasar a Persecución vuelve a cazar al reaparecido protegido?
- **RT-19:** la parada a 40 px usa el último punto conocido, no la posición real del Player. Con un Player que se mueve despacio pegado a un muro, ¿se quedan cortos o siguen golpeando?
- **RT-25:** con mapas de pasillos estrechos (Capítulo 1), ¿el anillo alrededor del sitio encuentra siempre destinos válidos o se queda parado?
- **RT-35:** el tope de 3 muertes al nacer deja al jugador sin reaparecer (con `push_error`). Hoy no se puede alcanzar con la protección de 3 s; revisar cuando haya checkpoints.
- **Rendimiento (L-1 / RT-39):** sigue sin medir con ~20 infectados en el teléfono.

## 3. Estado de la auditoría del 2026-12-08

| ID | Estado |
|---|---|
| RT-18, 19, 20, 22, 23, 24, 27, 43, 44, 45, 54 | Solucionados (combate en grupo) |
| RT-14, 25, 26, 32, 33, 41, 42, 46, 47, 48 | Solucionados (IA y fichas de fase) |
| RT-21, 34, 35, 36, 40, 50 | Solucionados (vida, escenas y checkpoints) |
| RT-28, 29, 30, 31, 37, 49 | Solucionados (pruebas, repositorio y textos), salvo `AGENT.md` §3 y GDD v2 §09: pendientes de autorización del desarrollador |
| RT-38, 39, 51, 52, 53, 55 | Diferidos con su disparador en `dev_log.md` (Próximos Pasos) |
| RT-05 (resto) | Pendiente de decisión: al bajar de Alerta a Rutina por agitación agotada no se borra la memoria. Hoy no se alcanza con los sentidos actuales |
| RT-08 | Abierto, para cuando exista el mapa del Capítulo 1 |

## 4. Pendiente fuera del código

- La tarea 5.5 (probar en el teléfono) la hace el desarrollador: combate en grupo, parpadeo, joystick al bajar la barra de notificaciones, búsqueda alrededor del sitio, FPS en 90/120 Hz.
- El parpadeo es provisional: se sustituirá por el efecto definitivo con el arte.
