# PROJECT FROST — Informe Red Team para el agente FIX

**Fecha:** 2026-12-02
**Emite:** agente Red Team
**Destinatario:** agente Fix (en coordinación con el agente de Desarrollo)
**Aprueba:** el desarrollador. Nada de este informe se implementa sin su visto bueno.
**Base auditada:** `main` @ `5f489dc` + cambios sin commitear del 13 nov en adelante (fixes de RT-01 y RT-06, carpeta `Tests/`).
**Motor de verificación:** Godot 4.6.2 headless (`Godot_v4.6.2-stable_win64_console.exe`).

Este informe **sustituye** al informe anterior (FROST-RT-01 a RT-12). Cada hallazgo de aquel informe se volvió a comprobar contra el código y, cuando se podía, ejecutándolo. Algunos se confirman, otros se corrigen y dos se declaran falsos.

---

## 0. Reglas para el agente Fix

Son las convenciones del proyecto (`AGENT.md` y la sección *Convenciones de Arquitectura* de `dev_log.md`). Se aplican a todos los hallazgos:

1. **Un sistema a la vez.** Un hallazgo (o un bloque cerrado), un commit. No mezclar sistemas en el mismo cambio.
2. **La entrada del `dev_log.md` va en el mismo commit que el cambio.** Nunca un commit suelto sólo para el dev_log.
3. **Se verifica contra el mundo real cargado como escena** (`main.tscn` / `world.tscn`), no contra un montaje aparte. En el dev_log se anota el número medido, nunca un «funciona».
4. **Una prueba tiene que poder fallar.** Antes de arreglar, reproducir el fallo. Si no se reproduce, se informa y no se toca.
5. **Antes de commitear se lee el diff completo**, no la lista de archivos. Así no se cuelan valores de prueba.
6. **Con Godot abierto, un `.gd` editado desde fuera puede revertirse sin aviso.** Cerrar el editor o recargar antes de verificar.
7. **No modificar arquitectura, nombres públicos ni borrar archivos sin permiso del desarrollador.**
8. Los hallazgos marcados **PENDIENTE DE DECISIÓN** o **FUTURO** no se tocan hasta que el desarrollador lo indique.

---

## 1. Resumen ordenado por bloque y gravedad

| Orden | Bloque | ID | Qué pasa | Gravedad | Estado |
|---|---|---|---|---|---|
| 1 | Móvil | **RT-10** | La pantalla no escala en el teléfono | 🔴 Bloquea el lanzamiento | Abierto · confirmado |
| 2 | Móvil | **RT-15** | `Tests/` se empaqueta dentro del APK | 🔴 Alta | Abierto · nuevo · confirmado |
| 3 | Móvil | **RT-09** | El joystick se traba al perder el foco | 🟠 Media | Abierto · probable, sin probar en un dispositivo |
| 4 | Infectados | **RT-04** | Se queda congelado después de rendirse | 🔴 Alta | Abierto · confirmado en código |
| 5 | Infectados | **RT-16** | Bucle de muerte al reaparecer | 🟠 Media | Abierto · nuevo · probable, sin reproducir |
| 6 | Tests | **RT-13** + **RT-12** | Prueba con fallos falsos / Player no compila en pruebas `-s` | 🟠 Media / 🟢 Baja | Abierto · confirmado ejecutando |
| 7 | Infectados | **RT-08** | Rodeos largos al merodear | 🟢 Baja | **FUTURO** (mapa del Cap. 1) |
| 8 | Infectados | **RT-02** + **RT-14** | Alteración golpea sin detectar / aviso con daño 0 | 🟢 Baja | **PENDIENTE DE DECISIÓN** |
| 9 | Infectados | **RT-05** | La memoria nunca se borra | 🟢 Baja (latente) | **FUTURO** (cuando haya ruidos) |
| 10 | Otros | **RT-17** | Comentarios desactualizados y andamiaje de depuración que volvió | 🟢 Baja | Abierto · nuevo |

**Cerrados** (no se tocan): RT-01 y RT-06 (corregidos, falta el commit), RT-03 y RT-07 (decisiones de diseño), RT-11 (falso). Detalle en la §4.

---

## 2. Fichas de los hallazgos abiertos

