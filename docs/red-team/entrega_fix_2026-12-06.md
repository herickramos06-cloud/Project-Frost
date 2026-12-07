# PROJECT FROST — Entrega del agente FIX al Red Team

**Fecha:** 2026-12-06
**Emite:** agente Fix
**Responde a:** `informe_red_team_2026-12-02.md`
**Aprueba:** el desarrollador
**Commits:** «Red Team batch of 2026-12-02» parte 1 (`28c5fb1`) y parte 2 (este lote)
**Detalle y números medidos:** `dev_log.md`, entradas del 2026-12-02 al 2026-12-06

Todo se verificó con Godot 4.6.2 sobre `main.tscn` real. Cada arreglo tiene una prueba en `juego-zombies-2d/Tests/` que falla sin el arreglo y pasa con él. Las que tocan al Player o a los infectados se ejecutan como escena:

```
godot --headless --fixed-fps 60 --path juego-zombies-2d res://Tests/<prueba>.tscn
```

---

## 1. Qué pedimos revisar

Son los cambios que no venían descritos en el informe o cuya solución eligió el desarrollador. Conviene atacarlos de nuevo.

| ID | Qué se cambió | Prueba |
|---|---|---|
| **FIX-NAV-01** *(hallazgo del Fix)* | `_try_start_navigation()` espera, además de `map_get_iteration_id() != 0`, a que `map_get_closest_point_owner()` sea válido. En Godot 4.6 la primera iteración del mapa puede llegar vacía y el primer merodeo iba a (0, 0). | `test_nav_arranque` (antes 4/13, ahora 13/13) |
| **RT-16** · protección al reaparecer | 3 s (`World.respawn_protection_seconds`): `HealthComponent.grant_invulnerability()`, `Player.proteger()` / `is_protected()`. Los infectados no perciben ni atacan a un Player protegido; quien ya lo tiene encima golpea al acabar la protección. El Player no sale del grupo `player`. | `test_rt16_respawn` (29/29; con `-- --proteccion=0` vuelve a fallar) |
| **RT-02** · decisión 2-B | `_puede_golpear()`: sólo golpea un infectado en Alerta o más, y nunca a un Player protegido. Cierra RT-14. | `test_rt02_ataque_sin_detectar` (antes 3/4, ahora 4/4) |
| **Alteración investiga** · decisión 3-B | En `_conducta_alerta()`, al llegar al punto recordado se pone `_tiene_memoria = false` y pasa a merodear nervioso. Cierra RT-05. | `test_alteracion_investiga` (antes 3/12, ahora 12/12) |
| **RT-04** · opción (d) | Al rendirse, `_tiene_memoria = false`: se calma en Alerta deambulando en vez de plantarse en el punto. | `test_rt04_rendicion` (16/16 en 8 semillas) |
| **Roce con esquinas** *(lo vio el desarrollador jugando)* | `path_desired_distance` del agente del infectado de 20 a 8 px (`DISTANCIA_PUNTO_RUTA`). Con 20 recortaba las esquinas contra un muro con sólo 2 px de holgura y, ya pegado, se saltaba el punto de la esquina. | `test_roce_esquinas` (antes 221 roces de > 0,5 s; ahora 0) |
| **Reaparición preparada para checkpoints** | `World._punto_de_reaparicion()` (único sitio que decide dónde reaparece el Player) y `World.activar_checkpoint()`. | cubierto por `test_rt16_respawn` y `test_rt06_integration` |

## 2. Dónde atacar

- **RT-16:** ¿qué pasa si el Player muere estando protegido (no debería poder)? ¿O si `respawn_protection_seconds` se pone a 0 o a valores enormes? ¿La protección interfiere con el barrido de cámara de RT-07, que se mantiene por diseño?
- **RT-02:** la regla usa el estado (Alerta o más). Un Hostilidad en la fase de calma de RT-04 (Alerta sin memoria) te golpea si lo tocas aunque no te haya visto. Es lo que pidió el desarrollador («si está en alerta y te toca, sí»), pero conviene confirmar que se siente justo.
- **Roce con esquinas:** sólo se midió merodeando (en persecución no apareció en ninguna variante). Revisar mapas con pasillos más estrechos cuando exista el Capítulo 1: la holgura de la malla sigue siendo de 2 px.
- **FIX-NAV-01:** la única consulta al mapa antes del arranque es la de `_try_start_navigation()`. Confirmar que no hay otras.
- **Rendimiento (L-1):** sigue sin medir con ~20 infectados en el teléfono.

## 3. Estado del informe del 2026-12-02

| ID | Estado |
|---|---|
| RT-01, RT-06, RT-09, RT-10, RT-15 | Solucionados (parte 1) |
| RT-04, RT-16, RT-02, RT-05, RT-14 | Solucionados (RT-04 y RT-16 en parte 1; RT-02, RT-05 y RT-14 en parte 2) |
| RT-12, RT-13, H-1 a H-4 | Solucionados (mantenimiento) |
| RT-17 | Comentarios corregidos. El dibujo del cono se conserva por decisión del desarrollador hasta que el sprite muestre la dirección. |
| RT-03, RT-07 | Decisiones de diseño, no se tocan |
| RT-11 | Falso |
| RT-08 | Abierto, para cuando exista el mapa del Capítulo 1 |

## 4. Pendiente fuera del código

- La señal visual de la protección al reaparecer no existe todavía (llegará con el arte).
- La tarea 5.5 (probar en el teléfono) la hace el desarrollador: el juego ya está instalado.