### RT-10 · La pantalla no escala en el teléfono
- **Gravedad:** 🔴 Bloquea el lanzamiento. También bloquea la tarea 5.5 (medir en el teléfono).
- **Dónde:** `juego-zombies-2d/project.godot:21-24`, sección `[display]`.
- **Qué pasa:** sólo existen `viewport_width=1280` y `viewport_height=720`. No hay `window/stretch/mode` ni `window/stretch/aspect`, así que el modo por defecto es `disabled`. En un teléfono de 2400×1080 el juego se dibuja a resolución nativa sin escalar: el mundo y el joystick (200×200 px) se ven diminutos.
- **Corrección al informe anterior:** la orientación no hace falta tocarla. Si no se configura, Godot ya usa horizontal. Como mucho, valorar `sensor landscape` para que el teléfono pueda girarse 180°.
- **Dirección sugerida:** `window/stretch/mode = "canvas_items"`.
- ⚠️ **Decisión del desarrollador antes de implementar:** el `aspect`.
  - `expand`: en teléfonos 20:9 se ve **más mundo** a los lados. Eso cambia cuánto ve el jugador frente al cono de los infectados, que es una cuestión de equilibrio.
  - `keep`: misma vista en todos los teléfonos, con franjas negras.
- **Verificar:** ejecutar en ventana con `--resolution 2400x1080` y con `--resolution 1600x720`. Comprobar que el joystick sigue anclado abajo a la izquierda, tiene un tamaño usable y responde dentro de su área.

### RT-15 · `Tests/` se empaqueta dentro del APK *(nuevo)*
- **Gravedad:** 🔴 Alta (en cuanto se exporte).
- **Dónde:** `juego-zombies-2d/export_presets.cfg:10` → `exclude_filter=""`.
- **Qué pasa:** el desarrollador autorizó versionar `Tests/`, pero nada la excluye del export. Los scripts de prueba (`extends SceneTree`, con `quit()`) acabarían dentro del paquete Android. El propio dev_log ya lo anotaba como pendiente el 18 sep.
- **Dirección sugerida:** `exclude_filter="Tests/*"`.
- **Verificar:** exportar el APK y listar su contenido (`unzip -l`): no debe aparecer ninguna ruta de `Tests/`.
- **Va junto a la tarea de mantenimiento H-2** (documentar `Tests/` en `AGENT.md`).

### RT-09 · El joystick se traba al perder el foco
- **Gravedad:** 🟠 Media.
- **Dónde:** `juego-zombies-2d/Scripts/UI/virtual_jostick.gd`. No existe `_notification()`.
- **Qué pasa:** si el jugador baja la barra de notificaciones, bloquea la pantalla o cambia de app con el dedo en el joystick, puede que el evento de soltar nunca llegue. Entonces `_is_pressed` sigue en `true` y `InputManager` mantiene el último vector: el personaje camina solo.
- **Corrección al informe anterior:** la parte de "inercia al morir" **se descarta**. Si el dedo sigue en el joystick al reaparecer, moverse es la intención real del jugador, y a velocidad normal (180 px/s).
- **Dirección sugerida:** en `_notification(what)`, ante `NOTIFICATION_APPLICATION_FOCUS_OUT`, `NOTIFICATION_APPLICATION_PAUSED` o `NOTIFICATION_WM_WINDOW_FOCUS_OUT`, llamar a `_release()` si `_is_pressed`. `_release()` ya limpia el vector en `InputManager`.
- **Verificar:**
  - En PC (con la emulación táctil activa): mantener pulsado el joystick, hacer Alt+Tab, volver sin pulsar. Esperado: `InputManager.get_move_direction() == Vector2.ZERO`.
  - En Android, cuando exista el build (depende de RT-10).

### RT-04 · El infectado se queda congelado después de rendirse
- **Gravedad:** 🔴 Alta. Se ve en cada persecución perdida.
- **Dónde:** `juego-zombies-2d/Scripts/Infected/infected.gd`
  - Fin de búsqueda: `:642-645` (`_search_countdown <= 0.0` → `cambiar_estado(Estado.RUTINA)`).
  - Rebote a Alerta: `:504-505` (RUTINA con `agitacion > 0.0` → ALERTA). El comentario `:517-519` lo describe como intencionado.
  - Conducta Alerta: `:531-542` (va a `_ultima_posicion_conocida` y se para al llegar, `:672`).
- **Secuencia real:**
  1. Lo pierde: PERSECUCION → BUSQUEDA con la agitación en 1.0.
  2. Busca durante `search_duration`, merodeando alrededor del punto (puede alejarse hasta `wander_radius`).
  3. Se acaba el tiempo → RUTINA durante **1 fotograma** → ALERTA, porque le queda agitación: **0,36** en Hostilidad (1 − 8·0,08) y **0,40** en Adaptación (1 − 20·0,03).
  4. En ALERTA **vuelve caminando** al último punto donde te vio (corrección al informe anterior: no siempre está ya allí) y, al llegar, `velocity = 0` sin girar la cabeza: **4,5 s** en Hostilidad y **13,3 s** en Adaptación.
- **Causa de fondo:** hay **dos parámetros que dicen gobernar la persistencia**. El código afirma que *«el tiempo es la ÚNICA autoridad sobre cuándo se rinde»* (`:635`), pero la persistencia real es `1 / agitacion_decaimiento` (12,5 s en Hostilidad, 33 s en Adaptación). `search_duration` sólo manda si es mayor que eso.
- **Direcciones posibles** (el Fix propone, el desarrollador elige):
  - **(a) Recomendada:** al agotarse la búsqueda, poner `agitacion = 0.0` antes de pasar a RUTINA. Es lo que el comentario de `:635` dice que ya ocurre. Es una línea y no afecta a Alteración, que nunca entra en BUSQUEDA (`max_estado = 1`).
  - **(b)** ALERTA sin estímulo nuevo merodea en lugar de volver al punto recordado.
  - **(c)** Recalibrar los perfiles para que `search_duration ≥ 1 / agitacion_decaimiento`. Es frágil: vuelve a ser un número que puede desincronizarse con otro en silencio.
  - Si se elige (a), **actualizar el comentario `:517-519`**, que hoy documenta el rebote como comportamiento previsto.
- **Verificar (headless, mundo real):** provocar persecución, ocultar al Player para forzar BUSQUEDA y registrar estado y `velocity.length()` cada 0,5 s durante los 15 s siguientes al fin de la búsqueda.
  - Antes del arreglo: ALERTA, con velocidad 0 sostenida.
  - Después: RUTINA, con merodeo (velocidad > 0 entre pausas).
  - Repetir con Hostilidad y con Adaptación.

### RT-16 · Bucle de muerte al reaparecer *(nuevo, señalado como riesgo en el informe anterior)*
- **Gravedad:** 🟠 Media.
- **Dónde:**
  - `juego-zombies-2d/Scenes/Player/player.tscn`: `HealthComponent` sin `invulnerability_duration`, así que vale 0.0.
  - `juego-zombies-2d/Scripts/World/world.gd`: `_spawn_player()` y `_on_player_died()`.
  - `juego-zombies-2d/Scripts/Infected/infected.gd:813-819`: el daño se aplica en el mismo `body_entered`.
- **Qué pasa:** los infectados que te matan se quedan buscando donde moriste (RT-04, RT-05). Si moriste cerca del `PlayerSpawn`, reapareces **dentro** de su `AttackArea` sin ninguna protección y recibes daño en el primer fotograma. Con tres Adaptación (30 de daño cada 0,8 s) mueres otra vez en menos de un segundo.
- **Agravante aceptado:** el barrido de cámara al reaparecer (RT-07) **se queda por decisión de diseño**. Durante ese barrido de 1-2 s el jugador no ve el punto de aparición, así que la solución **no** pasa por tocar la cámara.
- **Primero reproducir:** escena real, Player junto al `PlayerSpawn`, 2-3 infectados a menos de 54 px, daño letal. Contar muertes en 5 s. **Si no se reproduce, informar y no tocar.**
- **Dirección sugerida:** protección al reaparecer reutilizando lo que ya existe en `HealthComponent` (`_invulnerable` + `_invulnerability_timer`), con un método público tipo `grant_invulnerability(seconds)` que `world.gd` llame tras crear al Player. Duración ≥ al barrido de cámara (orientativo: 2 s).
- **Nota de diseño para el desarrollador:** una protección sin señal visual no se percibe (el mismo argumento que se usó en RT-03). Un parpadeo del sprite puede esperar al arte, pero conviene anotarlo.

### RT-13 · `test_frost_fixes.gd` da fallos falsos *(nuevo)*
- **Gravedad:** 🟠 Media. Una prueba que miente erosiona la confianza en todas las demás.
- **Dónde:** `juego-zombies-2d/Tests/test_frost_fixes.gd`
- **Medido:** 18/20. Fallan «RT01 — señal died emitida» y «RT01 — sin doble muerte», **con el código correcto**.
- **Causas:**
  1. `:123-139`: las lambdas de GDScript capturan los `int` locales **por valor**. `died_count += 1` dentro de la lambda incrementa una copia, y el contador exterior queda en 0.
  2. `:45-46` y `:192`: hace `preload` de `player.tscn` dentro de un script `-s`, lo que dispara el error de compilación de RT-12.
  3. `:199-211`: las comprobaciones de RT-06 buscan **texto** en el código fuente (`source.contains(...)`), no prueban comportamiento. No pueden fallar de verdad.
- **Cobertura redundante:** lo que mide ya está cubierto y en verde:
  - `test_health_component_hardening.gd`: 27/27.
  - `test_rt06_integration.tscn`: 29/29, sobre `main.tscn` real.
  - `test_rt06_respawn_names.gd`: 5/5.
- **Dirección sugerida:** **eliminar** `test_frost_fixes.gd`. Requiere **permiso del desarrollador**, porque `AGENT.md` prohíbe borrar archivos sin autorización. Alternativa si se quiere conservar: contador en un `Array` o en una variable miembro, quitar el `preload` del Player y sustituir las búsquedas de texto por pruebas de comportamiento.

### RT-12 · El Player no compila en pruebas ejecutadas con `-s`
- **Gravedad:** 🟢 Baja.
- **Dónde:** `juego-zombies-2d/Scripts/Player/player.gd:41` (`InputManager.get_move_direction()`).
- **Confirmado ejecutando:** `SCRIPT ERROR: Compile Error: Identifier not found: InputManager` al cargar `player.gd` desde un script `godot --headless -s`, porque el autoload no existe en ese modo. Lo mismo pasa con `virtual_jostick.gd`.
- ⚠️ **No aplicar la solución obvia:** añadir `class_name InputManager` **choca con el nombre del autoload**.
- **Dirección sugerida:** no cambiar código de producción. Las pruebas que necesiten al Player se ejecutan **como escena** (`godot --headless res://Tests/<x>.tscn`), igual que `test_rt06_integration`. Dejarlo escrito como regla en la documentación de `Tests/` (H-2). Si se aplica RT-13, este hallazgo deja de afectar a ninguna prueba actual.

### RT-08 · Rodeos largos al merodear — **FUTURO**
- **Gravedad:** 🟢 Baja. No tocar hasta que exista el mapa del Capítulo 1.
- **Dónde:** `juego-zombies-2d/Scripts/Infected/infected.gd:587-603` (`_elegir_merodeo`).
- **Corrección al informe anterior (Alta → Baja):**
  - **No se queda congelado.** Si fallan los 8 intentos, `_merodear()` lo vuelve a intentar en el fotograma siguiente (`:560-565`).
  - La probabilidad estaba mal calculada: suponía un cono de ±15°. En un pasillo largo cada intento acierta cerca del **45 %**, así que fallar los 8 seguidos ocurre alrededor del **1 %** de las veces, no más del 80 %.
- **Lo que sigue en pie:** `NavigationServer2D.map_get_closest_point()` puede devolver un punto de la sala contigua, **al otro lado del muro**, que está cerca en línea recta pero lejos caminando. El infectado da un rodeo largo para «pasear» a un sitio que estaba a 30 px.
- **Cuándo retomarlo:** con el mapa real. Medir longitud de ruta frente a distancia en línea recta de los puntos elegidos; si la proporción supera un umbral, descartar el punto.

### RT-02 + RT-14 · Alteración golpea sin haberte detectado — **PENDIENTE DE DECISIÓN**
- **Gravedad:** 🟢 Baja. No tocar hasta que el desarrollador decida.
- **Dónde:** `juego-zombies-2d/Scripts/Infected/infected.gd:786-819`. El ataque no consulta estado ni percepción.
- **Correcciones al informe anterior (Alta → Baja):**
  - **El daño a través de muros es geométricamente imposible.** El ataque alcanza cuando los centros están a ≤ 54 px (28 de área + 26 de cuerpo del Player). Con un muro de 32 px entre ambos, los centros quedan como mínimo a 82 px (24 + 32 + 26). Rodeando una esquina convexa, como mínimo a unos 70 px.
  - **El daño de espaldas sólo afecta a Alteración.** En Hostilidad (`close_radius` 64) y Adaptación (80), estar a ≤ 54 px implica ser detectado en el mismo fotograma, de frente o de espaldas. Alteración tiene `close_radius` 48, así que existe un **anillo de 6 px (48–54)** donde te golpea por la espalda sin detectarte.
- **Pregunta de diseño abierta:** ¿un infectado que «nunca persigue» debe hacer daño? Opciones:
  - (a) Alteración no hace daño.
  - (b) El ataque exige estado ≥ ALERTA o detección.
  - (c) `close_radius` de Alteración ≥ 54, para que tocarte implique detectarte.
- **RT-14 va ligado a esta decisión:** el arreglo de RT-01 hace que `take_damage()` rechace `amount <= 0` con un `push_warning`. Si se elige (a) poniendo `damage_amount = 0`, **cada infectado lanzará un aviso por cada `attack_cooldown`**. En ese caso el infectado no debe ni intentar atacar si su daño es ≤ 0.

### RT-05 · La memoria del infectado nunca se borra — **FUTURO**
- **Gravedad:** 🟢 Baja, latente. Hoy no se puede provocar.
- **Dónde:** `juego-zombies-2d/Scripts/Infected/infected.gd:163` (declaración) y `:409` (único sitio que escribe `_tiene_memoria`, siempre a `true`).
- **Corrección al informe anterior (Media → Baja):** hoy sólo se entra en ALERTA con agitación > 0, y la agitación sólo sube al detectarte. Por tanto, la memoria **nunca tiene más de** 1/decaimiento segundos: 12,5 s en Hostilidad, 33 s en Adaptación y 4 s en Alteración. La «memoria de hace 10 minutos» no es alcanzable hoy.
- **Se vuelve real** cuando un estímulo que no sea la vista (ruido, alarma) suba la agitación. El blueprint ya los prevé.
- **Dirección para entonces:** borrar `_tiene_memoria` cuando la agitación llegue a 0 o el estado vuelva a RUTINA.

### RT-17 · Comentarios desactualizados y andamiaje de depuración que volvió *(nuevo)*
- **Gravedad:** 🟢 Baja. Documentación que miente al próximo que lea el código.
- **Dónde:** `juego-zombies-2d/Scripts/Infected/infected.gd`
  - `:8`: *«quedarse quieto no salva. Eso llega más adelante»*. Falso desde la tarea 3.3.
  - `:10-13`: *«Las tres conductas»*, pero el enum tiene cuatro y falta ALERTA. Además, *«Rutina… se queda donde está»*, cuando en realidad merodea.
  - `:75-76`: *«Infectados (capa 4)»*. Es la **capa 3** (`collision_layer = 4` es la máscara de bits de la capa 3).
  - `:88-92`: *«Arranca en 0 a propósito»*, pero `silueta_factor` vale 1.0 desde la 3.3.
  - `:111-113`: el comentario del dibujo de depuración quedó pegado encima de `MIRADA_MINIMA`.
  - **Andamiaje de depuración presente** (`mostrar_vision` `:73`, colores y `TRAMOS_CONO` `:118-125`, `queue_redraw` `:288-289`, `_draw()` `:698-725`). El 18 sep se retiró por decisión de arquitectura (*«El código de producción no conserva andamiaje de depuración»*) y ha vuelto.
- **Dirección sugerida:**
  - Corregir los comentarios.
  - Sobre el andamiaje, **preguntar al desarrollador** si lo quiere conservar mientras se calibra en el teléfono (5.5) o retirarlo como se decidió. Si se conserva, anotar la excepción en el dev_log.

---

## 3. Tareas de mantenimiento (no son hallazgos, pero bloquean el siguiente commit)

| ID | Tarea | Detalle |
|---|---|---|
| **H-1** | Commitear los fixes de RT-01 y RT-06 | `health_component.gd`, `world.gd`, `camera_controller.gd` (el `_is_target_valid` con `Variant`) y `tabla_default.tres`. **Con su entrada de dev_log en el mismo commit.** En esa entrada se registran también las dos decisiones de diseño (RT-03 y RT-07, ver §4) para que ningún agente vuelva a reportarlas. |
| **H-2** | Documentar `Tests/` | El desarrollador **autorizó** versionarla. Falta: declararla en `AGENT.md` (sólo código de prueba, nada que el juego necesite) y **actualizar la convención 8 del dev_log**, que hoy dice *«los guiones son temporales: se escriben, se ejecutan y se retiran»* y ya no es cierta. Incluir la regla de RT-12 (pruebas con Player = ejecutar como escena). Va junto a RT-15. |
| **H-3** | Restaurar los comentarios `##` | Hay líneas en blanco entre los `##` y sus declaraciones en `player.gd`, `camera_controller.gd`, `health_component.gd` y `virtual_jostick.gd` (error reconocido por el desarrollador). En Godot 4 un `##` sólo documenta el miembro que tiene **inmediatamente** debajo: con la línea en blanco se pierden los tooltips del inspector. |
| **H-4** | `infected_profile.gd` | El diff sólo elimina una línea en blanco final. Sin efecto; incluirlo en el commit que corresponda o descartarlo. |

---

## 4. Cerrados — no requieren acción

| ID | Motivo | Detalle |
|---|---|---|
| RT-01 | ✅ Corregido (falta commit, H-1) | El daño negativo, cero, NaN e INF se rechaza y la salud se acota a `[0, max_health]`. **27/27** en `test_health_component_hardening.gd`. |
| RT-06 | ✅ Corregido (falta commit, H-1) | El nuevo Player conserva el nombre `Player` en cada reaparición y hay guardia contra respawns dobles. **29/29** sobre `main.tscn` real y **5/5** en nombres. |
| RT-03 | 🎨 Decisión de diseño | **La vista es instantánea: si te ve moviéndote, te persigue.** No hay tiempo de sospecha por vista. Alteración ya cumple el papel de «fase que sólo sospecha» (`max_estado = 1`). La subida gradual del blueprint llegará con los estímulos de ruido, sin tocar la vista. Se revisará sólo si las pruebas en el teléfono (5.5) muestran detecciones que se sienten injustas. *Diverge del blueprint: debe quedar escrito en el dev_log (H-1).* |
| RT-07 | 🎨 Decisión de diseño (provisional) | **El barrido de cámara al reaparecer se queda.** Al desarrollador le gusta la estética y lo reservará para futuros efectos de muerte y UI. **No implementar `set_target(..., true)` ni `reset_smoothing()` en el respawn.** |
| RT-11 | ❌ Falso | El rayo de visión sale del **centro** del infectado. Para que ese centro quede dentro de un muro, el cuerpo de radio 24 tendría que penetrarlo entero, y `move_and_slide()` lo impide. La separación (60 px/s) no se salta las colisiones. No reproducible. |

---

## 5. Riesgo latente para la tarea 5.5 (sin acción ahora)

- **L-1 · Coste por fotograma de los infectados.** Cada infectado, en cada fotograma, llama dos veces a `get_tree().get_nodes_in_group()`: en `_separation()` (`infected.gd:769`) y en `_jugador()` (`:421`). Cada llamada **crea un array nuevo**. La separación además recorre a todos los demás (coste que crece con el cuadrado del número de infectados). Con 3 infectados es insignificante; con 20 hay que **medirlo en el teléfono** (presupuesto: 16,6 ms por fotograma). No optimizar antes de tener esa medida.

---

*Fin del informe. Cualquier hallazgo que el agente Fix no consiga reproducir se devuelve al Red Team con el procedimiento seguido y los valores medidos, sin implementar nada.*
