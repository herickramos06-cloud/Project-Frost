# Auditoría profunda multiagente — PROJECT FROST (Antesala Zombies 2032)

| | |
|---|---|
| **Fecha** | 2026-12-08 |
| **Base auditada** | `main` @ `9da7ac6`, más los cambios locales del desarrollador sin commitear (línea en blanco de `infected_profile.gd` y 5 `.gd.uid` de pruebas) |
| **Motor** | Godot 4.6.2 (GDScript), Android, 2D cenital |
| **Modo** | Solo lectura. No se modificó, corrigió, borró ni commiteó nada del proyecto |
| **Dirección** | Claude, como director de auditoría y Red Team |
| **Destinatarios** | El desarrollador, que decide, y después el agente Fix/desarrollo |
| **IDs nuevos** | FROST-RT-18 a FROST-RT-55. Los de origen de cada especialista (ARQ, PLY, CMB, IA, FIS, AND, RTI, REF, INT) se conservan para trazar las pruebas |

## Reglas para quien lea este informe

1. **Nada de este informe está implementado.** Cada «posible solución» es una propuesta. Decide el desarrollador.
2. **Decisiones de diseño ya tomadas y respetadas.** No se reabren: RT-03 (vista instantánea), RT-07 (barrido de cámara al reaparecer), RT-10 (`expand`), RT-04 (d) (calma visible), RT-16 (b) (3 s de protección), 2-B, 3-B, 1-A (el dibujo del cono se queda) y RT-08 aplazado al Capítulo 1.
3. **Commits.** Sólo cuando el desarrollador lo ordene, en un único lote, y con el `dev_log.md` dentro del mismo commit.
4. **Severidad.** CRÍTICO / ALTO / MEDIO / BAJO / INFORMATIVO. **Certeza:** CONFIRMADO (reproducido), ALTA CONFIANZA (demostrado leyendo el código o con una prueba parcial) o HIPÓTESIS (sin reproducir). Ninguna hipótesis se presenta como bug reproducido.
5. **Tipo.** Bug real / riesgo potencial / decisión de diseño discutible / mejora de calidad. No se reporta nada como roto sólo porque «podría diseñarse de otra manera».

## Equipo y método

| # | Agente | Área | Hallazgos en bruto |
|---|---|---|---|
| 1 | Arquitectura (ARQ) | Escenas, scripts, recursos, autoload, señales, grupos, NodePaths, exportación, documentación | 13 |
| 2 | Player y ciclo de vida (PLY) | Spawn, muerte, reaparición, protección, cámara, checkpoints | 6 |
| 3 | Salud y combate (CMB) | HealthComponent, daño, cooldown, invulnerabilidad | 4 |
| 4 | IA de infectados (IA) | Máquina de estados, agitación, perfiles, percepción, memoria | 11 |
| 5 | Física y navegación (FIS) | Capas, colisiones, NavigationServer, horneado, separación | 7 |
| 6 | Android y rendimiento (AND) | Joystick táctil, InputManager, escalado, exportación, coste por fotograma | 7 |
| 7 | Red team independiente (RTI) | Ataque libre sin ver a los demás | 9 |
| 8 | Refutación cruzada (REF) | Intentó refutar los 57 hallazgos y detectar duplicados | +1 |
| 9 | Auditor de integración (INT) | Consolidó, resolvió contradicciones re-ejecutando y buscó fallos entre sistemas | +2 |
| — | Director | Verificó en persona los hallazgos MEDIO, comprobó la integridad del repo y redactó el informe | — |

**Fases.**
1. Reconocimiento.
2. Siete auditorías independientes en paralelo, cada una en su propia copia aislada.
3. Pruebas y reproducción en Godot 4.6.2 headless a 60 ticks fijos, más dos sesiones con ventana real para capturas.
4. Refutación cruzada e integración con nuevas ejecuciones.
5. Clasificación.

Fueron 9 agentes, 428 llamadas a herramientas y unas 2 h de trabajo en paralelo.

## Integridad del repositorio (condición de cierre)

- **Intacto.** Tomé la huella del repo antes de empezar y la repetí al final, con resultados idénticos:
  - `git diff` + lista de no rastreados: `6ca661c3…`.
  - Contenido de todos los archivos de `juego-zombies-2d` salvo `.godot`: `43f5df5a…`.
  - `git status` idéntico, HEAD `9da7ac6` en `main`, sin stash ni worktrees nuevos.
  - Ningún archivo del repo, `.godot/` y `.git/` incluidos, tiene fecha posterior a la línea base.
- **Único archivo añadido:** este informe, en `docs/red-team/`, el directorio de informes que autoriza el encargo. Lo escribí después de la comprobación y no toca archivos del juego.
- **Efectos fuera del repo, declarados:**
  1. Godot guarda un log por ejecución en `%APPDATA%\Godot\app_userdata\JUEGO_ZOMBIES_2D\logs` y conserva sólo los últimos. Los logs de tus sesiones anteriores en esa carpeta los han sustituido los de las pruebas.
  2. Una sonda de arquitectura con un proyecto vacío creó `%APPDATA%\Godot\app_userdata\x\`, que sólo contiene un log. Se puede borrar.
  3. El red team generó 2 capturas PNG en esa carpeta de datos de usuario y las movió a su copia de trabajo, así que allí no quedó nada.
- No se instaló nada, no se generó, firmó ni instaló ningún APK y no se tocaron ramas.

---

## A. Resumen ejecutivo

### A.1 Estado general

**Estable, sin hallazgos bloqueantes, críticos ni altos.** Los dos lotes de arreglos del 2026-12-02 aguantan los ataques de siete auditores independientes:

- Salud blindada: RT-01, RA-01, RA-02 y RA-04, con 31/31.
- Protección al reaparecer: 29/29; ningún daño atraviesa los 3 s.
- Reaparición sin duplicados ni fugas: 15 muertes seguidas, con el recuento de nodos estable (22 → 22).
- Decisiones 2-B, 3-B y RT-04 (d) cumplidas: 4/4, 12/12 y 16/16.
- Física sin túneles a ninguna tasa de ticks y roce con esquinas resuelto incluso con 20 infectados.
- `Tests/` fuera del paquete, uids íntegros y Resources compartidos que nadie modifica.
- Arquitectura sin ciclos de dependencias, con las señales subiendo de hijo a padre.

**El punto débil es el combate en grupo.** Tres defectos pequeños se suman:

- El cooldown de ataque se salta al salir y volver a entrar en el alcance (FROST-RT-18).
- Los perseguidores se funden en un solo punto encima del Player (FROST-RT-19).
- El orden de dibujo cambia tras la primera muerte (FROST-RT-22).

Juntos hacen que **recibas más daño del que dice la ficha y, después de morir una vez, no veas quién te golpea** (FROST-RT-20). Para un survival horror es el problema de legibilidad más serio que hay ahora.


### A.2 Cifras

| Severidad | Nº | | Certeza | Nº | | Tipo | Nº |
|---|---|---|---|---|---|---|---|
| CRÍTICO | 0 | | CONFIRMADO | 34 | | Bug real | 6 |
| ALTO | 0 | | ALTA CONFIANZA | 3 | | Riesgo potencial | 16 |
| MEDIO | 4 | | HIPÓTESIS | 1 | | Decisión de diseño discutible | 4 |
| BAJO | 32 | |  |  | | Mejora de calidad | 12 |
| INFORMATIVO | 2 | |  |  | |  |  |

**Total: 38 hallazgos distintos** (FROST-RT-18 a FROST-RT-55). Salen de 57 en bruto: 21 duplicados fusionados y ninguno refutado del todo; a 4 se les bajó la severidad. **14 tienen efecto en el código actual** y 24 son latentes o futuros.

### A.3 Los cuatro hallazgos de severidad MEDIO

| ID | En palabras sencillas | ¿Afecta hoy? | Verificado por el director |
|---|---|---|---|
| FROST-RT-18 | Si sales y vuelves a entrar en el alcance de un infectado, te golpea al instante aunque no haya pasado su tiempo de espera. Corriendo en círculo con varios detrás, recibes golpes mucho más seguidos que lo que dice su perfil. | Sí | Sí: 15 golpes en 3 s, con un máximo permitido de 4. En juego libre, hasta 6 golpes adelantados por partida |
| FROST-RT-19 | Cuando varios te persiguen, se colocan todos en tu mismo punto: tres parecen uno solo. | Sí | Sí: 1,8 px entre ellos |
| FROST-RT-20 | Combinación de RT-19 y RT-22: después de morir una vez, tu personaje se dibuja encima de los infectados que te alcanzan y no los ves. | Sí | Sí, leyendo el código; las capturas son del integrador |
| FROST-RT-21 | El joystick no se «suelta» si el juego se pausa o cambia de escena con el dedo apoyado. El personaje sigue andando solo. | No, hasta que exista pausa, game over o cambio de zona | Sí, leyendo el código |

### A.4 Sistemas más vulnerables

1. **Ataque del infectado** (`AttackArea` + `_attack_timer`, `infected.gd:832-896`). El cooldown mide cuánto tiempo seguido llevas dentro del área, no el tiempo desde el último golpe (RT-18). Ese mismo temporizador lo usan las decisiones 2-B y RT-16 (RT-24, RT-54).
2. **Persecución en grupo y legibilidad visual** (`_conducta_persecucion`, `_avanzar`, `_separation` y el orden de hijos de World). No hay distancia de contacto (RT-19), el infectado vibra encima del Player (RT-23) y el orden de dibujo se invierte (RT-22).
3. **Entrada táctil global** (`virtual_jostick.gd` + autoload `InputManager`). Su estado sobrevive a pausas y cambios de escena (RT-21).
4. **Datos de perfil** (`InfectedProfile` → `_aplicar_perfil`). Nada valida rangos ni la coherencia entre campos (RT-32, RT-33, RT-41, RT-42), y es justo lo que se tocará al calibrar en la 5.5.
5. **Arranque de la navegación** (FIX-NAV-01). Se salta al recargar la escena (RT-34) y, si no hay malla, espera en silencio (RT-40).
6. **Reaparición y futuros checkpoints** (`world.gd:58-141`, `player.gd`, `health_component.gd`). El checkpoint se pierde si se activa antes de `_ready`, hay ventanas en las que la reaparición se pierde y la protección lleva dos relojes (RT-35, RT-36, RT-43).

### A.5 Riesgos inmediatos: qué atender primero

1. **RT-18 → RT-19 (+ RT-23), en el mismo lote y en este orden.** Primero el temporizador que corre siempre; después la distancia de contacto. Aplicar sólo la distancia de contacto **empeora** RT-18 (medido en RT-24). Las dos juntas dan 0 golpes adelantados y 68,6 px entre infectados, con RT-16, RT-02 y RT-04 en verde (lo midió el integrador en copias parcheadas). **Antes necesitas decidir una cosa:** la tarea 4.1 estableció «al reingresar aplica daño inmediato».
2. **RT-22 (orden de dibujo).** Es barato y, junto con RT-19, elimina RT-20.
3. **RT-21, antes de añadir cualquier pausa, game over o cambio de zona.**
4. **Validar los perfiles antes de calibrar en la 5.5** (RT-32, RT-33, RT-41).
5. **H-4 y los 5 `.uid`** (RT-31): decidirlo en el próximo commit que ordenes.


---

## B. Mapa de arquitectura

Lo elaboró el integrador a partir de los siete mapas de los especialistas, y yo lo contrasté con main.tscn, world.tscn y world.gd.

```text
ARRANQUE Y ÁRBOL
- project.godot → run/main_scene = Scenes/main.tscn. Un único autoload: InputManager (Scripts/Core/input_manager.gd), que guarda un Vector2 global sin reset.
- Stretch canvas_items + expand (RT-10). Física a 60 ticks, sin interpolación. gl_compatibility.
- main.tscn: Game (Node2D, y_sort_enabled=true, sin efecto sobre los nietos) → World (world.tscn + world.gd) → CameraController (Camera2D, follow_target_path ../World/Player como respaldo) → VirtualJostick (CanvasLayer → Control con virtual_jostick.gd). World va antes que la cámara (convención 5).
- world.tscn: Ground y Walls (TileMapLayer, Laboratory_tileset.tres; Ground tiene 1693 celdas huérfanas de las fuentes 1 y 2), Navigation (NavigationRegion2D + navigation_baker.gd, que hornea de forma síncrona en _ready con agent_radius 26), PlayerSpawn (78,701), InfectedSpawns (Spawn1 (862,52), que solapa 4 px el muro; Spawn2; Spawn3).
- En ejecución: Player (índice 5) e Infected ×3 (índices 6-8). Tras reaparecer, el Player nuevo queda en el índice 8, encima de todos.

QUIÉN CREA A QUIÉN
- world.gd preloadea player.tscn, infected.tscn, los 3 perfiles .tres y tabla_default.tres (SpawnTable).
- _spawn_infected: _resolver_perfil_para_marcador (metadatos «profile» o «fase»; si no, tabla; si no, Hostilidad) → set_profile antes de add_child → _comprobar_holgura.
- No hay ciclos de preload. Los Resources compartidos sólo se leen.

SEÑALES Y FLUJO DE VIDA (de hijo a padre)
- El infectado llama a Player.receive_damage → HealthComponent.take_damage. Rechaza NaN, INF y valores ≤0; emite health_changed ANTES de fijar _dead e _invulnerable (RT-44) y después died.
- died → Player._on_died: apaga la física, sale del grupo «player» y emite player_died.
- player_died → World._on_player_died: guardia _respawn_pending y call_deferred(_spawn_player(true)).
- _spawn_player: queue_free + remove_child del viejo → instancia → nombre «Player» → add_child → global_position → proteger(3 s) → se baja la guardia.
- La protección vive en dos relojes: Player._proteccion_restante (lo leen los infectados con is_protected) y HealthComponent._invulnerability_timer (bloquea el daño).

CICLO DEL INFECTADO (infected.gd:279-308)
- _procesar_ataque (siempre) → si la navegación no arrancó, _try_start_navigation y return → decaimiento de la agitación → _percibir (grupo «player», sigilo, cono, hasta 3 rayos) → _evaluar_transiciones (RUTINA, ALERTA, PERSECUCION, BUSQUEDA; techo max_estado sólo para PERSECUCION y BUSQUEDA) → conducta → _avanzar (repath cada 0,2 s + _separation O(N²) + move_and_slide) → _actualizar_mirada.
- Ataque: AttackArea (r=28) body_entered golpea al instante y body_exited pone el temporizador a 0. _puede_golpear = estado ≠ RUTINA y Player no protegido.
- Perfiles: InfectedProfile .tres copiados sin validar en _aplicar_perfil.

ENTRADA
- Toque → Viewport (stretch) → Jostick._input (filtra por índice) → InputManager.set_joystick_vector → Player._physics_process lee InputManager.
- _notification del joystick sólo suelta en APPLICATION_FOCUS_OUT, APPLICATION_PAUSED y WM_WINDOW_FOCUS_OUT.
- La textura de Base es un sub_resource con load_path a .godot/imported (RT-37).

GRUPOS Y NOMBRES
- «player» (infectados y cámara) e «infected» (separación).
- World localiza al Player muerto por NOMBRE (RT-50).
- Las pruebas usan «World/Player» y «VirtualJostick/Jostick».

EXPORT
- Preset Android, all_resources, exclude_filter=Tests/* (verificado en el PCK), com.example.$genname, APK sin gradle.

PUNTOS CRÍTICOS DE INTEGRACIÓN
1. _attack_timer, compartido por el ataque normal, 2-B y RT-16.
2. Persecución sin distancia de contacto, separación de 60 px/s y orden de dibujo dependiente del árbol.
3. Estado global de InputManager frente a pausa y ciclo de vida de la escena.
4. _try_start_navigation frente a recargas, horneado asíncrono y mapas sin malla.
5. Dos relojes de protección frente al futuro revivir o los checkpoints.
6. Acoplamientos silenciosos entre exports del infectado y campos del perfil (target_desired_distance = separation_radius·1,25 frente a close_radius; search_duration frente a 1/agitacion_decaimiento).
```


---

## C. Hallazgos detallados

Van ordenados por ID, que sigue el orden de severidad. Cada ficha tiene los 15 campos pedidos, además del tipo, la sección, la relación con hallazgos previos, el veredicto de la revisión cruzada y la prioridad. Donde verifiqué algo por mi cuenta, añado una **Nota del director**.

| ID | Título | Severidad | Certeza | Tipo | Sección | Hoy / futuro | Prioridad |
|---|---|---|---|---|---|---|---|
| [FROST-RT-18](#frost-rt-18) | Salir y volver a entrar en el alcance del infectado se salta su attack_cooldown: la cadencia la marca la frecuencia de reentradas | MEDIO | CONFIRMADO | Bug real | Hallazgo | Hoy | 2 · Alta |
| [FROST-RT-19](#frost-rt-19) | En Persecución los infectados se funden entre sí encima del Player: tres parecen uno | MEDIO | CONFIRMADO | Bug real | Hallazgo | Hoy | 2 · Alta |
| [FROST-RT-20](#frost-rt-20) | Integración: tras la primera muerte, los perseguidores que te alcanzan quedan ocultos bajo el sprite del Player; antes de morir, tres se ven como una sola mancha | MEDIO | CONFIRMADO | Bug real | Integración | Hoy | 2 · Alta |
| [FROST-RT-21](#frost-rt-21) | El joystick no se suelta al pausar el árbol, al salir del árbol ni al ocultarse: InputManager conserva el vector y el Player camina solo | MEDIO | CONFIRMADO | Riesgo potencial | Integración | Futuro | 3 · Media |
| [FROST-RT-22](#frost-rt-22) | y_sort_enabled está en Game, donde no ordena nada: el orden de dibujo Player/infectados lo decide el árbol y se invierte tras la primera reaparición | BAJO | CONFIRMADO | Bug real | Hallazgo | Hoy | 3 · Media |
| [FROST-RT-23](#frost-rt-23) | En Persecución el infectado vibra encima de un Player quieto (rebasa el punto cada fotograma) | BAJO | CONFIRMADO | Bug real | Hallazgo | Hoy | 3 · Media |
| [FROST-RT-24](#frost-rt-24) | Integración: arreglar el apilamiento o la vibración con una distancia de contacto, sin arreglar antes el cooldown, aumenta los golpes que se lo saltan | BAJO | CONFIRMADO | Riesgo potencial | Integración | Hoy | 2 · Alta |
| [FROST-RT-25](#frost-rt-25) | La Búsqueda no se ancla a donde te perdió: tras llegar al punto merodea desde su propia posición y se aleja de él | BAJO | CONFIRMADO | Decisión de diseño discutible | Hallazgo | Hoy | 4 · Baja |
| [FROST-RT-26](#frost-rt-26) | Spawn1 nace 4 px dentro del muro norte y nadie valida los marcadores de aparición (tampoco los que quedan fuera del mapa) | BAJO | CONFIRMADO | Mejora de calidad | Hallazgo | Hoy | 4 · Baja |
| [FROST-RT-27](#frost-rt-27) | Integración RT-16 × búsqueda × temporizador: si mueres en el punto de reaparición y no te mueves, te matan a los ~5 s de reaparecer, y test_rt16 (ventana de 5 s) no lo cubre | BAJO | CONFIRMADO | Decisión de diseño discutible | Integración | Hoy | 4 · Baja |
| [FROST-RT-28](#frost-rt-28) | Siguen quedando comentarios y documentos que no dicen la verdad (continuación de RT-17) | BAJO | CONFIRMADO | Mejora de calidad | Hallazgo | Hoy | 4 · Baja |
| [FROST-RT-29](#frost-rt-29) | test_rt06_respawn_names.gd no ejecuta world.gd y su TEST 2 no puede fallar, pero el dev_log lo cita como regresión | BAJO | CONFIRMADO | Mejora de calidad | Hallazgo | Hoy | 4 · Baja |
| [FROST-RT-30](#frost-rt-30) | test_rt10_stretch: con la instrucción headless de su cabecera siempre da 2 FAIL, y su criterio de altura falla en pantallas 4:3 | BAJO | CONFIRMADO | Mejora de calidad | Hallazgo | Hoy | 4 · Baja |
| [FROST-RT-31](#frost-rt-31) | Higiene de repositorio: H-4 sin decidir, 5 .uid de pruebas sin versionar, .gitignore sin APK ni keystore y placeholders huérfanos en el paquete | BAJO | CONFIRMADO | Mejora de calidad | Hallazgo | Hoy | 3 · Media |
| [FROST-RT-32](#frost-rt-32) | Los perfiles InfectedProfile no validan sus datos: cooldown ≤ 0 da un golpe por fotograma, NaN apaga el ataque, daño ≤ 0 llena la consola y un decaimiento ≤ 0 rompe la máquina de estados | BAJO | CONFIRMADO | Riesgo potencial | Riesgo futuro | Futuro | 3 · Media |
| [FROST-RT-33](#frost-rt-33) | El techo de conducta max_estado = 0 («sólo Rutina») no se respeta: pasa a Alerta y golpea | BAJO | CONFIRMADO | Bug real | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-34](#frost-rt-34) | Integración escena × NavigationServer: FIX-NAV-01 se salta al recargar la escena y el primer merodeo vuelve a ser (0,0); hoy lo salva una coincidencia en _llego_a | BAJO | CONFIRMADO | Riesgo potencial | Integración | Futuro | 4 · Baja |
| [FROST-RT-35](#frost-rt-35) | Dos ventanas en las que la reaparición se pierde y el Player queda muerto para siempre (World fuera del árbol; muerte síncrona durante add_child) | BAJO | CONFIRMADO | Riesgo potencial | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-36](#frost-rt-36) | El checkpoint activo puede perderse en silencio: World._ready lo sobrescribe y la vuelta a PlayerSpawn no avisa | BAJO | CONFIRMADO | Riesgo potencial | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-37](#frost-rt-37) | La base del joystick carga su textura desde la caché .godot/imported del jpeg del infectado: dependencia oculta que se rompe al cambiar el arte | BAJO | CONFIRMADO | Riesgo potencial | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-38](#frost-rt-38) | La malla de navegación se hornea de forma síncrona en _ready y su coste crece con el número de polígonos: segundos en mapas de salas de 150-256 celdas | BAJO | CONFIRMADO | Riesgo potencial | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-39](#frost-rt-39) | La separación O(N²) domina el coste por infectado a partir de ~20 (medido en PC); el dibujo del cono duplica el coste si se activa para medir | BAJO | CONFIRMADO | Riesgo potencial | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-40](#frost-rt-40) | Sin malla de navegación, toda la IA queda inerte para siempre y sin ningún aviso, aunque world.gd llama «opcional» al nodo Navigation | BAJO | CONFIRMADO | Riesgo potencial | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-41](#frost-rt-41) | Si search_duration ≥ 1/agitacion_decaimiento desaparece en silencio la fase visible de calma (RT-04 d) | BAJO | CONFIRMADO | Riesgo potencial | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-42](#frost-rt-42) | Que quedarse quieto no te salve a quemarropa depende de un margen de 4 px entre un export del infectado y un dato del perfil | BAJO | CONFIRMADO | Riesgo potencial | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-43](#frost-rt-43) | La protección al reaparecer vive en dos relojes independientes (Player y HealthComponent), y reset() no puede «revivir» al Player | BAJO | CONFIRMADO | Mejora de calidad | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-44](#frost-rt-44) | take_damage emite health_changed antes de fijar _invulnerable y _dead: un oyente que vuelva a dañar provoca un died doble | BAJO | CONFIRMADO | Riesgo potencial | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-45](#frost-rt-45) | respawn_protection_seconds no se valida igual en World y en Player: INF anula la protección y NaN o negativos la apagan sin avisar | BAJO | CONFIRMADO | Mejora de calidad | Riesgo futuro | Futuro | 5 · Opcional |
| [FROST-RT-46](#frost-rt-46) | Metadatos de fase de los marcadores: «perfil» se ignora y una errata cae en silencio a la tabla aleatoria | BAJO | CONFIRMADO | Riesgo potencial | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-47](#frost-rt-47) | 1693 celdas de Ground apuntan a fuentes del TileSet que no existen; si el rectángulo de muros crece, pasan a ser navegables | BAJO | CONFIRMADO | Riesgo potencial | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-48](#frost-rt-48) | _comprobar_holgura acepta en silencio un cuerpo igual de ancho que la holgura (holgura cero), y con él vuelve el roce con esquinas | BAJO | CONFIRMADO | Mejora de calidad | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-49](#frost-rt-49) | El baker ignora la posición de las capas de tiles: si se desplazan, la malla deja de coincidir con los muros sin avisar | BAJO | CONFIRMADO | Mejora de calidad | Riesgo futuro | Futuro | 5 · Opcional |
| [FROST-RT-50](#frost-rt-50) | World identifica al Player por su nombre «Player»; el respaldo por NodePath de la cámara está muerto para el Player | BAJO | CONFIRMADO | Mejora de calidad | Mejora opcional | Futuro | 5 · Opcional |
| [FROST-RT-51](#frost-rt-51) | El preset de Android instala, pero no sirve tal cual para Google Play (com.example, APK sin gradle, targetSdk de la plantilla, keystore de release vacío) | BAJO | ALTA CONFIANZA | Riesgo potencial | Riesgo futuro | Futuro | 4 · Baja |
| [FROST-RT-52](#frost-rt-52) | El repath recalcula la ruta entera aunque el destino no haya cambiado (93-94 % de los repaths en Rutina) | BAJO | ALTA CONFIANZA | Mejora de calidad | Mejora opcional | Futuro | 5 · Opcional |
| [FROST-RT-53](#frost-rt-53) | Sin interpolación de física ni tope de FPS: posible tirón y gasto extra en pantallas de 90/120 Hz | BAJO | HIPÓTESIS | Mejora de calidad | Mejora opcional | Hoy | 5 · Opcional |
| [FROST-RT-54](#frost-rt-54) | Integración RT-16 × temporizador «listo» × víctima sin i-frames: todos los que te tienen encima golpean en el mismo fotograma al acabar la protección | INFORMATIVO | CONFIRMADO | Decisión de diseño discutible | Integración | Futuro | 5 · Opcional |
| [FROST-RT-55](#frost-rt-55) | Para el Capítulo 1: World concentra vida, checkpoints, spawn y validación, y el estado del checkpoint muere con la escena | INFORMATIVO | ALTA CONFIANZA | Decisión de diseño discutible | Mejora opcional | Futuro | 5 · Opcional |


### FROST-RT-18

**Salir y volver a entrar en el alcance del infectado se salta su attack_cooldown: la cadencia la marca la frecuencia de reentradas**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-18 (origen: CMB-01, IA-02, RTI-01) |
| 2. Nombre | Salir y volver a entrar en el alcance del infectado se salta su attack_cooldown: la cadencia la marca la frecuencia de reentradas |
| 3. Severidad | **MEDIO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | _on_attack_area_body_entered / _on_attack_area_body_exited / _procesar_ataque |
| 7. Líneas exactas | infected.gd:832-852, 881-896 |
| Tipo · Sección · Prioridad | Bug real · Hallazgo (afecta hoy) · 2 · Alta |

**8. Explicación sencilla.**

Entre golpe y golpe, el infectado tiene que esperar. Pero esa espera se borra cada vez que sales de su alcance, y al volver a entrar te golpea al instante. Si entras y sales varias veces (corriendo en círculos con infectados detrás, o con el pulgar temblando junto a uno parado), recibes golpes mucho más seguidos de lo que dice su ficha.

**9. Explicación técnica.**

body_exited pone _attack_timer = 0.0 (l.896). body_entered, si _puede_golpear, golpea sin mirar el temporizador y lo fija a attack_cooldown (l.889-890). Mientras _target_in_range es null, _procesar_ataque sale en l.833-834 y el reloj no avanza. El cooldown mide la estancia continua dentro del área, no el tiempo desde el último golpe. El Player tiene invulnerability_duration = 0 («el cooldown vive en el atacante», health_component.gd:40-43), así que nada más limita la frecuencia. Incumple la garantía escrita en el dev_log de la tarea 4.1 (dev_log.md:441): «El cooldown garantiza que el daño no se aplique cada frame».

**10. Escenario.**

Player que corre en círculos cerrados o que cruza el borde de los 54 px (28 del AttackArea + 26 del Player) con uno o varios Hostilidad o Adaptación en Alerta o más. Huyendo en línea recta no ocurre.

**11. Consecuencias.**

Más daño del que fijan los perfiles: 4 Hostilidad meten hasta 7 golpes en 1 s (140 de daño frente a 80), y un mismo infectado llega a golpear dos veces en 0,033 s. La calibración de la 5.5 se haría sobre una cadencia que no es la del perfil.

**12. Evidencia.**

Código: `_attack_timer = attack_cooldown; _aplicar_dano_al_objetivo()` en body_entered y `_attack_timer = 0.0` en body_exited.
Mecanismo:
- cmb_reentrada (CMB): 18 golpes en 3 s frente a un techo de 4; intervalo mínimo 0,133-0,150 s.
- ref --caso=reentrada: 30 golpes en 3 s frente a un techo de 3.
Juego libre, re-ejecutado por mí en la copia integracion (rti_escenarios --caso=manada --patron=circulo, n=4, semillas 1-3):
- Hostilidad: 9, 17 y 10 intervalos por debajo del cooldown; mínimo 0,083, 0,033 y 0,267 s.
- Adaptación: 25, 22 y 25 intervalos; 157-163 golpes frente a un techo de 152; mínimo 0,033 s.
- 1 Adaptación sola: 42 golpes (techo 38), 7 intervalos, mínimo 0,100 s.
Con el arreglo aplicado en la copia parcheada work/int_fixB: 0 intervalos por debajo del cooldown en las 6 ejecuciones (mínimo 0,983 y 0,783 s).

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia>/juego-zombies-2d res://Tests/rti_escenarios.tscn -- --caso=manada --n=4 --perfil=hostilidad --patron=circulo --semilla=2 (script copiado de work/red-team-indep). Mecanismo: res://Tests/cmb_reentrada.tscn o res://Tests/ref/ref.tscn -- --caso=reentrada.

**14. Posible solución (no implementada).**

Que el temporizador mida el tiempo desde el último golpe y corra siempre:
- Al inicio de _procesar_ataque: `_attack_timer = maxf(_attack_timer - delta, 0.0)`.
- Quitar `_attack_timer = 0.0` de body_exited y de la rama «no puede golpear».
- En body_entered, golpear sólo si `_puede_golpear(body) and _attack_timer <= 0.0`.
- En _procesar_ataque, golpear cuando `_attack_timer <= 0.0`.
Es el parche exacto que probé (work/int_patch.py, modo B). Matiz medido: como body_entered llega antes que _physics_process en el mismo paso, el intervalo real queda un fotograma por debajo del cooldown (0,983 s frente a 1,0 s). Las pruebas deben tolerar 1 fotograma.

**15. Riesgo de regresión.**

Verificado con este arreglo más la distancia de contacto (work/int_fixAB): test_rt16_respawn 29/29 (contacto a 3,02 s), test_rt02_ataque_sin_detectar 4/4 y test_rt04_rendicion 16/16. Cambia la verificación de la tarea 4.1 («al reingresar aplica 25 más»): un segundo golpe inmediato tras salir y entrar en menos de un cooldown ya no ocurre. Debe confirmarlo el desarrollador. Hay que aplicarlo antes o a la vez que FROST-RT-19 (ver FROST-RT-24).

**Relación con hallazgos previos.** Tarea 4.1; RT-02 (decisión 2-B) y RT-16 (temporizador «listo» al acabar la protección) comparten _attack_timer

**Revisión cruzada.** Refutación: SE_SOSTIENE (MEDIO). Reprodujo el mecanismo, pero en sus 4 persecuciones libres no vio exceso. Para resolverlo re-ejecuté en mi copia el escenario de RTI (círculo con vuelta al centro, 4 infectados): hubo exceso en 6 de 6 ejecuciones. Queda MEDIO y CONFIRMADO en juego libre para ese patrón. Falta medir la frecuencia con el joystick táctil real.

> **Nota del director.** Verificado de forma independiente en una copia limpia (work/director, Tests/dir_verif.tscn). Mecanismo: 15 golpes en 3 s, con un techo de 4 por cooldown. Juego libre con 3 Hostilidad persiguiendo a un Player que corre en círculo con el joystick: 3, 6 y 6 intervalos por debajo del cooldown en 3 semillas; mínimo 0,100 s. Matiz: la tarea 4.1 definió y verificó «daño inmediato al entrar» y «al reingresar aplica 25 más» (dev_log.md:438 y 443), pero su propio motivo dice que el cooldown impide el daño cada fotograma (l.441). Es a la vez un bug y una decisión antigua que choca con su motivo. Decide el desarrollador qué regla manda.


### FROST-RT-19

**En Persecución los infectados se funden entre sí encima del Player: tres parecen uno**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-19 (origen: FIS-01, RTI-09 (parte de apilamiento)) |
| 2. Nombre | En Persecución los infectados se funden entre sí encima del Player: tres parecen uno |
| 3. Severidad | **MEDIO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | _conducta_persecucion / _avanzar / _separation |
| 7. Líneas exactas | infected.gd:106-110, 647-658, 703-725, 807-827 |
| Tipo · Sección · Prioridad | Bug real · Hallazgo (afecta hoy) · 2 · Alta |

**8. Explicación sencilla.**

Cuando varios infectados te persiguen, todos quieren pisar el punto exacto donde estás y nunca se paran al llegar. El empujón que los separa (60 px/s) es mucho más débil que su carrera (220-280 px/s), así que acaban unos encima de otros a menos de 2 px. Tres infectados se ven como uno solo y te pegan los tres.

**9. Explicación técnica.**

En Persecución, _detenerse_al_llegar = false (l.658) y el destino es _ultima_posicion_conocida, la misma para todos. _avanzar suma la dirección de la ruta × speed más _separation(), cuya repulsión máxima por vecino es separation_strength = 60 px/s (l.110, 827). No hay distancia de contacto, así que el equilibrio está con todos en el mismo punto. Incumple la intención de la l.109 («que se amontonen sin fundirse»). Subir la fuerza no basta: con 220 y 300 px/s el par más cercano sigue a 13,9 y 18,1 px.

**10. Escenario.**

Dos o tres Hostilidad o Adaptación detectan al Player y lo alcanzan, tanto si está quieto como si se mueve en círculo. Es la situación de combate más frecuente.

**11. Consecuencias.**

La amenaza no se lee: no sabes cuántos tienes encima. Con las oleadas de 15-20 del GDD serían una sola mancha. Combinado con FROST-RT-22, tras la primera muerte quedan ocultos del todo (FROST-RT-20).

**12. Evidencia.**

Re-ejecutado por mí (copia integracion, Tests/fis/fis_pila.tscn de FIS):
- Hostilidad, Player quieto: «distancia mínima entre dos infectados: media 1.8 px, mínimo 1.8 px; 100 % < 10 px; infectado-player 1.8 px».
- Adaptación en círculo: media 4,3 px, 99 % a < 10 px.
- FIS con sep=220/300: 13,9 y 18,1 px.
Con la distancia de contacto de 40 px (work/int_fixA): media 68,6 px entre infectados, 0 % a < 24 px, 39,7 px al Player y el mismo daño recibido.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia>/juego-zombies-2d res://Tests/fis/fis_pila.tscn -- --perfil=hostilidad --modo=quieto (también --modo=circulo, --perfil=adaptacion, --sep=220)

**14. Posible solución (no implementada).**

Dar a la Persecución una distancia de contacto por debajo del alcance del golpe (p. ej. 40 px < 54): si la distancia al punto de persecución es menor, deseada = ZERO y sólo actúa la separación, que entonces los reparte alrededor. Probado: `if _estado == Estado.PERSECUCION and global_position.distance_to(_ultima_posicion_conocida) < 40.0: deseada = Vector2.ZERO` en _avanzar (work/int_patch.py, modo A). No basta con subir separation_strength (medido). Rodear y flanquear queda para después de la demo.

**15. Riesgo de regresión.**

La distancia de contacto multiplica los cruces del borde del AttackArea. Aplicada sola aumenta los golpes que se saltan el cooldown (FROST-RT-24), así que debe ir con FROST-RT-18 o después. Con ambos parches: RT-16 29/29, RT-02 4/4, RT-04 16/16. Hay que mantener la detección a quemarropa (close_radius de 48 a 80 frente a 40) y la mirada (MIRADA_MINIMA 30 px).

**Relación con hallazgos previos.** Ninguno directo. El dev_log del Bloque 1 dejó los 60 px/s «elegidos a ojo». Relacionado con FROST-RT-23 (misma causa raíz, síntoma distinto) y FROST-RT-20.

**Revisión cruzada.** Refutación: SE_SOSTIENE (MEDIO), con una reproducción parcial (par más cercano a 24,3 px de media). Contradicción resuelta: su sonda acabó con estados [0, 2, 2], es decir, un infectado en Rutina a ~100 px, y promedia con él. La sonda de FIS sólo cuenta los fotogramas con los tres persiguiendo, y en mi copia da 1,8 px. CONFIRMADO.

> **Nota del director.** Verificado de forma independiente (work/director). Con el Player quieto y 3 Hostilidad en Persecución, en 120 fotogramas válidos el par más cercano estuvo a 1,8 px de media y a 1,8 px como mínimo. La distancia media al Player fue de 1,8 px. Coincide al décimo con la medición del integrador.


### FROST-RT-20

**Integración: tras la primera muerte, los perseguidores que te alcanzan quedan ocultos bajo el sprite del Player; antes de morir, tres se ven como una sola mancha**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-20 (origen: INT-01) |
| 2. Nombre | Integración: tras la primera muerte, los perseguidores que te alcanzan quedan ocultos bajo el sprite del Player; antes de morir, tres se ven como una sola mancha |
| 3. Severidad | **MEDIO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/World/world.gd` |
| 6. Función / bloque | World._ready / _spawn_player (orden de hijos) × Infected._conducta_persecucion / _avanzar |
| 7. Líneas exactas | world.gd:58-61, 115; main.tscn:8; infected.gd:647-658, 703-725 |
| Tipo · Sección · Prioridad | Bug real · Integración (afecta hoy) · 2 · Alta |

**8. Explicación sencilla.**

Se juntan dos fallos. Los perseguidores se colocan justo en tu centro (FROST-RT-19) y, después de morir una vez, tu personaje se dibuja encima de ellos (FROST-RT-22). Resultado: si tras reaparecer te alcanzan y te quedas quieto, no ves a ninguno aunque tengas tres encima golpeándote. En la primera vida pasa lo contrario: los tres se ven como una única mancha negra que tapa al jugador.

**9. Explicación técnica.**

FROST-RT-19 lleva a los perseguidores a 1-3 px del centro del Player. El sprite del Player (32×32 px escalado ×2,5, unos 80×83 px, torso de ~45 px) cubre el del infectado placeholder (~28×58 px). World no tiene y_sort y el Player reaparecido se añade al final (índice 8), así que se dibuja encima. En la primera vida el Player tiene el índice 5 y los infectados el 6-8, que se dibujan encima superpuestos en el mismo punto. Ninguno de los dos fallos por separado produce la invisibilidad: hace falta la combinación.

**10. Escenario.**

Cualquier partida tras la primera muerte: el jugador se para (o se queda casi quieto) y 2-3 Hostilidad o Adaptación lo alcanzan en Persecución.

**11. Consecuencias.**

El jugador pierde vida sin ver ningún atacante, justo después de haber muerto una vez. Antes de morir, no sabe si tiene 1 o 3 encima. En un survival horror es un fallo de legibilidad grave, y hace que el daño extra de FROST-RT-18 parezca arbitrario.

**12. Evidencia.**

Sonda propia CON ventana real (1280×720, ANGLE/Intel HD 5500), Tests/int/int_pila_visible.gd en la copia integracion. Cuenta los píxeles negros (cuerpo del infectado) en 120×120 px alrededor del Player:
- Player solo: 245.
- Vida 1, pila de 3 Hostilidad en estados [2, 2, 2] a 0,7, 2,6 y 1,1 px del Player: 1230 (una sola mancha encima del Player).
- Vida 2 (Player en el índice 8), misma pila a 2,7, 1,0 y 2,8 px: 328 (sólo 83 píxeles más que el Player solo).
Capturas: C:/Users/HERICK/AppData/Local/Temp/claude/s/796911329233/scratchpad/work/int_out/int_pila_v1.png (elipse negra sobre el Player) e int_pila_v2.png (sólo se ve el Player). Coincide con la captura forzada de RTI (red-team-indep/rti_tras_reaparecer.png).

**13. Reproducción.**

"<godot>" --fixed-fps 60 --resolution 1280x720 --path C:/Users/HERICK/AppData/Local/Temp/claude/s/796911329233/scratchpad/work/integracion/juego-zombies-2d res://Tests/int/int_pila_visible.tscn (abre una ventana unos segundos y guarda los PNG en work/int_out).

**14. Posible solución (no implementada).**

Arreglar las dos causas:
- FROST-RT-19: con la distancia de contacto de 40 px quedan alrededor del Player y no en su centro.
- FROST-RT-22: orden estable con move_child o con un contenedor de entidades con y_sort.
Sólo con RT-22, la pila se vería pero como una sola mancha. Sólo con RT-19, el solape parcial seguiría cambiando entre vidas.

**15. Riesgo de regresión.**

Los de FROST-RT-19 (ir después de RT-18) y FROST-RT-22 (no poner y_sort en World directamente por las celdas con Y negativa; mover el Player a un contenedor rompe el get_node por nombre y el NodePath de respaldo de la cámara).

**Relación con hallazgos previos.** FIS-01, ARQ-05 / PLY-05 / RTI-03, CMB-01

**Revisión cruzada.** Nuevo en la integración: no aparece en la refutación. La refutación confirmó las dos causas por separado (FIS-01 SE_SOSTIENE y ARQ-05 subido a CONFIRMADO). Yo medí la combinación con persecución real (no forzada) y ventana real.

> **Nota del director.** Revisado leyendo el código: y_sort sólo está en Game (main.tscn:8) y world.gd:115 añade el Player reaparecido al final de World. Las capturas con ventana son del integrador y del red team; no las repetí.


### FROST-RT-21

**El joystick no se suelta al pausar el árbol, al salir del árbol ni al ocultarse: InputManager conserva el vector y el Player camina solo**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-21 (origen: AND-01, ARQ-01, RTI-02, REF-01) |
| 2. Nombre | El joystick no se suelta al pausar el árbol, al salir del árbol ni al ocultarse: InputManager conserva el vector y el Player camina solo |
| 3. Severidad | **MEDIO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/UI/virtual_jostick.gd` |
| 6. Función / bloque | _notification / _input / _handle_drag / _release; InputManager.set_joystick_vector |
| 7. Líneas exactas | virtual_jostick.gd:37-47, 50-59, 62-84, 115-124; input_manager.gd:3-13 |
| Tipo · Sección · Prioridad | Riesgo potencial · Integración (futuro) · 3 · Media |

**8. Explicación sencilla.**

La dirección del joystick se guarda en un «buzón» global que sobrevive a la escena. Si el juego se pausa, se reinicia, cambia de zona o oculta el joystick mientras tienes el pulgar encima, nadie vacía ese buzón y el personaje sale andando solo al volver. Además, tras una pausa, un dedo nuevo en cualquier parte de la pantalla puede «secuestrar» el joystick. Hoy no hay pausa ni cambio de escena, pero en cuanto existan pasará en el flujo normal.

**9. Explicación técnica.**

_notification sólo atiende APPLICATION_FOCUS_OUT, APPLICATION_PAUSED y WM_WINDOW_FOCUS_OUT (RT-09). Con get_tree().paused, el Control (PAUSABLE por herencia de root) no recibe _input y se pierde el soltar. Al liberar la escena no hay EXIT_TREE ni PREDELETE que llame a _release(), y el joystick nuevo arranca con _touch_index = -1 e ignora el soltar del dedo viejo. _input no comprueba is_visible_in_tree(). Con _is_pressed colgado, cualquier toque nuevo con índice 0 mueve el stick por _handle_drag. InputManager no tiene reset.

**10. Escenario.**

Con el pulgar en el joystick: menú de pausa en el que se suelta el dedo; game over, reinicio o cambio de zona con change_scene o reload; ocultar el HUD en una cinemática.

**11. Consecuencias.**

El Player de la escena nueva o reanudada camina solo a ~176 px/s hacia la última dirección, quizá hacia infectados, hasta que el jugador vuelva a tocar el joystick. Es el mismo síntoma que RT-09 por otra vía.

**12. Evidencia.**

- AND (test_and_joystick): [I] tras despausar {active=true vec=(0.98, 0)}; [J] escena nueva sin tocar nada, 85,3 px en 30 fotogramas; [H] el joystick oculto recibe toques; test_and_pausa: un toque nuevo en (1100,300) con índice 0 dirige el stick.
- ARQ (arq_sondas [input]): tras main.queue_free y un main nuevo, el Player avanzó 176,5 px en 1 s.
- RTI: 174 px en 1 s.
- Refutación (main en PAUSABLE): 173,5 px en 1 s.
grep: no hay paused, change_scene ni reload_current_scene en Scripts/ ni en Scenes/ (por eso futuro=true).

**13. Reproducción.**

En la copia work/android-rendimiento: godot --headless --fixed-fps 60 --path <copia> res://Tests/and/test_and_joystick.tscn (casos H, I y J) y res://Tests/and/test_and_pausa.tscn. O bien work/refutacion: res://Tests/ref/ref.tscn -- --caso=pausa --main_mode=pausable.

**14. Posible solución (no implementada).**

Ampliar el _notification que ya existe:
- NOTIFICATION_EXIT_TREE (o PREDELETE) y NOTIFICATION_PAUSED → _release() si _is_pressed.
- NOTIFICATION_VISIBILITY_CHANGED con not is_visible_in_tree() → _release().
- En _input, retornar si not is_visible_in_tree().
Opcional: InputManager.reset() para el futuro gestor de escenas. Añadir los casos a test_rt09_joystick_focus. La prueba de pausa debe montar la escena con `main.process_mode = Node.PROCESS_MODE_PAUSABLE` explícito y la raíz de prueba en ALWAYS. Si main hereda ALWAYS, la prueba da verde con el bug presente (REF-01: le pasó a arq_pausa.gd:3, que concluyó por error que la pausa no lo reproducía).

**15. Riesgo de regresión.**

Bajo: reutiliza _release(). Si algún día el HUD táctil debe funcionar en pausa, soltar en PAUSED choca con eso y habrá que decidir el process_mode del joystick. Comprobar al cerrar el juego que InputManager sigue vivo en EXIT_TREE (los hijos de root salen en orden inverso). test_rt09 14/14 debe seguir pasando.

**Relación con hallazgos previos.** RT-09 (mismo síntoma por otra vía), RT-12 (autoload), RT-13 / ARQ-11 (pruebas que no pueden fallar: REF-01)

**Revisión cruzada.** Refutación: AND-01 SE_SOSTIENE (MEDIO); ARQ-01 y RTI-02 son duplicados. Resolvió la contradicción con ARQ-01 («la pausa no se reproduce»): era un artefacto de montaje (raíz en ALWAYS). REF-01 se incorpora a la solución como requisito de la prueba.

> **Nota del director.** Revisado leyendo el código: virtual_jostick.gd:44-47 sólo atiende el foco y la pausa de la aplicación, e input_manager.gd no tiene reset. Hoy no se manifiesta, porque el juego aún no tiene pausa, game over ni cambio de escena. Se mantiene en MEDIO porque se dispara en el flujo normal en cuanto exista cualquiera de ellos.


### FROST-RT-22

**y_sort_enabled está en Game, donde no ordena nada: el orden de dibujo Player/infectados lo decide el árbol y se invierte tras la primera reaparición**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-22 (origen: ARQ-05, PLY-05, RTI-03) |
| 2. Nombre | y_sort_enabled está en Game, donde no ordena nada: el orden de dibujo Player/infectados lo decide el árbol y se invierte tras la primera reaparición |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scenes/main.tscn` |
| 6. Función / bloque | nodo Game (y_sort_enabled) / World._ready y _spawn_player |
| 7. Líneas exactas | main.tscn:7-8; world.gd:58-61, 115 |
| Tipo · Sección · Prioridad | Bug real · Hallazgo (afecta hoy) · 3 · Media |

**8. Explicación sencilla.**

Alguien activó «ordenar por altura» en el nodo raíz, pero ahí no afecta a los personajes. En la primera vida los infectados se dibujan encima del jugador; desde la primera muerte, el jugador se dibuja encima de ellos y los tapa.

**9. Explicación técnica.**

En Godot 4, un hijo sin y_sort dentro de un padre con y_sort se ordena como bloque, y sus hijos se dibujan en orden de árbol. Game sólo tiene World, Camera2D y un CanvasLayer. World añade el Player antes que los infectados (índice 5 frente a 6-8), y al reaparecer lo añade al final (índice 8). También cambia el orden de _physics_process, con un efecto de un fotograma que es despreciable.

**10. Escenario.**

Cualquier solape entre el Player y un infectado (no colisionan entre sí: convención 4), antes y después de la primera muerte.

**11. Consecuencias.**

Inconsistencia visual entre vidas. Junto con FROST-RT-19, el atacante desaparece bajo el Player (FROST-RT-20). Con el arte definitivo no habría profundidad por Y.

**12. Evidencia.**

Índices: «Vida 1: Player=5; infectados=[6, 7, 8]» y «Vida 2: Player=8; infectados=[5, 6, 7]» (PLY, ARQ, RTI). World.y_sort_enabled=false. Capturas con ventana real: RTI (rti_inicio.png frente a rti_tras_reaparecer.png) y las mías de referencia (int_ref_solo_v1/v2, índice 5 frente a 8).

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia> res://Tests/audit_ply_extra.tscn (índices). Con ventana: res://Tests/rti_escenarios.tscn -- --caso=dibujo o res://Tests/int/int_pila_visible.tscn.

**14. Posible solución (no implementada).**

Dos opciones:
- Mínima: move_child(player, indice_fijo) tras add_child en _spawn_player, para conservar el orden de la primera vida.
- Recomendada para el arte: un Node2D «Entidades» con y_sort_enabled donde World cree al Player y a los infectados.
Quitar el y_sort de Game si no tiene propósito.

**15. Riesgo de regresión.**

No activar y_sort directamente en World: entrarían en el orden los TileMapLayer, y el mapa tiene celdas con Y negativa (los muros empiezan en la fila -7), así que un personaje podría quedar bajo el suelo. Mover el Player a un contenedor rompe get_node_or_null(PLAYER_NODE_NAME) (world.gd:101), el respaldo ../World/Player de la cámara y las pruebas RT-06 y RT-16. move_child no rompe nada de eso.

**Relación con hallazgos previos.** RT-06 (la reaparición crea una instancia nueva)

**Revisión cruzada.** Refutación: SE_SOSTIENE; lo sube a CONFIRMADO por la captura de RTI. PLY-05 y RTI-03 son duplicados. Su gravedad real aparece al combinarlo con FROST-RT-19 (ver FROST-RT-20).


### FROST-RT-23

**En Persecución el infectado vibra encima de un Player quieto (rebasa el punto cada fotograma)**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-23 (origen: IA-03) |
| 2. Nombre | En Persecución el infectado vibra encima de un Player quieto (rebasa el punto cada fotograma) |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | _conducta_persecucion / _avanzar |
| 7. Líneas exactas | infected.gd:647-658, 703-725 (direction_to(next_point) * _velocidad_actual), 382-383 |
| Tipo · Sección · Prioridad | Bug real · Hallazgo (afecta hoy) · 3 · Media |

**8. Explicación sencilla.**

Cuando un perseguidor te alcanza y te quedas quieto, se pone encima de ti y tiembla: cada fotograma da un paso completo a un lado y al siguiente al otro. La cabeza está protegida contra ese temblor; el cuerpo no.

**9. Explicación técnica.**

No hay llegada en Persecución. Encima del objetivo, direction_to(next_point) da un vector unitario de un desfase de menos de un píxel, y se aplica la velocidad completa: rebasa 3,7 px (Hostilidad) o 4,7 px (Adaptación) y en el fotograma siguiente invierte el sentido. MIRADA_MINIMA congela la mirada, pero no la velocidad. La velocity de 220-280 px/s sin desplazamiento real también engañará a una futura animación de andar.

**10. Escenario.**

Un Hostilidad o un Adaptación te alcanza en suelo abierto y te quedas quieto (o una futura cinemática te bloquea).

**11. Consecuencias.**

Temblor de unos ±2 px a 30 Hz sobre el Player mientras te golpea. Es estético, pero choca con la legibilidad que pide el blueprint.

**12. Evidencia.**

ia_audit_encima (main.tscn real), segundos 1-3: Hostilidad |v| media 220 px/s, 122 inversiones de sentido en 122 fotogramas, ≤3,3 px del Player; Adaptación 280 px/s, 122/122, ≤2,4 px. Headless no renderiza: la vibración no se ha visto en pantalla.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia ia-infectados>/juego-zombies-2d res://Tests/ia_audit_encima.tscn

**14. Posible solución (no implementada).**

Comportamiento de llegada: limitar el paso a distancia/delta hacia el siguiente punto, o usar la misma distancia de contacto de FROST-RT-19 (con deseada = ZERO por debajo de 40 px no hay rebase). No medí la vibración con ese parche; se deduce de que anula la velocidad deseada.

**15. Riesgo de regresión.**

Si para antes de los 54 px aumentan los cruces del borde del AttackArea: aplicar FROST-RT-18 antes (FROST-RT-24). Comprobar que la persecución de un Player que huye no se ralentiza.

**Relación con hallazgos previos.** Ninguno (el blueprint registró «se planta a 1,7 px del jugador» sin medir la vibración)

**Revisión cruzada.** Refutación: SE_SOSTIENE (BAJO). Misma causa raíz que FIS-01 (persecución sin distancia de contacto), con síntoma distinto; conviene arreglarlos juntos.


### FROST-RT-24

**Integración: arreglar el apilamiento o la vibración con una distancia de contacto, sin arreglar antes el cooldown, aumenta los golpes que se lo saltan**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-24 (origen: INT-02) |
| 2. Nombre | Integración: arreglar el apilamiento o la vibración con una distancia de contacto, sin arreglar antes el cooldown, aumenta los golpes que se lo saltan |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | _avanzar (distancia de contacto propuesta) × _on_attack_area_body_entered/exited |
| 7. Líneas exactas | infected.gd:703-725, 881-896 |
| Tipo · Sección · Prioridad | Riesgo potencial · Integración (afecta hoy) · 2 · Alta |

**8. Explicación sencilla.**

La forma natural de que los perseguidores no se apilen es que se paren un poco antes de tocarte. Pero si se paran justo en el borde de su alcance, entras y sales de él más a menudo, y con el fallo del cooldown cada entrada es un golpe gratis. Los dos arreglos deben ir juntos, y el del cooldown primero.

**9. Explicación técnica.**

La distancia de contacto (40 px) coloca al infectado cerca del borde de 54 px del AttackArea. Con el Player moviéndose, el borde se cruza más veces, y cada body_entered golpea al instante mientras siga vigente el comportamiento de FROST-RT-18.

**10. Escenario.**

El agente Fix aplica primero FROST-RT-19 o FROST-RT-23 (distancia de contacto) y deja FROST-RT-18 para después.

**11. Consecuencias.**

Más daño excesivo que hoy durante el periodo intermedio. La calibración hecha en ese estado quedaría sesgada.

**12. Evidencia.**

Copias parcheadas con work/int_patch.py y rti_escenarios --caso=manada --n=4 --patron=circulo, semillas 1-3. Entradas al área / intervalos por debajo del cooldown:
| Variante | Hostilidad | Adaptación |
|---|---|---|
| Base (HEAD) | 21/9, 32/17, 26/10 | 31/25, 28/22, 31/25 |
| Sólo distancia de contacto (int_fixA) | 18/12, 40/23, 37/11 | 36/31, 28/23, 37/30 |
| Sólo cooldown (int_fixB) | 0 intervalos, mínimo 0,983 s | 0 intervalos, mínimo 0,783 s |
| Ambos (int_fixAB) | 0 intervalos | 0 intervalos |
Golpes totales de Hostilidad: base 80/106/98 frente a int_fixA 70/115/107. Con ambos parches: fis_pila a 68,6 px entre infectados; RT-16 29/29, RT-02 4/4, RT-04 16/16.

**13. Reproducción.**

python work/int_patch.py <ruta infected.gd de una copia> A|B|AB; después, en cada copia, godot --headless --fixed-fps 60 --path <copia>/juego-zombies-2d res://Tests/rti_escenarios.tscn -- --caso=manada --n=4 --perfil=hostilidad --patron=circulo --semilla=N

**14. Posible solución (no implementada).**

Aplicar FROST-RT-18 antes que FROST-RT-19 y FROST-RT-23, o en el mismo commit. Añadir a Tests/ una prueba que alterne dentro y fuera del área cada 0,1 s y exija como máximo 1 golpe por cooldown (con 1 fotograma de tolerancia).

**15. Riesgo de regresión.**

Ninguno propio: es una restricción de orden.

**Relación con hallazgos previos.** CMB-01, FIS-01, IA-03

**Revisión cruzada.** La refutación lo predijo como riesgo de regresión en CMB-01, FIS-01 e IA-03, sin medirlo. Yo lo medí en copias parcheadas y queda CONFIRMADO.


### FROST-RT-25

**La Búsqueda no se ancla a donde te perdió: tras llegar al punto merodea desde su propia posición y se aleja de él**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-25 (origen: IA-01) |
| 2. Nombre | La Búsqueda no se ancla a donde te perdió: tras llegar al punto merodea desde su propia posición y se aleja de él |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | _conducta_busqueda / _merodear / _elegir_merodeo |
| 7. Líneas exactas | infected.gd:694-698, 619-635; comentarios 14, 326-333, 694-696 |
| Tipo · Sección · Prioridad | Decisión de diseño discutible · Hallazgo (afecta hoy) · 4 · Baja |

**8. Explicación sencilla.**

Cuando un Hostilidad o un Adaptación te pierde, corre al sitio donde te vio y luego, en vez de rondar por allí, elige cada paseo desde donde está. Según dónde empiece, puede pasar gran parte de la búsqueda lejos de tu escondite. Los comentarios del código dicen que «ronda sin irse», y eso no se cumple. Hay que decidir si es lo que se quiere.

**9. Explicación técnica.**

Tras _ya_en_la_memoria se llama a _merodear(delta, 0.0), que usa _elegir_merodeo(): el anillo de tanteo se centra en global_position, con saltos de wander_radius·0,5 a wander_radius (175-350 px en Hostilidad, 240-480 px en Adaptación) y sin pausa. Es un paseo aleatorio sin ancla en _ultima_posicion_conocida. El blueprint (líneas 358-363) dice a la vez «se queda rondando el sitio de tu error» y que los infectados «vayan derivando por el mapa».

**10. Escenario.**

Te persigue un Hostilidad, rompes la línea de visión y te escondes cerca del punto donde te vio.

**11. Consecuencias.**

Esconderse cerca del punto de pérdida suele ser seguro tras el primer salto. El search_duration largo de Adaptación (20 s) se gasta lejos del escondite. En un mapa del Capítulo 1 más grande, la deriva no la limitarán las paredes de la sala.

**12. Evidencia.**

Re-ejecuté las dos sondas en mi copia:
- ia_audit_deriva (infectado de Spawn1, pegado al muro norte, memoria a 150 px), 8 semillas: Hostilidad 47-84 % del registro fuera de vision_radius, máximo 606-822 px, total 76 %; Adaptación 61-91 %, total 72 %.
- ref --caso=busqueda (suelo abierto), semillas 1-4: Hostilidad 16 %, 61 %, 9 % y 67 %; máximo 219, 421, 217 y 334 px.
test_rt04_rendicion imprime «se rinde a 726 px del punto recordado».

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia>/juego-zombies-2d res://Tests/ia_audit_deriva.tscn ; res://Tests/ref/ref.tscn -- --caso=busqueda --semilla=N

**14. Posible solución (no implementada).**

Decisión del desarrollador:
- (a) Anclar la búsqueda: destinos alrededor de _ultima_posicion_conocida con un radio ≤ vision_radius o un search_radius en el perfil.
- (b) Conservar la deriva y corregir los comentarios de las líneas 14, 331-333 y 694-696 (ver FROST-RT-28).

**15. Riesgo de regresión.**

Anclarla vuelve la búsqueda más peligrosa y mueve el punto donde empieza la calma de RT-04(d). Habría que recalibrar test_rt04_rendicion y test_roce_esquinas (más llegadas y esperas de repath).

**Relación con hallazgos previos.** RT-04 (la calma empieza donde acaba la búsqueda), RT-08 (mismo _elegir_merodeo)

**Revisión cruzada.** Refutación: AJUSTAR a BAJO / decision_discutible, porque la magnitud no le salía igual (9-61 %). Contradicción resuelta: las dos sondas reproducen sus cifras en mi copia. La diferencia es el punto de partida (pegado al muro frente a suelo abierto); el mecanismo es el mismo. Se acepta la reclasificación; la intención de diseño queda para el desarrollador.


### FROST-RT-26

**Spawn1 nace 4 px dentro del muro norte y nadie valida los marcadores de aparición (tampoco los que quedan fuera del mapa)**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-26 (origen: FIS-03, RTI-05 (parte de marcadores)) |
| 2. Nombre | Spawn1 nace 4 px dentro del muro norte y nadie valida los marcadores de aparición (tampoco los que quedan fuera del mapa) |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scenes/World/world.tscn` |
| 6. Función / bloque | InfectedSpawns/Spawn1; world.gd _spawn_infected |
| 7. Líneas exactas | world.tscn:29-30; world.gd:144-182 |
| Tipo · Sección · Prioridad | Mejora de calidad · Hallazgo (afecta hoy) · 4 · Baja |

**8. Explicación sencilla.**

Uno de los tres puntos de aparición hace que el infectado nazca un poco metido en la pared. Hoy la física lo saca sola, pero nada avisa de un marcador mal colocado. Si queda más hundido, el infectado aparece en la sala de al lado. Si queda fuera del mapa, se queda atrapado ahí.

**9. Explicación técnica.**

Spawn1 está en (862,52) y el muro de la fila 0 llega hasta y=32, así que el cuerpo de radio 24 solapa 4 px. move_and_slide lo saca a y≈55,5. Con el centro dentro del muro, intersect_ray (hit_from_inside=false) no ve esa pared durante el primer fotograma de percepción. Si el centro pasa de la mitad del muro, la expulsión lo lleva a la otra sala. Un marcador fuera de los muros arranca igualmente: en cuanto existe malla, map_get_closest_point_owner es válido para cualquier posición. world.gd no comprueba los marcadores.

**10. Escenario.**

Hoy, Spawn1. Mañana, marcadores colocados a ojo en el mapa del Capítulo 1.

**11. Consecuencias.**

Hoy, un salto de 3,5 px; además, el peor caso de RT-08 (ruta 11 veces la recta) sale de esta posición. En el futuro, infectados en la sala equivocada o fuera del mapa, sin aviso.

**12. Evidencia.**

- fis_mapa: «Spawn1 at (862, 52) ... closest on mesh (862, 58) dist 6.0».
- fis_spawn_muro: con y=14 nace en y=−19,1 (pasillo NO); con y=20, el rayo atraviesa la pared.
- RTI --caso=spawnmuro: marcador en (1456, 880) → a los 8 s en (1368, 710), a 82 px de la malla.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia fisica-navegacion>/juego-zombies-2d res://Tests/fis/fis_spawn_muro.tscn ; <copia red-team-indep> res://Tests/rti_escenarios.tscn -- --caso=spawnmuro

**14. Posible solución (no implementada).**

Mover Spawn1 a y ≥ 58, por ejemplo (862, 64). Añadir a world.gd una guardia al nacer que no dependa de la malla asíncrona:
- intersect_shape con un círculo del radio del cuerpo y máscara 1;
- comprobar que la celda del marcador es pisable en Ground/Walls;
- push_warning si falla.

**15. Riesgo de regresión.**

Mover Spawn1 cambia las posiciones de las que dependen las semillas de rt04, roce, alteracion y rt16: re-ejecutarlas.

**Relación con hallazgos previos.** RT-11 (sólo se rompe con datos así), RT-08

**Revisión cruzada.** Refutación: SE_SOSTIENE (BAJO); señaló el solapamiento con la segunda mitad de RTI-05, que aquí se fusiona.


### FROST-RT-27

**Integración RT-16 × búsqueda × temporizador: si mueres en el punto de reaparición y no te mueves, te matan a los ~5 s de reaparecer, y test_rt16 (ventana de 5 s) no lo cubre**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-27 (origen: PLY-06) |
| 2. Nombre | Integración RT-16 × búsqueda × temporizador: si mueres en el punto de reaparición y no te mueves, te matan a los ~5 s de reaparecer, y test_rt16 (ventana de 5 s) no lo cubre |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Tests/test_rt16_respawn.gd` |
| 6. Función / bloque | _medir (VENTANA = 5.0); World._punto_de_reaparicion |
| 7. Líneas exactas | test_rt16_respawn.gd:21, 142-143; world.gd:77-80, 125-126; infected.gd:841-847 |
| Tipo · Sección · Prioridad | Decisión de diseño discutible · Integración (afecta hoy) · 4 · Baja |

**8. Explicación sencilla.**

La protección de 3 s funciona. Pero si te mataron justo donde reapareces, los que te mataron te buscan precisamente ahí. Sin ninguna señal visual de que estás protegido, si te quedas quieto el que tienes encima te golpea en cuanto acaba la protección y vuelves a morir. La prueba oficial sólo mira los 2 s posteriores a la protección en la primera reaparición, y no lo ve.

**9. Explicación técnica.**

Se combinan tres sistemas:
- _punto_de_reaparicion() devuelve siempre PlayerSpawn.
- La memoria de los asesinos apunta al spawn.
- El temporizador «listo» de RT-16 hace que quien ya está encima golpee nada más acabar la protección (infected.gd:841-847).
test_rt16 corta la medición 5 s después de la PRIMERA reaparición.

**10. Escenario.**

Jugador que muere junto a PlayerSpawn y no se mueve durante los 3 s de protección.

**11. Consecuencias.**

Vuelve el bucle de RT-16, más lento (una muerte cada ~5 s) y no infinito. La prueba da verde con menos margen del que aparenta.

**12. Evidencia.**

audit_rt16_ventana (ventana de 60 s, misma semilla), 3 Adaptación con el Player quieto: vida 1, primer daño a los 13,50 s y muerte a 0 px del spawn; vida 2, primer daño a los 3,02 s de reaparecer y muerte a los 4,85 s. RTI (natural): muerte de un Player quieto a 5,4 s de reaparecer con 3 Adaptación. Oficial: 29/29.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia player-ciclo-vida>/juego-zombies-2d res://Tests/audit_rt16_ventana.tscn -- --ventana=60 --solo=0

**14. Posible solución (no implementada).**

Opciones para el desarrollador:
- (1) Añadir a test_rt16 un caso determinista de «segunda muerte en el spawn» con semilla fija.
- (2) Con el respawn inteligente, que _punto_de_reaparicion() descarte puntos con infectados en Persecución o Búsqueda cerca.
- (3) La señal visual de protección, que sigue pendiente.

**15. Riesgo de regresión.**

Ampliar la ventana sin fijar la semilla vuelve la prueba sensible al azar (con --solo=6 hubo 0 muertes).

**Relación con hallazgos previos.** RT-16 (opción b), RT-04(d), RT-02 2-B, memoria «Respawn inteligente futuro»

**Revisión cruzada.** Refutación: SE_SOSTIENE como decision_discutible; no re-reporta RT-16. Lo valioso es el hueco de cobertura de la prueba.

> **Nota del director.** Es una consecuencia de la decisión RT-16 (b), ya aceptada, no un bug. Se informa para que la tengas en cuenta al calibrar.


### FROST-RT-28

**Siguen quedando comentarios y documentos que no dicen la verdad (continuación de RT-17)**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-28 (origen: ARQ-10, IA-11) |
| 2. Nombre | Siguen quedando comentarios y documentos que no dicen la verdad (continuación de RT-17) |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | comentarios y documentación |
| 7. Líneas exactas | infected.gd:38, 104-105, 167, 292-293, 331-333, 677-678, 694-696; infected_profile.gd:77; health_component.gd:138-139; camera_controller.gd:96; virtual_jostick.gd:133-134; world.gd:13-14; AGENT.md §3; dev_log.md:59, 500-501, 709, 848; GDD v2 §09 |
| Tipo · Sección · Prioridad | Mejora de calidad · Hallazgo (afecta hoy) · 4 · Baja |

**8. Explicación sencilla.**

Varios comentarios describen cómo era el código antes. Quien los lea (una persona o un agente) puede decidir con información falsa.

**9. Explicación técnica.**

Lo que ya no es cierto:
- infected.gd:38: «por cada segundo»; es por attack_cooldown y sólo en Alerta o más.
- infected.gd:104-105: «cápsulas»; son círculos.
- infected.gd:167: Rutina «quieto»; merodea.
- infected.gd:292-293: «las tres»; son cuatro conductas.
- infected.gd:677-678: Alerta «se planta allí, inmóvil»; desde 3-B olvida el punto y deambula (l.569-574).
- infected.gd:331-333 y 694-696: «ronda sin irse»; medido en FROST-RT-25.
- infected_profile.gd:77: «tarea 5.2»; ya está aplicada.
- health_component.gd:138-139 y camera_controller.gd:96: describen un respawn con reset() / set_target() que nadie llama.
- virtual_jostick.gd:133-134: get_vector() no tiene llamadores.
- world.gd:13-14: medio cierto (ver FROST-RT-50).
- AGENT.md §3: carpetas inexistentes.
- dev_log:59: la base del joystick estaría en Base_Placeholder.jpeg.
- dev_log:500-501: «perfil» (corregido en la entrada 5.4, l.527-531).
- dev_log:709: cita fb8c2eb, que no está en ninguna rama.
- dev_log:848: tarea ya hecha.
- GDD v2 §09: dice que la cámara sigue al Player por NodePath; lo hace por grupo.

**10. Escenario.**

Un agente o el desarrollador cambian Rutina, el ataque, la búsqueda o las carpetas fiándose de estos textos.

**11. Consecuencias.**

Decisiones tomadas sobre premisas falsas. AGENT.md manda seguir el GDD y AGENT.md por delante de todo.

**12. Evidencia.**

Citas leídas en el ORIGINAL (la refutación verificó una muestra). git cat-file -t fb8c2eb devuelve commit; git branch -a --contains fb8c2eb devuelve vacío.

**13. Reproducción.**

Leer las líneas citadas frente a _conducta_rutina (550-552), _conducta_alerta (556-574), _procesar_ataque (832-852) y _find_target (camera_controller.gd:81-93).

**14. Posible solución (no implementada).**

Corregir los comentarios en un commit de sólo documentación, con su entrada de dev_log en el mismo commit. AGENT.md y el GDD v2 sólo con autorización del desarrollador. Los de la búsqueda dependen de la decisión de FROST-RT-25.

**15. Riesgo de regresión.**

Nulo (sólo texto).

**Relación con hallazgos previos.** RT-17, H-2

**Revisión cruzada.** Refutación: SE_SOSTIENE, con dos matices: world.gd:13-14 es medio cierto (el NodePath existe en main.tscn:15, pero es inútil para el Player) y dev_log:500 está corregido por la 5.4. IA-11 es duplicado y aporta las líneas 677-678, 331-333 y 694-696.


### FROST-RT-29

**test_rt06_respawn_names.gd no ejecuta world.gd y su TEST 2 no puede fallar, pero el dev_log lo cita como regresión**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-29 (origen: ARQ-11) |
| 2. Nombre | test_rt06_respawn_names.gd no ejecuta world.gd y su TEST 2 no puede fallar, pero el dev_log lo cita como regresión |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Tests/test_rt06_respawn_names.gd` |
| 6. Función / bloque | _init (TEST 1-5) |
| 7. Líneas exactas | test_rt06_respawn_names.gd:17-140 (TEST 2: 89-96) |
| Tipo · Sección · Prioridad | Mejora de calidad · Hallazgo (afecta hoy) · 4 · Baja |

**8. Explicación sencilla.**

Esta prueba copia la idea del arreglo dentro de sí misma y comprueba que Godot se porta como se espera. Si mañana se rompe la reaparición de verdad, seguirá en verde.

**9. Explicación técnica.**

Crea Node2D sueltos llamados World y Player y no carga world.gd ni player.tscn (grep sin load ni preload). El TEST 2 suma passed += 1 en las dos ramas del if. Va contra la convención 8 («una prueba tiene que poder fallar»). La cobertura real de RT-06 es test_rt06_integration (29/29).

**10. Escenario.**

Una regresión en World._spawn_player.

**11. Consecuencias.**

Falsa sensación de cobertura («nombres 7/7» en el dev_log).

**12. Evidencia.**

Lectura del archivo. Ejecutada: «7 superadas, 0 fallidas» (ARQ y AND).

**13. Reproducción.**

godot --headless --path <copia>/juego-zombies-2d -s res://Tests/test_rt06_respawn_names.gd

**14. Posible solución (no implementada).**

Retirarla de la lista de regresión o convertirla en documentación de la semántica del motor (borrar o renombrar requiere permiso).

**15. Riesgo de regresión.**

Nulo.

**Relación con hallazgos previos.** RT-06, RT-13 (misma clase)

**Revisión cruzada.** Refutación: SE_SOSTIENE.


### FROST-RT-30

**test_rt10_stretch: con la instrucción headless de su cabecera siempre da 2 FAIL, y su criterio de altura falla en pantallas 4:3**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-30 (origen: AND-07) |
| 2. Nombre | test_rt10_stretch: con la instrucción headless de su cabecera siempre da 2 FAIL, y su criterio de altura falla en pantallas 4:3 |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Tests/test_rt10_stretch.gd` |
| 6. Función / bloque | cabecera y _run_all |
| 7. Líneas exactas | test_rt10_stretch.gd:8-10, 59-71 |
| Tipo · Sección · Prioridad | Mejora de calidad · Hallazgo (afecta hoy) · 4 · Baja |

**8. Explicación sencilla.**

La prueba dice que se ejecute en modo sin ventana, pero así la ventana siempre mide 64×64 y salen 2 fallos aunque el juego esté bien. Además supone pantallas alargadas (16:9 o más); en una tableta 4:3 falla con el joystick perfecto.

**9. Explicación técnica.**

En headless la ventana es de 64×64 y la zona visible de 1280×1280, así que fallan «alto visible = 720» y la proporción. ancho_esperado = 720·w/h sólo vale si w/h ≥ 16/9. support_large y support_xlarge están activados.

**10. Escenario.**

Cualquiera que siga la cabecera, o una validación en tableta.

**11. Consecuencias.**

Una prueba que falla con el código correcto, la misma clase de problema que RT-13.

**12. Evidencia.**

Headless: «ventana=(64, 64) visible=(1280.0, 1280.0) ... 8 PASS, 2 FAIL» (AND y refutación). Ventana real de 1024×749: 8/2 con el joystick en PASS. 1280×720 y 1370×720: 10/10.

**13. Reproducción.**

godot --headless --resolution 2400x1080 --path <copia> res://Tests/test_rt10_stretch.tscn

**14. Posible solución (no implementada).**

Corregir la cabecera (ejecutar sin --headless). El criterio debe depender del aspecto: si w/h ≥ 16/9, alto 720; si no, ancho 1280. O saltarse esas aserciones con un aviso si la ventana es de 64×64.

**15. Riesgo de regresión.**

Ninguno (sólo la prueba).

**Relación con hallazgos previos.** RT-10, RT-13

**Revisión cruzada.** Refutación: SE_SOSTIENE; lo reprodujo siguiendo la cabecera.


### FROST-RT-31

**Higiene de repositorio: H-4 sin decidir, 5 .uid de pruebas sin versionar, .gitignore sin APK ni keystore y placeholders huérfanos en el paquete**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-31 (origen: ARQ-12) |
| 2. Nombre | Higiene de repositorio: H-4 sin decidir, 5 .uid de pruebas sin versionar, .gitignore sin APK ni keystore y placeholders huérfanos en el paquete |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/export_presets.cfg` |
| 6. Función / bloque | configuración de repositorio y exportación |
| 7. Líneas exactas | export_presets.cfg:8-10; .gitignore (raíz y juego-zombies-2d); Scripts/Infected/infected_profile.gd (diff sin commitear) |
| Tipo · Sección · Prioridad | Mejora de calidad · Hallazgo (afecta hoy) · 3 · Media |

**8. Explicación sencilla.**

Quedan cabos sueltos de mantenimiento: un cambio de una línea sin decidir, archivos de identificación de pruebas nuevas sin guardar en git, nada que impida subir por error un APK o la llave de firma, e imágenes que nadie usa dentro del paquete.

**9. Explicación técnica.**

(1) git status: « M infected_profile.gd» (sólo quita la línea en blanco final), aunque la entrega lo da por «Solucionado»; su propia línea 184 dice «incluirlo o descartarlo». (2) Los .gd.uid de test_alteracion_investiga, test_nav_arranque, test_roce_esquinas, test_rt02_ataque_sin_detectar y test_rt16_respawn están sin rastrear; los del lote 1 sí se versionaron. (3) Ningún .gitignore excluye *.apk, *.aab, *.idsig, *.keystore ni *.jks. (4) Base_Placeholder.jpeg y stick_2_placeholder.jpeg no los referencia nadie y entran en el paquete (all_resources). El identificador com.example va en FROST-RT-51.

**10. Escenario.**

El próximo commit, o firmar con una keystore de release dentro de la carpeta.

**11. Consecuencias.**

uids distintos en cada clon y riesgo de publicar la keystore en el repositorio (el GDD v2 lo describe como público).

**12. Evidencia.**

git status del ORIGINAL a 9da7ac6 (lo comprobé al empezar): 5 «??» .uid y « M infected_profile.gd». export-pack: 62 entradas, 0 de Tests/, con los .ctex de los placeholders huérfanos.

**13. Reproducción.**

git status; git ls-files | grep .uid; --export-pack Android sobre una copia y listar el PCK.

**14. Posible solución (no implementada).**

Decidir H-4 y versionar los 5 .uid en el próximo commit que ordene el desarrollador. Añadir los patrones a .gitignore. Borrar o excluir los placeholders huérfanos (con permiso).

**15. Riesgo de regresión.**

Nulo en el juego.

**Relación con hallazgos previos.** H-4, RT-15

**Revisión cruzada.** Refutación: SE_SOSTIENE. El punto del identificador se cuenta una sola vez, en AND-04 (FROST-RT-51).

> **Nota del director.** La línea en blanco de infected_profile.gd es un cambio del propio desarrollador (lo dijo en esta sesión), no un defecto. Sólo falta decidir si entra en el próximo commit que ordene.


### FROST-RT-32

**Los perfiles InfectedProfile no validan sus datos: cooldown ≤ 0 da un golpe por fotograma, NaN apaga el ataque, daño ≤ 0 llena la consola y un decaimiento ≤ 0 rompe la máquina de estados**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-32 (origen: ARQ-06, CMB-02, IA-04, RTI-07) |
| 2. Nombre | Los perfiles InfectedProfile no validan sus datos: cooldown ≤ 0 da un golpe por fotograma, NaN apaga el ataque, daño ≤ 0 llena la consola y un decaimiento ≤ 0 rompe la máquina de estados |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected_profile.gd` |
| 6. Función / bloque | exports del perfil; infected._aplicar_perfil / _procesar_ataque / _evaluar_transiciones / _aplicar_dano_al_objetivo |
| 7. Líneas exactas | infected_profile.gd:19-78; infected.gd:226-247, 286-288, 538, 849-852, 869-878 |
| Tipo · Sección · Prioridad | Riesgo potencial · Riesgo futuro (futuro) · 3 · Media |

**8. Explicación sencilla.**

La ficha de cada fase son números editables y nada comprueba que tengan sentido:
- Espera entre golpes de 0: el infectado golpea 60 veces por segundo.
- Un valor imposible (NaN): golpea una vez y nunca más.
- Daño 0: llena la consola de avisos.
- Decaimiento 0: se queda clavado alternando estados.
- Decaimiento negativo: persigue a la nada hacia la esquina (0,0).
Hoy ningún perfil tiene esos valores.

**9. Explicación técnica.**

_aplicar_perfil copia los valores sin comprobarlos; sólo vision_angle y max_estado tienen rango.
- attack_cooldown ≤ 0: el temporizador queda ≤ 0 y golpea cada fotograma.
- NaN: `NaN <= 0` es falso y no vuelve a golpear.
- damage_amount ≤ 0: take_damage lo rechaza con push_warning en cada cooldown (falta la guarda de RT-14).
- agitacion_decaimiento = 0 tras una detección: PERSECUCION y BUSQUEDA se alternan cada fotograma por la cláusula «agitacion >= 1.0» de la l.538, que es código muerto con decaimiento > 0.
- Decaimiento < 0: la agitación sube sola y persigue con _ultima_posicion_conocida = (0,0).
- DISTANCIA_PUNTO_RUTA = 8 px se razonó con speed/60 de Adaptación: un perfil a más de 480 px/s la invalidaría sin aviso.

**10. Escenario.**

Calibración de la 5.5, perfiles por capítulo o fases nuevas editadas en el inspector.

**11. Consecuencias.**

Muertes instantáneas, infectados que no se calman o persiguen a la nada, y spam de consola. Parecen fallos de la IA cuando el fallo está en los datos (convención 7).

**12. Evidencia.**

- ARQ: cooldown 0 → 60 golpes en 60 fotogramas.
- CMB: cooldown 0/−1 → 59 golpes/s; NaN → 1 golpe y timer=nan; daño 0 → warning por cooldown.
- IA: decaimiento 0 → 1801 cambios de estado en 30 s, atascado a 3 px del punto; −0,05 → PERSECUCION sin jugador, 602 fotogramas con destino (0,0); cooldown 0 → muerte en el fotograma 4.
- RTI: decaimiento −0,5 → 242 cambios en 6 s.
Los tres .tres actuales son válidos: cooldown 1,5/1,0/0,8, daño 10/20/30, decaimiento 0,25/0,08/0,03.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia> res://Tests/ia_audit_extremos.tscn ; res://Tests/cmb_perfil_invalido.tscn ; res://Tests/rti_escenarios.tscn -- --caso=cero --campo=attack_cooldown --valor=0

**14. Posible solución (no implementada).**

- @export_range con mínimos en InfectedProfile: attack_cooldown ≥ 0,05; damage_amount ≥ 0; agitacion_decaimiento > 0; velocidades, radios y search_duration ≥ 0.
- Saneado con push_warning en _aplicar_perfil, porque @export_range no limita las asignaciones por código; mismo patrón que HealthComponent.
- No atacar si damage_amount ≤ 0 (guarda de RT-14).
- Valorar quitar «or agitacion >= 1.0» de la l.538, documentando que un futuro estímulo de ruido no podrá usarla.

**15. Riesgo de regresión.**

Muy bajo si los mínimos no excluyen los valores actuales (Alteración: cooldown 1,5, decaimiento 0,25).

**Relación con hallazgos previos.** RT-14 (guarda no aplicada), RT-01 / RA-01 / RA-04 (blindaje equivalente en la salud)

**Revisión cruzada.** Refutación: SE_SOSTIENE como canónico; CMB-02, IA-04 y RTI-07 son duplicados y se han fusionado sus casos (NaN, l.538, decaimiento negativo). IA-04 (decaimiento 0 oscila) y RTI-07 (decaimiento 0 se queda en Rutina) no se contradicen: uno parte de una detección previa y el otro no.


### FROST-RT-33

**El techo de conducta max_estado = 0 («sólo Rutina») no se respeta: pasa a Alerta y golpea**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-33 (origen: IA-05, RTI-04) |
| 2. Nombre | El techo de conducta max_estado = 0 («sólo Rutina») no se respeta: pasa a Alerta y golpea |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | cambiar_estado / _evaluar_transiciones / _aplicar_perfil |
| 7. Líneas exactas | infected.gd:312-318, 524-528, 245-247, 865-866; infected_profile.gd:73-78 |
| Tipo · Sección · Prioridad | Bug real · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

El inspector deja poner el techo de conducta a 0 («nunca pasa de Rutina»), pero el código no lo cumple: al verte el infectado se pone en Alerta, camina hacia ti y te golpea, porque en Alerta se golpea.

**9. Explicación técnica.**

cambiar_estado() sólo degrada PERSECUCION y BUSQUEDA, nunca ALERTA. En RUTINA, _evaluar_transiciones pide ALERTA aunque max_estado sea 0. _aplicar_perfil en caliente tampoco degrada ALERTA. _puede_golpear sólo excluye RUTINA (2-B).

**10. Escenario.**

Un diseñador crea una fase «durmiente» o decorativa con max_estado = 0.

**11. Consecuencias.**

Un infectado que debería ser inofensivo reacciona y hace daño.

**12. Evidencia.**

IA: Hostilidad con max_estado=0 y el Player a 40 px, 3,02 s en ALERTA y salud 100 → 20. RTI: 181/181 fotogramas en ALERTA, salud 40. Refutación: 180/180 y salud 40.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia> res://Tests/ref/ref.tscn -- --caso=techo0

**14. Posible solución (no implementada).**

Si 0 es un caso de uso: en cambiar_estado, ALERTA → RUTINA cuando max_estado < ALERTA (y lo mismo en _aplicar_perfil). Si no lo es: export_range(1, 2) y corregir el comentario «0 = RUTINA».

**15. Riesgo de regresión.**

Nulo para los perfiles actuales (1 y 2). Desde RUTINA, la llamada se convierte en nuevo == _estado y retorna, sin bucle.

**Relación con hallazgos previos.** Tarea 5.2; RT-02 2-B

**Revisión cruzada.** Refutación: SE_SOSTIENE y lo reprodujo; RTI-04 es duplicado.


### FROST-RT-34

**Integración escena × NavigationServer: FIX-NAV-01 se salta al recargar la escena y el primer merodeo vuelve a ser (0,0); hoy lo salva una coincidencia en _llego_a**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-34 (origen: FIS-02) |
| 2. Nombre | Integración escena × NavigationServer: FIX-NAV-01 se salta al recargar la escena y el primer merodeo vuelve a ser (0,0); hoy lo salva una coincidencia en _llego_a |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | _try_start_navigation / _elegir_merodeo / _llego_a |
| 7. Líneas exactas | infected.gd:765-789, 619-635, 643-644 |
| Tipo · Sección · Prioridad | Riesgo potencial · Integración (futuro) · 4 · Baja |

**8. Explicación sencilla.**

El arreglo de arranque espera a que el mapa de navegación tenga suelo. Al reiniciar el nivel, el mapa conserva un instante el suelo del nivel anterior, el arreglo se lo cree y los infectados arrancan antes de tiempo, con la esquina (0,0) como primer destino. Hoy no se mueven hacia allí por pura casualidad, y el juego todavía no reinicia escenas.

**9. Explicación técnica.**

Tras reload_current_scene, la iteración del mapa sigue conteniendo la región vieja: map_get_iteration_id != 0 y map_get_closest_point_owner devuelve un RID válido de esa región. Después hay una iteración vacía y _elegir_merodeo recibe (0,0). No se recorre sólo porque _llego_a(Vector2.ZERO) da true: el target_position por defecto del agente es (0,0) e is_navigation_finished() es true antes de entregar ruta. Esto toca también al horneado asíncrono (FROST-RT-38) y a la guardia sin malla (FROST-RT-40).

**10. Escenario.**

Game over o reinicio con reload_current_scene o change_scene_to_packed. Pruebas que instancian main.tscn seguidas con menos ticks de física.

**11. Consecuencias.**

Hoy, el primer merodeo se desperdicia. Si cambia _llego_a o el punto inválido deja de ser exactamente (0,0), vuelve el fallo original de ir a la esquina.

**12. Evidencia.**

Re-ejecutado por mí (fis_reload.tscn -- --cargas=3, copia integracion): «carga 1: arr pf5, destinos válidos»; «carga 2: [Infected arr pf1 destino (0.0, 0.0) ... MAL] ×3»; «carga 3: ídem»; «6 de 9 primeros destinos malos». FIS: 12/15 a 60, 90 y 120 fps; fis_owner_root muestra que la región nueva sólo coincide desde pf3-pf4; fis_reload2: 0 px recorridos hacia (0,0).

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia>/juego-zombies-2d res://Tests/fis/fis_reload.tscn -- --cargas=3

**14. Posible solución (no implementada).**

- En _try_start_navigation, exigir que el dueño del punto más cercano sea la región del propio World (RID de World/Navigation pasado por World), con una reserva si no hay Navigation (ver FROST-RT-40).
- En _elegir_merodeo, descartar el tanteo si su dueño no es válido.
- Que _llego_a exija _ruta_entregada.

**15. Riesgo de regresión.**

Bajo. Sin reserva, un mundo sin Navigation se quedaría esperando para siempre (FROST-RT-40). Re-ejecutar test_nav_arranque 13/13.

**Relación con hallazgos previos.** FIX-NAV-01

**Revisión cruzada.** Refutación: SE_SOSTIENE con ALTA_CONFIANZA, sin reproducirlo. Lo reproduje en mi copia, así que pasa a CONFIRMADO. RTI dio FIX-NAV-01 por resuelto sin probar recargas.

> **Nota del director.** Lo corroboré por accidente: mi sonda volvía a cargar main.tscn y, con _navigation_started ya en true en los tres infectados, el mapa aún no respondía a map_get_closest_point. Tuve que esperar 10 fotogramas.


### FROST-RT-35

**Dos ventanas en las que la reaparición se pierde y el Player queda muerto para siempre (World fuera del árbol; muerte síncrona durante add_child)**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-35 (origen: PLY-02) |
| 2. Nombre | Dos ventanas en las que la reaparición se pierde y el Player queda muerto para siempre (World fuera del árbol; muerte síncrona durante add_child) |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/World/world.gd` |
| 6. Función / bloque | _spawn_player / _on_player_died |
| 7. Líneas exactas | world.gd:85-128, 135-141 |
| Tipo · Sección · Prioridad | Riesgo potencial · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

Hay dos situaciones raras en las que mueres y no vuelves a aparecer: si el mundo está apartado del juego justo al reaparecer (un menú o una transición), o si el nuevo jugador muere en el mismo instante en que se crea. Hoy ningún código provoca ninguna de las dos.

**9. Explicación técnica.**

(1) Si World no está en el árbol cuando corre el diferido, _spawn_player pone _respawn_pending = false y retorna (86-88) sin reprogramar; al volver, _ready no se repite. (2) La guardia se baja en la l.128, después de add_child (115) y de proteger (126), así que una muerte síncrona dentro de add_child se descarta en 137-138, y proteger() se aplica después a un muerto. Recargar o cambiar de escena NO entra aquí (probado limpio).

**10. Escenario.**

(1) Un futuro sistema de pausa o transición que haga remove_child(World) en el fotograma de la muerte. (2) Daño en el _ready del Player (trampa al aparecer, salud inicial 0).

**11. Consecuencias.**

La partida queda bloqueada sin ningún error: el Player muerto, sin física ni grupo, y la cámara sin objetivo.

**12. Evidencia.**

audit_ply_ciclo T4: «es el muerto=true, vivo=false, en grupo=0, pending=false». T12: «muerto=true protegido=true pending=false». Controles limpios con reload, change y queue_free de main.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia player-ciclo-vida>/juego-zombies-2d res://Tests/audit_ply_ciclo.tscn (bloques T4 y T12; el disparo de T12 es artificial)

**14. Posible solución (no implementada).**

(1) Mantener _respawn_pending y reprogramar con tree_entered.connect(_spawn_player.bind(true), CONNECT_ONE_SHOT). (2) Bajar la guardia antes de add_child, y que proteger() no haga nada si el Player está muerto.

**15. Riesgo de regresión.**

Con (2), un spawn que mata siempre crearía una instancia por fotograma sin fin: añadir un tope o un aviso tras N reapariciones seguidas. Re-ejecutar test_rt06_integration 29/29.

**Relación con hallazgos previos.** RT-06 (guardia), RT-16

**Revisión cruzada.** Refutación: SE_SOSTIENE y añade el riesgo de bucle de la solución (2), que se incorpora.


### FROST-RT-36

**El checkpoint activo puede perderse en silencio: World._ready lo sobrescribe y la vuelta a PlayerSpawn no avisa**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-36 (origen: PLY-01) |
| 2. Nombre | El checkpoint activo puede perderse en silencio: World._ready lo sobrescribe y la vuelta a PlayerSpawn no avisa |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/World/world.gd` |
| 6. Función / bloque | _ready / activar_checkpoint / _punto_de_reaparicion |
| 7. Líneas exactas | world.gd:58-60, 67-71, 77-80 |
| Tipo · Sección · Prioridad | Riesgo potencial · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

La puerta para los checkpoints tiene tres trampas:
- Un checkpoint que se registra solo al cargar queda borrado por el mundo al prepararse.
- Si el checkpoint desaparece del mapa, reapareces al principio sin aviso.
- Si le pasas uno ya destruido, el error salta fuera de la función.

**9. Explicación técnica.**

(a) world.gd:59 asigna _checkpoint_activo = _player_spawn sin condición, y los _ready de los hijos corren antes que el del padre. (b) _punto_de_reaparicion (77-80) cae a PlayerSpawn sin push_warning (convención 7). (c) El parámetro tipado Marker2D rechaza un objeto liberado en el llamador, así que la guardia de la l.68 es inalcanzable para ese caso.

**10. Escenario.**

Checkpoints del Capítulo 1 o respawn inteligente.

**11. Consecuencias.**

Reapareces al principio de la etapa sin aviso, justo lo que el respawn inteligente quería evitar.

**12. Evidencia.**

audit_ply_ciclo T8: «_checkpoint_activo tras _ready = PlayerSpawn; reaparece en (78, 701)». T7: checkpoint fuera del árbol, 0 avisos. audit_ply_extra: SCRIPT ERROR en el llamador.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia player-ciclo-vida>/juego-zombies-2d res://Tests/audit_ply_ciclo.tscn (bloques T7 y T8)

**14. Posible solución (no implementada).**

(a) Quitar la l.59 o condicionarla (if _checkpoint_activo == null). (b) push_warning en _punto_de_reaparicion cuando el checkpoint no es válido. (c) Documentarlo o tipar el parámetro como Object.

**15. Riesgo de regresión.**

Muy bajo; _punto_de_reaparicion ya hace de respaldo. Re-ejecutar test_rt16 y test_rt06.

**Relación con hallazgos previos.** RT-16, memoria «Respawn inteligente futuro»

**Revisión cruzada.** Refutación: SE_SOSTIENE, con un matiz: (a) sólo afecta a marcadores que se registran en su propio _ready; un gestor que llame después de add_child(main) no se ve afectado.


### FROST-RT-37

**La base del joystick carga su textura desde la caché .godot/imported del jpeg del infectado: dependencia oculta que se rompe al cambiar el arte**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-37 (origen: ARQ-02, AND-02) |
| 2. Nombre | La base del joystick carga su textura desde la caché .godot/imported del jpeg del infectado: dependencia oculta que se rompe al cambiar el arte |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scenes/UI/virtual_jostick.tscn` |
| 6. Función / bloque | sub_resource CompressedTexture2D_ya5wu (nodo Base) |
| 7. Líneas exactas | virtual_jostick.tscn:6-7, 30 |
| Tipo · Sección · Prioridad | Riesgo potencial · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

El círculo de la base del joystick no apunta a una imagen del proyecto, sino a una copia interna que Godot genera a partir de la imagen del infectado. El día que se cambie o se borre ese dibujo, la base se vuelve invisible y ni el editor ni nadie avisa. El control sigue respondiendo, pero no se ve dónde tocar.

**9. Explicación técnica.**

Hay un sub_resource con load_path = res://.godot/imported/circulo_negro_base_placeholder.jpeg-2156bb...ctex en lugar de un ext_resource con uid. El nombre lleva el md5 de la ruta de origen. ResourceLoader.get_dependencies no lista el jpeg. Sólo se exporta porque infected.tscn lo referencia. El área táctil no depende de la textura (expand_mode=1 y anclas a rect completo).

**10. Escenario.**

Llega el sprite del infectado y se borra, mueve o renombra circulo_negro_base_placeholder.jpeg.

**11. Consecuencias.**

Base de 0×0, con «ERROR: Unable to open file ...ctex» en consola.

**12. Evidencia.**

ARQ: con el jpeg borrado y reimportado, «Base.texture size=(0.0, 0.0)» y el ERROR; deps = [virtual_jostick.gd, circulo_stick_placeholder.jpeg]. AND: simulación del renombrado, mismo resultado; size de 360×360 en la copia sin tocar.

**13. Reproducción.**

Ver ARQ-02 / AND-02: copia sin .godot, cambiar la textura de infected.tscn, borrar el jpeg, ejecutar --import y luego Tests/arq_tex.tscn.

**14. Posible solución (no implementada).**

En el editor, reasignar la textura de Base arrastrando un archivo propio (ext_resource con uid) y comprobarlo con get_dependencies. Corregir la línea 59 del dev_log.

**15. Riesgo de regresión.**

Mínimo: conservar expand_mode=1 y stretch_mode=5. Re-ejecutar test_rt10 y test_rt09.

**Relación con hallazgos previos.** RT-15 (contenido del paquete)

**Revisión cruzada.** Refutación: AJUSTAR de MEDIO a BAJO, porque el área táctil no depende de la textura. Aceptado. AND-02 es duplicado (aporta el md5).


### FROST-RT-38

**La malla de navegación se hornea de forma síncrona en _ready y su coste crece con el número de polígonos: segundos en mapas de salas de 150-256 celdas**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-38 (origen: ARQ-03, FIS-05, AND-06) |
| 2. Nombre | La malla de navegación se hornea de forma síncrona en _ready y su coste crece con el número de polígonos: segundos en mapas de salas de 150-256 celdas |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/World/navigation_baker.gd` |
| 6. Función / bloque | _ready / _hornear |
| 7. Líneas exactas | navigation_baker.gd:33-49, 55-73 |
| Tipo · Sección · Prioridad | Riesgo potencial · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

Al cargar el nivel, el juego calcula por dónde caminan los infectados y se queda esperando a que termine. Hoy tarda 4 ms; en un mapa grande de muchas salas, varios segundos en PC y más en el teléfono.

**9. Explicación técnica.**

bake_from_source_geometry_data síncrono en el hilo principal. El coste lo marca la partición de la malla resultante (número de polígonos), no el número de obstrucciones: fusionarlas no ayuda.

**10. Escenario.**

Mapa del Capítulo 1 con muchas salas, puertas y mobiliario en una sola escena.

**11. Consecuencias.**

Congelación al cargar; en Android, con más de ~5 s, un posible ANR. No afecta al juego en marcha.

**12. Evidencia.**

- ARQ (salas de 12×12): 42×31 → 3,5-4,3 ms; 128² → 206 ms; 192² → 1825 ms; 256² → 9852 ms; fusionadas por filas → 9894 ms.
- FIS: 200×200 → 2,2-10,6 s; pilares aleatorios 150² → 11,1 s.
- AND (mapa real en mosaico, pocas salas): 336×248 → 326 ms.
- Refutación: 128² → 183,7 frente a 172,5 ms fusionado (788 polígonos en ambos).
Todo en PC; sin dato de teléfono.

**13. Reproducción.**

godot --headless --path <copia> res://Tests/arq_bake.tscn ; res://Tests/fis/fis_horneado2.tscn

**14. Posible solución (no implementada).**

Medir en el teléfono con el mapa real antes de decidir. Opciones: horneado asíncrono (FIX-NAV-01 ya lo tolera), prehorneado en el editor o una región por sector. NO fusionar obstrucciones (refutado).

**15. Riesgo de regresión.**

El asíncrono retrasa el arranque. Varias regiones o recargas vuelven relevante FROST-RT-34.

**Relación con hallazgos previos.** FIX-NAV-01, L-1

**Revisión cruzada.** Refutación: AJUSTAR de MEDIO a BAJO (sólo en la carga y con un mapa que no existe). Refutó la opción barata de FIS-05. Las cifras bajas de AND-06 no lo contradicen: el coste depende de los polígonos, no del área. Pasa a MEDIO si el mapa del Capítulo 1 supera ~150×150 celdas densas.


### FROST-RT-39

**La separación O(N²) domina el coste por infectado a partir de ~20 (medido en PC); el dibujo del cono duplica el coste si se activa para medir**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-39 (origen: IA-08, AND-03, RTI-09) |
| 2. Nombre | La separación O(N²) domina el coste por infectado a partir de ~20 (medido en PC); el dibujo del cono duplica el coste si se activa para medir |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | _separation / _jugador / _physics_process (queue_redraw) |
| 7. Líneas exactas | infected.gd:807-827, 432-447, 307-308, 735-762 |
| Tipo · Sección · Prioridad | Riesgo potencial · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

Para no amontonarse, cada infectado revisa a todos los demás en cada fotograma, así que el trabajo crece con el cuadrado de su número. Con 20 aún va holgado en PC, pero el teléfono es más lento. Si para calibrar se enciende el dibujo del cono, la medida sale inflada.

**9. Explicación técnica.**

Por fotograma, cada infectado hace 2 get_nodes_in_group y N−1 iteraciones de separación. Los rayos son baratos (0-0,4 de media). La separación pesa ~45 % del coste con 20 infectados, ~56-68 % con 40-50 y ~74-80 % con 80-100. Con mostrar_vision=true, queue_redraw cada tick suma +1,66 ms con 20.

**10. Escenario.**

Oleadas de 15-20 infectados (blueprint/GDD) o mapas con muchos.

**11. Consecuencias.**

El término cuadrático será lo primero que agote el presupuesto de 16,6 ms en un móvil de gama baja.

**12. Evidencia.**

N=20 en PC headless: 1,38-1,9 ms (IA), 1,60 ms con p95 2,03 (AND), 1,337 ms (RTI), 1,371 ms (ARQ). Sin separación: 0,76-0,88 ms. N=80: 13,07 ms. Cono con N=20: 3,26 ms.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia> res://Tests/ia_audit_rendimiento.tscn [-- --contar | -- --sin-separacion] ; res://Tests/and/test_and_perf.tscn -- --n=20 [--vision=1]

**14. Posible solución (no implementada).**

No optimizar sin medir en el teléfono, con mostrar_vision=false y anotando si la build es debug o release. Si hace falta: una lista de vecinos compartida por fotograma o una rejilla espacial. Optimizar después de FROST-RT-19, que cambia el papel de la separación.

**15. Riesgo de regresión.**

Separar con menos frecuencia deja solapes breves (revisar test_roce_esquinas).

**Relación con hallazgos previos.** L-1, RT-17 (cono por decisión 1-A)

**Revisión cruzada.** Refutación: AJUSTAR de MEDIO a BAJO: tres mediciones coinciden (~10 % del presupuesto en PC) y no hay datos del teléfono. Aceptado.


### FROST-RT-40

**Sin malla de navegación, toda la IA queda inerte para siempre y sin ningún aviso, aunque world.gd llama «opcional» al nodo Navigation**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-40 (origen: RTI-05) |
| 2. Nombre | Sin malla de navegación, toda la IA queda inerte para siempre y sin ningún aviso, aunque world.gd llama «opcional» al nodo Navigation |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | _try_start_navigation / _physics_process; world.gd _comprobar_holgura |
| 7. Líneas exactas | infected.gd:279-284, 765-789; world.gd:44-46, 231-233 |
| Tipo · Sección · Prioridad | Riesgo potencial · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

La IA de los infectados (ver, perseguir, pasear) espera a que haya malla de navegación. Si un mapa no la tiene o falla el horneado, los infectados se quedan como estatuas ciegas y nadie avisa.

**9. Explicación técnica.**

_try_start_navigation no distingue «la malla aún no ha entrado» de «no hay malla» y espera indefinidamente. _physics_process sale antes de percibir. _comprobar_holgura retorna en silencio sin Navigation. El comentario de world.gd:44-46 dice que un mundo sin ese nodo «sigue funcionando».

**10. Escenario.**

Mapa del Capítulo 1 sin nodo Navigation o con el horneado fallido.

**11. Consecuencias.**

Un nivel sin amenaza y sin error visible (convención 7).

**12. Evidencia.**

RTI --caso=sinnav: 3 infectados, 0 con la navegación arrancada, 903/903 fotogramas en RUTINA, 0 golpes y ningún WARNING ni ERROR.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia red-team-indep>/juego-zombies-2d res://Tests/rti_escenarios.tscn -- --caso=sinnav

**14. Posible solución (no implementada).**

Vigilante por tiempo (~2 s de física): push_warning una vez con el motivo (map_get_regions vacío). En world.gd, avisar si _navigation es null y corregir el comentario.

**15. Riesgo de regresión.**

Que avise una sola vez y no salte en pruebas que arrancan despacio; comprobar test_nav_arranque.

**Relación con hallazgos previos.** FIX-NAV-01, convención 7

**Revisión cruzada.** Refutación: SE_SOSTIENE. La parte de los marcadores fuera del mapa se fusiona en FROST-RT-26.


### FROST-RT-41

**Si search_duration ≥ 1/agitacion_decaimiento desaparece en silencio la fase visible de calma (RT-04 d)**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-41 (origen: IA-06) |
| 2. Nombre | Si search_duration ≥ 1/agitacion_decaimiento desaparece en silencio la fase visible de calma (RT-04 d) |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | _conducta_busqueda / _evaluar_transiciones |
| 7. Líneas exactas | infected.gd:674-682, 286-288, 527-533; infected_profile.gd:57-61 |
| Tipo · Sección · Prioridad | Riesgo potencial · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

La fase en la que se ve al infectado calmarse dura lo que le queda de agitación al rendirse. Si alguien alarga la búsqueda hasta agotarla, pasa de buscar a pasear tranquilo de golpe, «como si nada», justo lo que el desarrollador descartó.

**9. Explicación técnica.**

Calma = 1/decaimiento − search_duration: 4,5 s en Hostilidad y 13,3 s en Adaptación. Son dos campos del mismo perfil y nada los ata.

**10. Escenario.**

Calibración de la 5.5: subir el search_duration sin tocar el decaimiento.

**11. Consecuencias.**

Se pierde sin aviso la transición visible de RT-04(d).

**12. Evidencia.**

ia_audit_calma: actual → ALERTA 4,48 s; Hostilidad con 13 s y Adaptación con 34 s → agitación 0,00 al rendirse y 0 s en ALERTA.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia ia-infectados>/juego-zombies-2d res://Tests/ia_audit_calma.tscn

**14. Posible solución (no implementada).**

push_warning en _aplicar_perfil si search_duration ≥ 1/agitacion_decaimiento, o una calma mínima propia (agitacion = maxf(agitacion, calma_minima) al rendirse).

**15. Riesgo de regresión.**

Un aviso, nulo. Una calma propia exige revisar test_rt04.

**Relación con hallazgos previos.** RT-04, memoria «Transiciones de conducta visibles»

**Revisión cruzada.** Refutación: SE_SOSTIENE (cuentas verificadas).


### FROST-RT-42

**Que quedarse quieto no te salve a quemarropa depende de un margen de 4 px entre un export del infectado y un dato del perfil**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-42 (origen: IA-07) |
| 2. Nombre | Que quedarse quieto no te salve a quemarropa depende de un margen de 4 px entre un export del infectado y un dato del perfil |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | _ready (target_desired_distance) / _percibir |
| 7. Líneas exactas | infected.gd:106, 268, 406-411 |
| Tipo · Sección · Prioridad | Riesgo potencial · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

Si te paras en seco durante una persecución, el infectado se detiene a 60 px del sitio donde te vio, y Hostilidad te ve a quemarropa hasta 64 px. Son sólo 4 px de margen. Si alguien sube un poco la separación entre infectados, quedarse quieto pasa a salvarte de Hostilidad sin que nadie lo haya decidido.

**9. Explicación técnica.**

La Búsqueda se para en target_desired_distance = separation_radius·1,25 = 60 px (export del infectado), y la regla de sigilo usa close_radius del perfil (48, 64 o 80). Si llegada ≥ close_radius, la Búsqueda nunca vuelve a detectar a un Player quieto.

**10. Escenario.**

Subir separation_radius (p. ej. a 56) o bajar el close_radius de Hostilidad.

**11. Consecuencias.**

Cambia en silencio una regla central del sigilo.

**12. Evidencia.**

ia_audit_quieto: con llegada 60, Hostilidad golpea a 0,90 s; con 70, se para a 67 px y no golpea nunca; con 85, Adaptación a 77 px y te pierde.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia ia-infectados>/juego-zombies-2d res://Tests/ia_audit_quieto.tscn

**14. Posible solución (no implementada).**

Un aviso al nacer si target_desired_distance ≥ close_radius en un perfil con max_estado 2, o desacoplar la llegada de la Búsqueda de la separación.

**15. Riesgo de regresión.**

Desacoplarla toca el antirebote de la convención 4 (llegada > separación).

**Relación con hallazgos previos.** Tarea 3.3 (sigilo)

**Revisión cruzada.** Refutación: SE_SOSTIENE.


### FROST-RT-43

**La protección al reaparecer vive en dos relojes independientes (Player y HealthComponent), y reset() no puede «revivir» al Player**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-43 (origen: ARQ-08, PLY-03, CMB-04, RTI-06) |
| 2. Nombre | La protección al reaparecer vive en dos relojes independientes (Player y HealthComponent), y reset() no puede «revivir» al Player |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Player/player.gd` |
| 6. Función / bloque | proteger / is_protected / _on_died; HealthComponent.grant_invulnerability / reset |
| 7. Líneas exactas | player.gd:21, 37-39, 77-87, 91-101; health_component.gd:70-75, 110-120, 138-147; infected.gd:836-839 |
| Tipo · Sección · Prioridad | Mejora de calidad · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

«Estar protegido» se cuenta en dos relojes: uno decide si los infectados te ven y otro si recibes daño. Hoy van a la par, pero si se congela al jugador (una cinemática), se reinicia su salud o se protege a un jugador ya muerto, uno dice «protegido» y el otro no. Además, la función de salud pensada «para el respawn» no devuelve al jugador al juego.

**9. Explicación técnica.**

Player._proteccion_restante y HealthComponent._invulnerability_timer se descuentan en _physics_process distintos (convención 6). Casos:
- reset() apaga sólo uno.
- set_physics_process(false) congela sólo el del Player.
- proteger() sobre un muerto deja un «muerto protegido».
- _on_died no tiene operación inversa (grupo, física).
- Un Player revivido fuera del grupo hace que _procesar_ataque descarte el objetivo, y no se le golpea hasta salir y volver a entrar.
Hoy reset() sólo se usa en pruebas y la reaparición crea una instancia nueva.

**10. Escenario.**

Checkpoints o revivir reutilizando el Player con reset(), y cinemáticas que congelen al Player.

**11. Consecuencias.**

Un Player invisible para los infectados pero vulnerable a otras fuentes, o protegido para siempre. Si se revive con reset(), queda fuera del grupo: la cámara lo pierde y no se mueve.

**12. Evidencia.**

ARQ: «tras hc.reset(): is_protected=true hc.is_invulnerable=false». PLY T9: congelado 5 s, is_protected=true e invulnerable=false; T10: muerto y protegido. RTI: tras reset(), receive_damage(10) deja la salud en 90 mientras los infectados lo ignoran. CMB: los dos relojes caducan en el mismo fotograma (181) en el uso actual.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia> res://Tests/rti_escenarios.tscn -- --caso=desfase ; res://Tests/audit_ply_ciclo.tscn (T9 y T10)

**14. Posible solución (no implementada).**

Una sola fuente de verdad: una protección concedida en HealthComponent, separada de los i-frames por golpe, de la que is_protected() derive. Como mínimo: proteger() no actúa si está muerto, y el comentario de reset() se corrige. Si se quiere revivir, Player.revivir() = reset + add_to_group + set_physics_process(true) + proteger.

**15. Riesgo de regresión.**

RA-02 exige que reset() limpie la invulnerabilidad por golpe: separar las dos para que el hardening siga en 31/31. Re-ejecutar test_rt16 (contacto a 3,02 s).

**Relación con hallazgos previos.** RT-16, RA-02, memoria «Respawn inteligente futuro»

**Revisión cruzada.** Refutación: SE_SOSTIENE como canónico; se fusionan los casos de PLY-03 (congelado, muerto protegido) y CMB-04 (objetivo descartado fuera del grupo).


### FROST-RT-44

**take_damage emite health_changed antes de fijar _invulnerable y _dead: un oyente que vuelva a dañar provoca un died doble**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-44 (origen: CMB-03) |
| 2. Nombre | take_damage emite health_changed antes de fijar _invulnerable y _dead: un oyente que vuelva a dañar provoca un died doble |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Player/health_component.gd` |
| 6. Función / bloque | take_damage |
| 7. Líneas exactas | health_component.gd:92-101 |
| Tipo · Sección · Prioridad | Riesgo potencial · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

Al recibir un golpe, la salud avisa de que cambió antes de apuntarse que está muerta o protegida. Hoy nadie escucha ese aviso. El día que la barra de vida o un sangrado reaccionen haciendo más daño, el jugador podría «morir dos veces».

**9. Explicación técnica.**

El orden es clampf → health_changed.emit (93) → invulnerabilidad (95-97) → _dead = true + died.emit (99-101). Una llamada desde un oyente llega con _dead=false y, si mata, la llamada exterior vuelve a emitir died. Hoy ningún script de producción conecta health_changed.

**10. Escenario.**

Futuro HUD, estados (frío, sangrado) o trampas conectados a health_changed.

**11. Consecuencias.**

died y player_died duplicados. World tiene la guarda, pero otros oyentes (sonido, contador) no. También se saltan los i-frames.

**12. Evidencia.**

cmb_health_edge (-s): «[1] died emitida 2 veces»; «[2] golpes aplicados=2»; el control desde died sí se rechaza.

**13. Reproducción.**

godot --headless --path <copia health-combate>/juego-zombies-2d -s res://Tests/cmb_health_edge.gd

**14. Posible solución (no implementada).**

Fijar todo el estado antes de emitir: calcular, fijar _dead si murió, activar la invulnerabilidad y después emitir health_changed y, si murió, died.

**15. Riesgo de regresión.**

Muy bajo; el hardening debe seguir en 31/31.

**Relación con hallazgos previos.** RT-01

**Revisión cruzada.** Refutación: SE_SOSTIENE.


### FROST-RT-45

**respawn_protection_seconds no se valida igual en World y en Player: INF anula la protección y NaN o negativos la apagan sin avisar**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-45 (origen: PLY-04) |
| 2. Nombre | respawn_protection_seconds no se valida igual en World y en Player: INF anula la protección y NaN o negativos la apagan sin avisar |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/World/world.gd` |
| 6. Función / bloque | _spawn_player |
| 7. Líneas exactas | world.gd:34, 125-126; player.gd:77-82 |
| Tipo · Sección · Prioridad | Mejora de calidad · Riesgo futuro (futuro) · 5 · Opcional |

**8. Explicación sencilla.**

Por código se pueden poner valores raros. «Infinito» deja al jugador SIN protección (lo contrario de lo pedido), y un número inválido o negativo la apaga sin decir nada.

**9. Explicación técnica.**

World filtra con > 0.0: NaN y los negativos no pasan, en silencio. INF pasa y Player.proteger lo rechaza con un aviso. 1e9 la hace permanente. @export_range no limita las asignaciones por código.

**10. Escenario.**

Un modo de depuración, de dificultad o un guion de prueba que asigne el valor por código.

**11. Consecuencias.**

Sin protección (vuelve RT-16) o protección eterna.

**12. Evidencia.**

audit_ply_ciclo T3: «nan → protegido=false» (sin aviso); «WARNING: proteger() rechazó segundos = inf» → protegido=false; «1e9 → protegido=true».

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia player-ciclo-vida>/juego-zombies-2d res://Tests/audit_ply_ciclo.tscn (T3)

**14. Posible solución (no implementada).**

Un setter que rechace los valores no finitos o negativos con push_warning y acote a [0, 10], como HealthComponent.

**15. Riesgo de regresión.**

Muy bajo; 0 debe seguir aceptándose (test_rt16 -- --proteccion=0).

**Relación con hallazgos previos.** RT-16, RT-01

**Revisión cruzada.** Refutación: SE_SOSTIENE, con un matiz: INF sí deja un aviso; los silenciosos son NaN y los negativos.


### FROST-RT-46

**Metadatos de fase de los marcadores: «perfil» se ignora y una errata cae en silencio a la tabla aleatoria**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-46 (origen: ARQ-04, IA-10) |
| 2. Nombre | Metadatos de fase de los marcadores: «perfil» se ignora y una errata cae en silencio a la tabla aleatoria |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/World/world.gd` |
| 6. Función / bloque | _resolver_perfil_para_marcador |
| 7. Líneas exactas | world.gd:189-220 |
| Tipo · Sección · Prioridad | Riesgo potencial · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

Para fijar la fase de un marcador, el código sólo entiende las etiquetas «profile» y «fase». Con «perfil» (como decía una entrada antigua del diario) o con una letra mal escrita, el infectado sale de una fase al azar y nadie avisa.

**9. Explicación técnica.**

Sólo se consultan has_meta("profile") y has_meta("fase"). Los dos match están duplicados y no tienen rama por defecto ni push_warning. `is String` deja fuera un StringName. No hay strip_edges().

**10. Escenario.**

Diseño de las salas del Capítulo 1.

**11. Consecuencias.**

La composición de amenazas no es la diseñada y varía entre partidas.

**12. Evidencia.**

ARQ (6 semillas): perfil=adaptacion → nunca sale Adaptación; fase=hostilida → al azar. IA (200 resoluciones): perfil=alteracion → 99/68/33; «Alteracion » con espacio → al azar; 0 avisos.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia> res://Tests/arq_meta.tscn ; res://Tests/ia_audit_meta.tscn

**14. Posible solución (no implementada).**

Una sola traducción con str(meta).strip_edges().to_lower() y push_warning ante un valor desconocido. Decidir si se acepta «perfil». Mejor aún: exportar el perfil como recurso en el marcador.

**15. Riesgo de regresión.**

Nulo; hoy los marcadores no llevan metadatos.

**Relación con hallazgos previos.** Tareas 5.3 y 5.4

**Revisión cruzada.** Refutación: SE_SOSTIENE; el error documental está en una entrada histórica (la 5.4 ya enumera profile y fase). Se añade el caso StringName.


### FROST-RT-47

**1693 celdas de Ground apuntan a fuentes del TileSet que no existen; si el rectángulo de muros crece, pasan a ser navegables**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-47 (origen: ARQ-09, FIS-06) |
| 2. Nombre | 1693 celdas de Ground apuntan a fuentes del TileSet que no existen; si el rectángulo de muros crece, pasan a ser navegables |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/World/navigation_baker.gd` |
| 6. Función / bloque | _es_pisable / _hornear; world.tscn (Ground) |
| 7. Líneas exactas | navigation_baker.gd:60-68, 78-79 |
| Tipo · Sección · Prioridad | Riesgo potencial · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

El suelo tiene unas 1700 casillas «fantasma» fuera del cuarto. Hoy no molestan. Si el mapa se amplía hacia esa zona, los infectados caminarán por sitios que se ven negros, y Godot cree que el mapa mide casi el doble.

**9. Explicación técnica.**

Ground tiene 560 celdas de la fuente 1 y 1133 de la fuente 2, y has_source(1/2) es false. _es_pisable sólo exige source_id != -1. Hoy el horneado se limita a walls.get_used_rect(), con 0 huérfanas dentro. Ground.get_used_rect() es de 82×39 frente a los 42×31 de Walls, lo que afectaría a unos futuros límites de cámara. get_cell_tile_data da ERROR en esas celdas.

**10. Escenario.**

Ampliar el mapa en world.tscn, límites de cámara con get_used_rect o datos de tile del suelo.

**11. Consecuencias.**

Malla sobre un vacío invisible, cámara con 1280 px de vacío y errores de consola.

**12. Evidencia.**

ARQ: un muro en (84,34) deja la celda huérfana (73,22) navegable a 0,0 px. FIS: «ERROR: No TileSet atlas source with id 2»; used_rect de 82×39 frente a 42×31.

**13. Reproducción.**

godot --headless --path <copia> res://Tests/arq_huerfanas.tscn ; res://Tests/fis/fis_huerfanas.tscn

**14. Posible solución (no implementada).**

Hacer la limpieza ya aparcada en el roadmap y endurecer _es_pisable con ground.tile_set.has_source(id).

**15. Riesgo de regresión.**

Muy bajo para el cuarto actual.

**Relación con hallazgos previos.** Deuda conocida (GDD v2:491 y roadmap «1693 celdas huérfanas»)

**Revisión cruzada.** Refutación: SE_SOSTIENE; FIS-06 es duplicado (su «relacion_previos: ninguno» era incorrecto) y aporta used_rect y los errores.


### FROST-RT-48

**_comprobar_holgura acepta en silencio un cuerpo igual de ancho que la holgura (holgura cero), y con él vuelve el roce con esquinas**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-48 (origen: FIS-04) |
| 2. Nombre | _comprobar_holgura acepta en silencio un cuerpo igual de ancho que la holgura (holgura cero), y con él vuelve el roce con esquinas |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/World/world.gd` |
| 6. Función / bloque | _comprobar_holgura |
| 7. Líneas exactas | world.gd:231-245 (condición en la 237); navigation_baker.gd:23-26 |
| Tipo · Sección · Prioridad | Mejora de calidad · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

La alarma que vigila que el infectado quepa en la malla sólo salta si el cuerpo es MÁS grande que la holgura. Si es exactamente igual se calla, y el propio código dice que ese caso ya reproduce el atasco.

**9. Explicación técnica.**

`if radio <= _navigation.agent_radius: continue`. navigation_baker.gd:23-25 documenta que con holgura cero «decide el coma flotante». Lee agent_radius del script del baker (fallaría en una NavigationRegion2D sin ese script; por lectura, no ejecutado). Sólo revisa los infectados del arranque.

**10. Escenario.**

Agrandar el cuerpo del infectado a 26 o bajar agent_radius a 24.

**11. Consecuencias.**

El roce vuelve en silencio.

**12. Evidencia.**

FIS, con radius = 26 en la copia: 0 WARNING; test_roce_esquinas «FAIL ningún roce de más de 0.5 s (1)», el más largo de 1,50 s.

**13. Reproducción.**

En una copia, CircleShape2D_svpqr radius = 26.0 en infected.tscn y ejecutar res://Tests/test_roce_esquinas.tscn.

**14. Posible solución (no implementada).**

Avisar si radio > agent_radius − 2 (o como mínimo si radio ≥ agent_radius). Leer navigation_polygon.agent_radius. Comprobar también las oleadas futuras.

**15. Riesgo de regresión.**

Nulo en el juego.

**Relación con hallazgos previos.** Roce con esquinas

**Revisión cruzada.** Refutación: SE_SOSTIENE.


### FROST-RT-49

**El baker ignora la posición de las capas de tiles: si se desplazan, la malla deja de coincidir con los muros sin avisar**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-49 (origen: FIS-07) |
| 2. Nombre | El baker ignora la posición de las capas de tiles: si se desplazan, la malla deja de coincidir con los muros sin avisar |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/World/navigation_baker.gd` |
| 6. Función / bloque | _contorno / _hornear |
| 7. Líneas exactas | navigation_baker.gd:83-86 |
| Tipo · Sección · Prioridad | Mejora de calidad · Riesgo futuro (futuro) · 5 · Opcional |

**8. Explicación sencilla.**

La malla se calcula suponiendo que las capas de suelo y muros están en el origen. Si alguien mueve una capa en el editor, los muros se mueven pero la malla no, y vuelven los roces.

**9. Explicación técnica.**

_contorno usa Vector2(celda) * _tile, sin map_to_local ni transformaciones. Hoy todo está en (0,0).

**10. Escenario.**

Ajustar la posición de una TileMapLayer en el mapa del Capítulo 1.

**11. Consecuencias.**

14 px de solape con un desfase de 16 px: el mismo atasco que el baker existe para evitar.

**12. Evidencia.**

fis_offset: «la malla permite x = 58; el centro debe quedar en x >= 72».

**13. Reproducción.**

godot --headless --path <copia fisica-navegacion>/juego-zombies-2d res://Tests/fis/fis_offset.tscn

**14. Posible solución (no implementada).**

Construir los contornos en el espacio local de la región (to_local(ground.to_global(map_to_local(celda)))) o avisar si la transformación no es la identidad.

**15. Riesgo de regresión.**

Nulo con el mapa actual.

**Relación con hallazgos previos.** Roce con esquinas

**Revisión cruzada.** Refutación: SE_SOSTIENE.


### FROST-RT-50

**World identifica al Player por su nombre «Player»; el respaldo por NodePath de la cámara está muerto para el Player**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-50 (origen: ARQ-07) |
| 2. Nombre | World identifica al Player por su nombre «Player»; el respaldo por NodePath de la cámara está muerto para el Player |
| 3. Severidad | **BAJO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/World/world.gd` |
| 6. Función / bloque | PLAYER_NODE_NAME / _spawn_player; CameraController._find_target |
| 7. Líneas exactas | world.gd:13-15, 101-108; camera_controller.gd:64-93; main.tscn:15 |
| Tipo · Sección · Prioridad | Mejora de calidad · Mejora opcional (futuro) · 5 · Opcional |

**8. Explicación sencilla.**

La cámara y los infectados reconocen al jugador por su «carné» (el grupo); World lo busca por su nombre para retirar el cuerpo muerto. Si algún día el jugador muerto no se llama «Player», su cuerpo se queda tirado en el mapa.

**9. Explicación técnica.**

_find_target recorre primero el grupo. El respaldo exige _is_target_valid, que para un nodo con player_died exige estar en el grupo, así que nunca aporta nada para el Player. _spawn_player localiza al viejo con get_node_or_null(PLAYER_NODE_NAME). Hipótesis no ejecutada: un nodo de diseño llamado «Player» en World se liberaría al arrancar.

**10. Escenario.**

Renombrar al Player o tener un nodo llamado «Player» en un World del Capítulo 1.

**11. Consecuencias.**

El cadáver queda en el árbol tras reaparecer.

**12. Evidencia.**

arq_sondas [camara]: la cámara sigue al Player renombrado a 0,0 px; «Players bajo World tras reaparecer con el viejo renombrado: 2».

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia arquitectura>/juego-zombies-2d res://Tests/arq_sondas.tscn

**14. Posible solución (no implementada).**

Que World guarde la referencia a su Player activo y la revalide. Corregir world.gd:13-14.

**15. Riesgo de regresión.**

Bajo; test_rt06_integration 29/29.

**Relación con hallazgos previos.** RT-06

**Revisión cruzada.** Refutación: SE_SOSTIENE; el NodePath existe en main.tscn:15, así que el comentario es medio cierto, no falso.


### FROST-RT-51

**El preset de Android instala, pero no sirve tal cual para Google Play (com.example, APK sin gradle, targetSdk de la plantilla, keystore de release vacío)**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-51 (origen: AND-04, ARQ-12 (punto 4)) |
| 2. Nombre | El preset de Android instala, pero no sirve tal cual para Google Play (com.example, APK sin gradle, targetSdk de la plantilla, keystore de release vacío) |
| 3. Severidad | **BAJO** |
| 4. Certeza | ALTA CONFIANZA |
| 5. Archivo | `juego-zombies-2d/export_presets.cfg` |
| 6. Función / bloque | [preset.0.options] |
| 7. Líneas exactas | export_presets.cfg:29, 33-35, 43-44, 52-55 |
| Tipo · Sección · Prioridad | Riesgo potencial · Riesgo futuro (futuro) · 4 · Baja |

**8. Explicación sencilla.**

El juego se instala en el teléfono, pero Google Play lo rechazaría:
- el identificador empieza por «com.example» y no se puede cambiar después de publicar;
- se exporta APK y Play pide AAB;
- la llave de firma de release está vacía.

**9. Explicación técnica.**

package/unique_name="com.example.$genname"; use_gradle_build=false; export_format=0 (APK); min y target vacíos, así que vienen de la plantilla (aapt2: sdk 24 y target 35); keystore de release vacío; nombre e icono por defecto. La API que exige Play hoy no está verificada (hipótesis).

**10. Escenario.**

Primera subida a Play Console.

**11. Consecuencias.**

Subida rechazada. Un identificador provisional publicado ya no se puede cambiar.

**12. Evidencia.**

Lectura de export_presets.cfg (verificada por la refutación); aapt2 dump badging de la plantilla 4.6.2.

**13. Reproducción.**

Leer export_presets.cfg; aapt2 dump badging android_release.apk.

**14. Posible solución (no implementada).**

Antes de publicar: identificador definitivo, build gradle con AAB, target_sdk vigente, keystore fuera del repositorio, nombre e iconos.

**15. Riesgo de regresión.**

Cambiar unique_name instala otra app en el teléfono.

**Relación con hallazgos previos.** RT-15

**Revisión cruzada.** Refutación: SE_SOSTIENE; se cuenta una sola vez con ARQ-12.


### FROST-RT-52

**El repath recalcula la ruta entera aunque el destino no haya cambiado (93-94 % de los repaths en Rutina)**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-52 (origen: IA-09) |
| 2. Nombre | El repath recalcula la ruta entera aunque el destino no haya cambiado (93-94 % de los repaths en Rutina) |
| 3. Severidad | **BAJO** |
| 4. Certeza | ALTA CONFIANZA |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | _tick_repath |
| 7. Líneas exactas | infected.gd:792-804 |
| Tipo · Sección · Prioridad | Mejora de calidad · Mejora opcional (futuro) · 5 · Opcional |

**8. Explicación sencilla.**

Cada 0,2 s el infectado vuelve a pedir la ruta a su destino aunque sea el mismo. Hoy es barato; con un mapa grande y muchos infectados será trabajo repetido.

**9. Explicación técnica.**

Asigna _agent.target_position = _destino en cada vencimiento, y path_changed se emite 1:1 con cada asignación.

**10. Escenario.**

Mapa del Capítulo 1 con muchos infectados.

**11. Consecuencias.**

Coste de navegación innecesario.

**12. Evidencia.**

ia_audit_rendimiento -- --contar: 3,47-3,61 repaths/s por infectado, 93-94 % al mismo destino en Rutina.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia ia-infectados>/juego-zombies-2d res://Tests/ia_audit_rendimiento.tscn -- --contar

**14. Posible solución (no implementada).**

Saltarse la reasignación sólo si el destino es EXACTAMENTE el mismo (target_position == _destino), o adaptar _llego_a.

**15. Riesgo de regresión.**

Un umbral de X px > 0 rompería _llego_a (is_equal_approx en la l.644): el infectado se quedaría parado hasta agotar la búsqueda. Re-ejecutar test_roce_esquinas, rt04 y alteracion.

**Relación con hallazgos previos.** L-1

**Revisión cruzada.** Refutación: SE_SOSTIENE y añade el riesgo de regresión con _llego_a, que se incorpora a la solución.


### FROST-RT-53

**Sin interpolación de física ni tope de FPS: posible tirón y gasto extra en pantallas de 90/120 Hz**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-53 (origen: AND-05) |
| 2. Nombre | Sin interpolación de física ni tope de FPS: posible tirón y gasto extra en pantallas de 90/120 Hz |
| 3. Severidad | **BAJO** |
| 4. Certeza | HIPÓTESIS |
| 5. Archivo | `juego-zombies-2d/project.godot` |
| 6. Función / bloque | secciones [physics] y [application] (ajustes ausentes) |
| 7. Líneas exactas | project.godot:65-67; camera_controller.gd:45-57 |
| Tipo · Sección · Prioridad | Mejora de calidad · Mejora opcional (afecta hoy) · 5 · Opcional |

**8. Explicación sencilla.**

El juego mueve las cosas 60 veces por segundo, pero un móvil de 90 o 120 Hz dibuja más veces. Sin interpolación, el movimiento puede verse a saltos y gastar batería. Sólo se puede comprobar en el teléfono.

**9. Explicación técnica.**

physics_interpolation=false, max_fps=0 y vsync=1. El Player, los infectados y la cámara se mueven en _physics_process; el suavizado de Camera2D corre en idle.

**10. Escenario.**

Teléfono con pantalla de alta frecuencia.

**11. Consecuencias.**

Tirones (afectan a leer el cono y la persecución) y más consumo.

**12. Evidencia.**

ProjectSettings leído por AND. No medible en headless.

**13. Reproducción.**

No reproducido: hace falta un dispositivo. En la 5.5, mostrar Engine.get_frames_per_second().

**14. Posible solución (no implementada).**

Si en la 5.5 pasa de 60 FPS: activar physics_interpolation (y reset_physics_interpolation() tras colocar al Player en world.gd:122) o fijar max_fps=60.

**15. Riesgo de regresión.**

La interpolación podría alterar el barrido de RT-07; max_fps=60 no tiene ese riesgo.

**Relación con hallazgos previos.** RT-07

**Revisión cruzada.** Refutación: SE_SOSTIENE como HIPOTESIS.


### FROST-RT-54

**Integración RT-16 × temporizador «listo» × víctima sin i-frames: todos los que te tienen encima golpean en el mismo fotograma al acabar la protección**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-54 (origen: RTI-08) |
| 2. Nombre | Integración RT-16 × temporizador «listo» × víctima sin i-frames: todos los que te tienen encima golpean en el mismo fotograma al acabar la protección |
| 3. Severidad | **INFORMATIVO** |
| 4. Certeza | CONFIRMADO |
| 5. Archivo | `juego-zombies-2d/Scripts/Infected/infected.gd` |
| 6. Función / bloque | _procesar_ataque / _puede_golpear |
| 7. Líneas exactas | infected.gd:841-847, 865-866; health_component.gd:40-44 |
| Tipo · Sección · Prioridad | Decisión de diseño discutible · Integración (futuro) · 5 · Opcional |

**8. Explicación sencilla.**

Mientras dura la protección, cada infectado que tienes encima deja su golpe preparado. Al acabar, golpean todos a la vez: con cuatro Adaptación encima mueres en el primer fotograma sin protección. En partidas normales no se vio, porque se dispersan buscándote.

**9. Explicación técnica.**

Es la suma de dos decisiones documentadas: quien ya te tiene encima golpea al acabar la protección, y el Player no tiene invulnerabilidad tras un golpe. Con el arreglo de FROST-RT-18 se mantiene igual: el temporizador llega a 0 durante la protección.

**10. Escenario.**

Morir rodeado en el spawn y quedarse quieto; más probable con oleadas de 15-20.

**11. Consecuencias.**

Una protección que acaba en muerte instantánea se percibe como injusta.

**12. Evidencia.**

RTI forzado: 30/60/90/100 de daño a los 3,017 s para k=1..4. Natural: 0 de 9 partidas con ≥2 infectados en contacto al acabar la protección.

**13. Reproducción.**

godot --headless --fixed-fps 60 --path <copia red-team-indep>/juego-zombies-2d res://Tests/rti_escenarios.tscn -- --caso=rafaga_forzada

**14. Posible solución (no implementada).**

Decisión del desarrollador: desfase aleatorio del primer golpe, invulnerabilidad de víctima de 0,1-0,2 s, o mantenerlo.

**15. Riesgo de regresión.**

Cambia el caso de contacto de test_rt16 (3,02 s); un desfase aleatorio afecta al determinismo de las pruebas.

**Relación con hallazgos previos.** RT-16 (opción b), RT-02 2-B, FROST-RT-27

**Revisión cruzada.** Refutación: SE_SOSTIENE como decision_discutible/INFORMATIVO.

> **Nota del director.** Es una consecuencia de la decisión RT-16 (b) y del temporizador «listo», no un bug.


### FROST-RT-55

**Para el Capítulo 1: World concentra vida, checkpoints, spawn y validación, y el estado del checkpoint muere con la escena**

| Campo | Valor |
|---|---|
| 1. ID | FROST-RT-55 (origen: ARQ-13) |
| 2. Nombre | Para el Capítulo 1: World concentra vida, checkpoints, spawn y validación, y el estado del checkpoint muere con la escena |
| 3. Severidad | **INFORMATIVO** |
| 4. Certeza | ALTA CONFIANZA |
| 5. Archivo | `juego-zombies-2d/Scripts/World/world.gd` |
| 6. Función / bloque | _checkpoint_activo / activar_checkpoint / _punto_de_reaparicion / _spawn_* / _comprobar_holgura |
| 7. Líneas exactas | world.gd:29-34, 53-80, 85-141, 144-220, 223-262 |
| Tipo · Sección · Prioridad | Decisión de diseño discutible · Mejora opcional (futuro) · 5 · Opcional |

**8. Explicación sencilla.**

Hoy hay un solo cuarto y World lo hace todo. Con varias zonas, el «último checkpoint» se pierde al cambiar de escena, y no hay un sitio global que recuerde el progreso ni que limpie cosas como el joystick (FROST-RT-21).

**9. Explicación técnica.**

_checkpoint_activo es una referencia a un Marker2D de la propia escena. No hay gestor de escenas, de estado de juego ni de guardado (el GDD v2 §09 los da como pendientes).

**10. Escenario.**

Checkpoints repartidos en varias escenas o recargar la zona al morir.

**11. Consecuencias.**

El respawn inteligente no cruza escenas.

**12. Evidencia.**

Lectura de world.gd y GDD v2 §09.

**13. Reproducción.**

No aplica: observación de diseño.

**14. Posible solución (no implementada).**

Cuando se diseñe el flujo del Capítulo 1: un autoload ligero de estado de partida (checkpoint por id) y un cargador de zonas que resetee los estados globales (InputManager). Es decisión del desarrollador.

**15. Riesgo de regresión.**

No aplica hasta que se decida.

**Relación con hallazgos previos.** RT-16, FROST-RT-21, FROST-RT-35, FROST-RT-36

**Revisión cruzada.** Refutación: SE_SOSTIENE como INFORMATIVO.


---

## D. Estado de los hallazgos anteriores

| ID | Estado | Evidencia |
|---|---|---|
| RT-01 | **Resuelto** | health_component.gd:81-92 rechaza NaN, ±INF y valores ≤0 y acota la salud. Hardening 31/31 (ARQ, PLY, CMB, AND, RTI). |
| RT-02 | **Resuelto** | Decisión 2-B en _puede_golpear (infected.gd:865-866), usada en body_entered y en _procesar_ataque. test_rt02 4/4 (CMB, IA, RTI) y también 4/4 en mi copia con los arreglos de RT-18 y RT-19 aplicados. El temporizador que comparte tiene un defecto distinto: FROST-RT-18. |
| RT-03 | **Decisión de diseño (aceptada)** | Vista instantánea sin cambios (infected.gd:519-526). Sin interacción peligrosa nueva; FROST-RT-42 señala el margen de 4 px del sigilo a quemarropa. |
| RT-04 | **Resuelto** | test_rt04_rendicion 16/16 con dos semillas (IA, RTI) y 16/16 en mi copia con los arreglos combinados. Calma de 4,48 y 13,33 s. Condición sin proteger: FROST-RT-41. |
| RT-05 | **Parcialmente resuelto** | 3-B borra la memoria al llegar en Alerta (infected.gd:574) y al rendirse (680). La dirección del informe («o el estado vuelva a RUTINA») no se aplicó: la transición ALERTA→RUTINA por agitación agotada (532-533) no borra _tiene_memoria. IA lo forzó (Alteración con un sitio a 607 px: entra en RUTINA con memoria y vuelve al sitio viejo si la agitación sube). Hoy no es alcanzable con los sentidos actuales. RTI lo dio por RESUELTO sin probar ese camino. |
| RT-06 | **Resuelto** | test_rt06_integration 29/29 (ARQ, PLY, RTI). 15 y 12 muertes seguidas sin fugas (PLY). La prueba test_rt06_respawn_names no ejecuta world.gd (FROST-RT-29). |
| RT-07 | **Decisión de diseño (aceptada)** | Se mantiene. El barrido se centra en 0,47-0,67 s, muy por debajo de los 3 s de protección (PLY, RTI). |
| RT-08 | **Pendiente** | Aplazado al mapa del Capítulo 1. Sigue presente: 17,6 % de los destinos de merodeo con ruta de más del doble de la recta y un peor caso de 11× (FIS). |
| RT-09 | **Resuelto** | test_rt09 14/14. AND comprobó las notificaciones propagadas por el motor y el toque cancelado. Otras vías (pausa del árbol, salida del árbol, ocultación) producen el mismo síntoma: FROST-RT-21. Falta probarlo en un Android real. |
| RT-10 | **Resuelto** | canvas_items + expand activos (expand es decisión de diseño). Ventanas reales de 1280×720 y 1370×720: 10/10. En headless y en 4:3 el joystick está bien, pero la prueba da 2 FAIL falsos (FROST-RT-30). Falta el teléfono de 2400×1080. |
| RT-11 | **No reproducible** | Falso jugando: penetración máxima de 0,45 px a cualquier tasa de ticks (FIS). Sólo un marcador mal colocado deja el origen del rayo dentro de un muro durante un fotograma (FROST-RT-26). |
| RT-12 | **Resuelto** | Resuelto por convención (AGENT.md §3, convención 8). player.gd sigue sin compilar con -s, como se decidió. Las pruebas -s que no tocan al Player pasan (31/31 y 7/7). |
| RT-13 | **Resuelto** | test_frost_fixes.gd ya no existe. La misma clase de defecto reaparece en test_rt06_respawn_names (FROST-RT-29) y en test_rt10 (FROST-RT-30). |
| RT-14 | **Parcialmente resuelto** | El caso que lo provocaba desaparece con 2-B (Alteración conserva 10 de daño). La guarda «no atacar si el daño es ≤0» no existe: con damage_amount=0 sale un warning por cooldown (CMB, IA, RTI). Se incluye en FROST-RT-32. CMB lo daba por RESUELTO; IA y RTI, por PARCIAL. Me quedo con PARCIAL porque el aviso sigue siendo reproducible. |
| RT-15 | **Resuelto** | exclude_filter="Tests/*". PCK exportado sin ninguna entrada de Tests/, ni de subcarpetas anidadas (ARQ, AND). No se generó un APK real. |
| RT-16 | **Resuelto** | test_rt16 29/29 (y 29/29 en mi copia con los arreglos combinados); 9 PASS / 5 FAIL sin protección. Ningún daño atraviesa los 3 s. Efectos de borde en la integración: FROST-RT-27, FROST-RT-43 y FROST-RT-54. |
| RT-17 | **Parcialmente resuelto** | Los comentarios señalados se corrigieron y el cono se conserva (1-A). Han vuelto a aparecer comentarios falsos (infected.gd:38, 104-105, 167, 292-293, 331-333, 677-678, 694-696, entre otros): FROST-RT-28. |
| RA-01 | **Resuelto** | El setter de max_health rechaza 0, negativos, NaN y ±INF antes y después de _ready y no cura al subir el máximo. 8/8 casos RA-01. |
| RA-02 | **Resuelto** | reset() pone a cero _invulnerable y _invulnerability_timer. 4/4 casos. Es lo que abre la divergencia con Player._proteccion_restante (FROST-RT-43), algo a tener en cuenta si se unifica. |
| RA-04 | **Resuelto** | El setter de invulnerability_duration rechaza negativos, NaN y ±INF y conserva el valor anterior. 6/6 casos. |
| FIX-NAV-01 | **Parcialmente resuelto** | Primera carga correcta: test_nav_arranque 13/13 y ninguna otra consulta temprana en producción. Tras reload_current_scene la guardia acepta la región vieja y el primer merodeo es (0,0): reproducido en mi copia (cargas 2 y 3, 6 de 9 destinos malos). Hoy lo salva una coincidencia en _llego_a (FROST-RT-34). Sin malla espera en silencio (FROST-RT-40). RTI lo daba por RESUELTO sin probar recargas. |
| Roce con esquinas (path_desired_distance 8) | **Resuelto** | test_roce_esquinas PASS (2 roces de 0,33 y 0,30 s). 0 roces en persecución a 60/30/20/15/10 ticks, 0 de más de 0,5 s con 20 infectados y holgura de 26 px en 3012 rutas (FIS). Es frágil ante una holgura cero sin aviso (FROST-RT-48) y ante capas desplazadas (FROST-RT-49). |
| H-4 | **Sigue presente** | git status a 9da7ac6: « M juego-zombies-2d/Scripts/Infected/infected_profile.gd» (línea en blanco final) más 5 .gd.uid de Tests sin rastrear. La entrega lo agrupa como «Solucionado», pero su línea 184 pide decidirlo. Ver FROST-RT-31. **Nota del director:** la línea en blanco la quitó el propio desarrollador. No es un defecto; queda pendiente decidir si entra en el próximo commit. |
| L-1 | **Parcialmente resuelto** | Medido en PC por cuatro agentes: ~1,3-1,9 ms por fotograma con 20 infectados, coste dominado por la separación O(N²). Falta medirlo en el teléfono, con el cono apagado (FROST-RT-39). |
| H-1, H-2, H-3 | **Resuelto** | Verificados por ARQ en HEAD 9da7ac6. |


---

## E. Problemas de integración

Fallos que no están en ningún sistema por separado, sino en cómo se combinan. Las fichas completas están en la sección C.

| ID | Qué se combina | Severidad | Certeza | Prioridad |
|---|---|---|---|---|
| [FROST-RT-20](#frost-rt-20) | Integración: tras la primera muerte, los perseguidores que te alcanzan quedan ocultos bajo el sprite del Player; antes de morir, tres se ven como una sola mancha | MEDIO | CONFIRMADO | 2 · Alta |
| [FROST-RT-21](#frost-rt-21) | El joystick no se suelta al pausar el árbol, al salir del árbol ni al ocultarse: InputManager conserva el vector y el Player camina solo | MEDIO | CONFIRMADO | 3 · Media |
| [FROST-RT-24](#frost-rt-24) | Integración: arreglar el apilamiento o la vibración con una distancia de contacto, sin arreglar antes el cooldown, aumenta los golpes que se lo saltan | BAJO | CONFIRMADO | 2 · Alta |
| [FROST-RT-27](#frost-rt-27) | Integración RT-16 × búsqueda × temporizador: si mueres en el punto de reaparición y no te mueves, te matan a los ~5 s de reaparecer, y test_rt16 (ventana de 5 s) no lo cubre | BAJO | CONFIRMADO | 4 · Baja |
| [FROST-RT-34](#frost-rt-34) | Integración escena × NavigationServer: FIX-NAV-01 se salta al recargar la escena y el primer merodeo vuelve a ser (0,0); hoy lo salva una coincidencia en _llego_a | BAJO | CONFIRMADO | 4 · Baja |
| [FROST-RT-54](#frost-rt-54) | Integración RT-16 × temporizador «listo» × víctima sin i-frames: todos los que te tienen encima golpean en el mismo fotograma al acabar la protección | INFORMATIVO | CONFIRMADO | 5 · Opcional |


---

## F. Riesgos futuros

No rompen nada hoy. Se activan al calibrar en la 5.5, al añadir pausa, game over o cambio de zona, o al construir el Capítulo 1 con checkpoints. Las fichas completas están en la sección C.

| ID | Riesgo | Cuándo se activa (escenario) | Severidad | Certeza |
|---|---|---|---|---|
| [FROST-RT-32](#frost-rt-32) | Los perfiles InfectedProfile no validan sus datos: cooldown ≤ 0 da un golpe por fotograma, NaN apaga el ataque, daño ≤ 0 llena la consola y un decaimiento ≤ 0 rompe la máquina de estados | Calibración de la 5.5, perfiles por capítulo o fases nuevas editadas en el inspector. | BAJO | CONFIRMADO |
| [FROST-RT-33](#frost-rt-33) | El techo de conducta max_estado = 0 («sólo Rutina») no se respeta: pasa a Alerta y golpea | Un diseñador crea una fase «durmiente» o decorativa con max_estado = 0. | BAJO | CONFIRMADO |
| [FROST-RT-35](#frost-rt-35) | Dos ventanas en las que la reaparición se pierde y el Player queda muerto para siempre (World fuera del árbol; muerte síncrona durante add_child) | (1) Un futuro sistema de pausa o transición que haga remove_child(World) en el fotograma de la muerte. (2) Daño en el _ready del Player (trampa al aparecer, salud inicial 0). | BAJO | CONFIRMADO |
| [FROST-RT-36](#frost-rt-36) | El checkpoint activo puede perderse en silencio: World._ready lo sobrescribe y la vuelta a PlayerSpawn no avisa | Checkpoints del Capítulo 1 o respawn inteligente. | BAJO | CONFIRMADO |
| [FROST-RT-37](#frost-rt-37) | La base del joystick carga su textura desde la caché .godot/imported del jpeg del infectado: dependencia oculta que se rompe al cambiar el arte | Llega el sprite del infectado y se borra, mueve o renombra circulo_negro_base_placeholder.jpeg. | BAJO | CONFIRMADO |
| [FROST-RT-38](#frost-rt-38) | La malla de navegación se hornea de forma síncrona en _ready y su coste crece con el número de polígonos: segundos en mapas de salas de 150-256 celdas | Mapa del Capítulo 1 con muchas salas, puertas y mobiliario en una sola escena. | BAJO | CONFIRMADO |
| [FROST-RT-39](#frost-rt-39) | La separación O(N²) domina el coste por infectado a partir de ~20 (medido en PC); el dibujo del cono duplica el coste si se activa para medir | Oleadas de 15-20 infectados (blueprint/GDD) o mapas con muchos. | BAJO | CONFIRMADO |
| [FROST-RT-40](#frost-rt-40) | Sin malla de navegación, toda la IA queda inerte para siempre y sin ningún aviso, aunque world.gd llama «opcional» al nodo Navigation | Mapa del Capítulo 1 sin nodo Navigation o con el horneado fallido. | BAJO | CONFIRMADO |
| [FROST-RT-41](#frost-rt-41) | Si search_duration ≥ 1/agitacion_decaimiento desaparece en silencio la fase visible de calma (RT-04 d) | Calibración de la 5.5: subir el search_duration sin tocar el decaimiento. | BAJO | CONFIRMADO |
| [FROST-RT-42](#frost-rt-42) | Que quedarse quieto no te salve a quemarropa depende de un margen de 4 px entre un export del infectado y un dato del perfil | Subir separation_radius (p. ej. a 56) o bajar el close_radius de Hostilidad. | BAJO | CONFIRMADO |
| [FROST-RT-43](#frost-rt-43) | La protección al reaparecer vive en dos relojes independientes (Player y HealthComponent), y reset() no puede «revivir» al Player | Checkpoints o revivir reutilizando el Player con reset(), y cinemáticas que congelen al Player. | BAJO | CONFIRMADO |
| [FROST-RT-44](#frost-rt-44) | take_damage emite health_changed antes de fijar _invulnerable y _dead: un oyente que vuelva a dañar provoca un died doble | Futuro HUD, estados (frío, sangrado) o trampas conectados a health_changed. | BAJO | CONFIRMADO |
| [FROST-RT-45](#frost-rt-45) | respawn_protection_seconds no se valida igual en World y en Player: INF anula la protección y NaN o negativos la apagan sin avisar | Un modo de depuración, de dificultad o un guion de prueba que asigne el valor por código. | BAJO | CONFIRMADO |
| [FROST-RT-46](#frost-rt-46) | Metadatos de fase de los marcadores: «perfil» se ignora y una errata cae en silencio a la tabla aleatoria | Diseño de las salas del Capítulo 1. | BAJO | CONFIRMADO |
| [FROST-RT-47](#frost-rt-47) | 1693 celdas de Ground apuntan a fuentes del TileSet que no existen; si el rectángulo de muros crece, pasan a ser navegables | Ampliar el mapa en world.tscn, límites de cámara con get_used_rect o datos de tile del suelo. | BAJO | CONFIRMADO |
| [FROST-RT-48](#frost-rt-48) | _comprobar_holgura acepta en silencio un cuerpo igual de ancho que la holgura (holgura cero), y con él vuelve el roce con esquinas | Agrandar el cuerpo del infectado a 26 o bajar agent_radius a 24. | BAJO | CONFIRMADO |
| [FROST-RT-49](#frost-rt-49) | El baker ignora la posición de las capas de tiles: si se desplazan, la malla deja de coincidir con los muros sin avisar | Ajustar la posición de una TileMapLayer en el mapa del Capítulo 1. | BAJO | CONFIRMADO |
| [FROST-RT-51](#frost-rt-51) | El preset de Android instala, pero no sirve tal cual para Google Play (com.example, APK sin gradle, targetSdk de la plantilla, keystore de release vacío) | Primera subida a Play Console. | BAJO | ALTA CONFIANZA |


---

## G. Plan de remediación (propuesta, no implementada)

Lo ordeno por prioridad y, dentro de cada una, por dependencias. Siguiendo tu preferencia, cada bloque es **un solo lote y un solo commit**, cuando lo ordenes.

### Prioridad 1 · Bloqueantes

**Ninguno.** No hay nada que cuelgue el juego, corrompa datos o impida jugar.

### Prioridad 2 · Alta: lote «combate en grupo»

| Orden | ID | Acción propuesta | Depende de | Cómo validar |
|---|---|---|---|---|
| 0 | — | **Decisión tuya.** ¿Se mantiene la regla de la tarea 4.1 («al reingresar aplica daño inmediato») o manda el cooldown («el daño no se aplica cada fotograma»)? Las dos no pueden cumplirse a la vez | — | — |
| 1 | FROST-RT-18 | Que `_attack_timer` mida el tiempo desde el último golpe y corra siempre. Hay que restar `delta` al inicio de `_procesar_ataque`, no ponerlo a 0 al salir y golpear al entrar sólo si el temporizador está a 0 | Decisión 0 | Nueva prueba que entre y salga cada 0,1 s y admita como máximo 1 golpe por cooldown, con 1 fotograma de tolerancia. RT-16, RT-02 y RT-04 deben seguir en verde |
| 2 | FROST-RT-24 | Restricción de orden: RT-18 va antes que la distancia de contacto, o en el mismo commit | 1 | La misma prueba de 1 |
| 3 | FROST-RT-19 | Distancia de contacto en Persecución, de unos 40 px (por debajo de los 54 de alcance): por debajo de ella sólo actúa la separación | 1 | Prueba de apilamiento: pares de infectados a más de 24 px; daño recibido sin cambios; detección a quemarropa intacta |
| 4 | FROST-RT-23 | La vibración desaparece con la misma distancia de contacto, o con un paso limitado a la distancia que queda | 3 | Medir la vibración (no se midió con el parche) y comprobar que la persecución de un Player que huye no se ralentiza |
| 5 | FROST-RT-20 | Se cierra con RT-19 y RT-22, sin cambio propio | 3 y RT-22 | Captura con ventana en la vida 1 y en la vida 2 |

### Prioridad 3 · Media

| ID | Acción propuesta | Cuándo | Riesgo de la solución |
|---|---|---|---|
| FROST-RT-22 | Mínima: `move_child` del Player reaparecido a un índice fijo. Recomendada para el arte: un contenedor «Entidades» con y_sort. Quitar el y_sort de Game, que no tiene efecto | Junto al lote de prioridad 2 | No activar y_sort directamente en World, porque los muros empiezan en Y negativa. El contenedor rompe la búsqueda por nombre «Player»; `move_child` no |
| FROST-RT-21 | Ampliar el `_notification` del joystick: soltar en `EXIT_TREE`/`PREDELETE`, `PAUSED` y al ocultarse. Opcional: `InputManager.reset()` | **Antes** de la primera pausa, game over o cambio de zona | La prueba de pausa debe montar main en `PROCESS_MODE_PAUSABLE`; si no, da verde con el bug presente (REF-01) |
| FROST-RT-32 | Validar los perfiles: `@export_range` y saneado con aviso en `_aplicar_perfil`, con el mismo patrón que HealthComponent, y no atacar si el daño es ≤ 0 (cierra RT-14) | Antes de calibrar en la 5.5 | Muy bajo si los mínimos admiten los valores actuales |
| FROST-RT-31 | Decidir H-4 (tu línea en blanco) y versionar los 5 `.uid` de Tests en el próximo commit. Añadir `*.apk`, `*.aab`, `*.idsig`, `*.keystore` y `*.jks` al `.gitignore` | Próximo commit que ordenes | Nulo en el juego |


### Prioridad 4 · Baja

| ID | Qué | Tipo |
|---|---|---|
| [FROST-RT-25](#frost-rt-25) | La Búsqueda no se ancla a donde te perdió: tras llegar al punto merodea desde su propia posición y se aleja de él | Decisión de diseño discutible |
| [FROST-RT-26](#frost-rt-26) | Spawn1 nace 4 px dentro del muro norte y nadie valida los marcadores de aparición (tampoco los que quedan fuera del mapa) | Mejora de calidad |
| [FROST-RT-27](#frost-rt-27) | Integración RT-16 × búsqueda × temporizador: si mueres en el punto de reaparición y no te mueves, te matan a los ~5 s de reaparecer, y test_rt16 (ventana de 5 s) no lo cubre | Decisión de diseño discutible |
| [FROST-RT-28](#frost-rt-28) | Siguen quedando comentarios y documentos que no dicen la verdad (continuación de RT-17) | Mejora de calidad |
| [FROST-RT-29](#frost-rt-29) | test_rt06_respawn_names.gd no ejecuta world.gd y su TEST 2 no puede fallar, pero el dev_log lo cita como regresión | Mejora de calidad |
| [FROST-RT-30](#frost-rt-30) | test_rt10_stretch: con la instrucción headless de su cabecera siempre da 2 FAIL, y su criterio de altura falla en pantallas 4:3 | Mejora de calidad |
| [FROST-RT-33](#frost-rt-33) | El techo de conducta max_estado = 0 («sólo Rutina») no se respeta: pasa a Alerta y golpea | Bug real |
| [FROST-RT-34](#frost-rt-34) | Integración escena × NavigationServer: FIX-NAV-01 se salta al recargar la escena y el primer merodeo vuelve a ser (0,0); hoy lo salva una coincidencia en _llego_a | Riesgo potencial |
| [FROST-RT-35](#frost-rt-35) | Dos ventanas en las que la reaparición se pierde y el Player queda muerto para siempre (World fuera del árbol; muerte síncrona durante add_child) | Riesgo potencial |
| [FROST-RT-36](#frost-rt-36) | El checkpoint activo puede perderse en silencio: World._ready lo sobrescribe y la vuelta a PlayerSpawn no avisa | Riesgo potencial |
| [FROST-RT-37](#frost-rt-37) | La base del joystick carga su textura desde la caché .godot/imported del jpeg del infectado: dependencia oculta que se rompe al cambiar el arte | Riesgo potencial |
| [FROST-RT-38](#frost-rt-38) | La malla de navegación se hornea de forma síncrona en _ready y su coste crece con el número de polígonos: segundos en mapas de salas de 150-256 celdas | Riesgo potencial |
| [FROST-RT-39](#frost-rt-39) | La separación O(N²) domina el coste por infectado a partir de ~20 (medido en PC); el dibujo del cono duplica el coste si se activa para medir | Riesgo potencial |
| [FROST-RT-40](#frost-rt-40) | Sin malla de navegación, toda la IA queda inerte para siempre y sin ningún aviso, aunque world.gd llama «opcional» al nodo Navigation | Riesgo potencial |
| [FROST-RT-41](#frost-rt-41) | Si search_duration ≥ 1/agitacion_decaimiento desaparece en silencio la fase visible de calma (RT-04 d) | Riesgo potencial |
| [FROST-RT-42](#frost-rt-42) | Que quedarse quieto no te salve a quemarropa depende de un margen de 4 px entre un export del infectado y un dato del perfil | Riesgo potencial |
| [FROST-RT-43](#frost-rt-43) | La protección al reaparecer vive en dos relojes independientes (Player y HealthComponent), y reset() no puede «revivir» al Player | Mejora de calidad |
| [FROST-RT-44](#frost-rt-44) | take_damage emite health_changed antes de fijar _invulnerable y _dead: un oyente que vuelva a dañar provoca un died doble | Riesgo potencial |
| [FROST-RT-46](#frost-rt-46) | Metadatos de fase de los marcadores: «perfil» se ignora y una errata cae en silencio a la tabla aleatoria | Riesgo potencial |
| [FROST-RT-47](#frost-rt-47) | 1693 celdas de Ground apuntan a fuentes del TileSet que no existen; si el rectángulo de muros crece, pasan a ser navegables | Riesgo potencial |
| [FROST-RT-48](#frost-rt-48) | _comprobar_holgura acepta en silencio un cuerpo igual de ancho que la holgura (holgura cero), y con él vuelve el roce con esquinas | Mejora de calidad |
| [FROST-RT-51](#frost-rt-51) | El preset de Android instala, pero no sirve tal cual para Google Play (com.example, APK sin gradle, targetSdk de la plantilla, keystore de release vacío) | Riesgo potencial |


### Prioridad 5 · Opcional

| ID | Qué | Tipo |
|---|---|---|
| [FROST-RT-45](#frost-rt-45) | respawn_protection_seconds no se valida igual en World y en Player: INF anula la protección y NaN o negativos la apagan sin avisar | Mejora de calidad |
| [FROST-RT-49](#frost-rt-49) | El baker ignora la posición de las capas de tiles: si se desplazan, la malla deja de coincidir con los muros sin avisar | Mejora de calidad |
| [FROST-RT-50](#frost-rt-50) | World identifica al Player por su nombre «Player»; el respaldo por NodePath de la cámara está muerto para el Player | Mejora de calidad |
| [FROST-RT-52](#frost-rt-52) | El repath recalcula la ruta entera aunque el destino no haya cambiado (93-94 % de los repaths en Rutina) | Mejora de calidad |
| [FROST-RT-53](#frost-rt-53) | Sin interpolación de física ni tope de FPS: posible tirón y gasto extra en pantallas de 90/120 Hz | Mejora de calidad |
| [FROST-RT-54](#frost-rt-54) | Integración RT-16 × temporizador «listo» × víctima sin i-frames: todos los que te tienen encima golpean en el mismo fotograma al acabar la protección | Decisión de diseño discutible |
| [FROST-RT-55](#frost-rt-55) | Para el Capítulo 1: World concentra vida, checkpoints, spawn y validación, y el estado del checkpoint muere con la escena | Decisión de diseño discutible |


---

## H. Matriz de pruebas

Todas las pruebas se ejecutaron en copias aisladas del repositorio, en el scratchpad de la sesión. Ninguna se ejecutó con `--path` sobre el proyecto original.

| # | Qué se probó | Cómo | Resultado | Evidencia | ¿Requiere validación manual? |
|---|---|---|---|---|---|
| 1 | Regresión completa de Tests/ sobre la base 9da7ac6 | Godot 4.6.2 headless --fixed-fps 60, en copias aisladas de ARQ, PLY, CMB, IA, FIS, AND y RTI; las pruebas con Player se ejecutan como escena y hardening/nombres con -s | Todo en verde, salvo test_rt10 en headless (2 FAIL falsos) | Hardening 31/31, RT-06 29/29, RT-09 14/14, NAV 13/13, RT-02 4/4, RT-16 29/29, RT-04 16/16 (2 semillas), Alteración 12/12, roce PASS (0,33 / 0,30 s), nombres 7/7. RT-10: 8/2 en headless y 10/10 en ventana 16:9. | No |
| 2 | La prueba de RT-16 todavía puede fallar | test_rt16_respawn.tscn -- --proteccion=0 (PLY, RTI) | Detecta el bug sin protección | 9 PASS / 5 FAIL | No |
| 3 | FROST-RT-18: mecanismo del cooldown al salir y volver a entrar | cmb_reentrada (infectado clavado, Player entre 48 y 60 px con el joystick) y ref --caso=reentrada (teletransporte de 40 a 62 px) | El cooldown no limita nada | 18 golpes en 3 s (techo 4); 30 golpes en 3 s (techo 3) | No |
| 4 | FROST-RT-18 en persecución libre (re-ejecutado por el integrador) | rti_escenarios --caso=manada --patron=circulo, n=1 y n=4, Hostilidad y Adaptación, semillas 1-3, en mi copia | Exceso en todas las ejecuciones con este patrón. En la persecución libre de CMB (8 ejecuciones) y de la refutación (4) no apareció. | Hostilidad: 9/17/10 intervalos por debajo del cooldown, mínimo 0,033 s. Adaptación: 25/22/25, 157-163 golpes (techo 152). 1 Adaptación: 42 golpes (techo 38). | Sí |
| 5 | FROST-RT-19: apilamiento en persecución (re-ejecutado) | Tests/fis/fis_pila.tscn en mi copia (3 infectados en Persecución, Player inmortal); y ref --caso=pila para entender la discrepancia | Confirmado; la cifra de la refutación se explica por un infectado en Rutina | Hostilidad quieto: 1,8 px de media y 100 % a <10 px. Adaptación en círculo: 4,3 px. ref_pila: estados [0, 2, 2], par más cercano a 24,3 px de media. | No |
| 6 | FROST-RT-20: ¿se ve a los perseguidores encima del Player antes y después de la primera muerte? | Sonda nueva Tests/int/int_pila_visible.gd CON ventana real a 1280×720 (ANGLE / Intel HD 5500); recuento de píxeles negros en 120×120 px alrededor del Player y capturas PNG | Vida 1: una sola mancha encima del Player. Vida 2: los tres infectados prácticamente invisibles bajo el Player. | Player solo: 245 píxeles negros; vida 1 con la pila a 0,7-2,6 px: 1230; vida 2 con la pila a 1,0-2,8 px: 328. Capturas work/int_out/int_pila_v1.png e int_pila_v2.png. | Sí |
| 7 | FROST-RT-24: interacción entre los arreglos de RT-18 y RT-19 | Tres copias parcheadas con work/int_patch.py (A: distancia de contacto de 40 px; B: temporizador que corre siempre; AB: ambos) y rti manada instrumentado, 6 ejecuciones por variante | A sola empeora RT-18; B o AB lo eliminan; AB también resuelve el apilamiento | Intervalos por debajo del cooldown de Hostilidad: base 9/17/10 frente a A 12/23/11; Adaptación: 25/22/25 frente a 31/23/30. B y AB: 0. fis_pila con A: 68,6 px entre infectados. | No |
| 8 | Regresión con los arreglos combinados (AB) | test_rt16_respawn, test_rt02_ataque_sin_detectar y test_rt04_rendicion en la copia int_fixAB | Todo en verde | RT-16 29/29 (contacto a 3,02 s), RT-02 4/4, RT-04 16/16. No se re-ejecutaron test_roce_esquinas ni test_alteracion_investiga con el parche. | No |
| 9 | FROST-RT-21: joystick con pausa, escena liberada u ocultación | test_and_joystick y test_and_pausa (AND), arq_sondas (ARQ), rti --caso=joyrecarga y --caso=pausa (RTI), ref --caso=pausa con main en PAUSABLE o heredando ALWAYS (refutación) | Reproducido. Con la raíz de prueba en ALWAYS aparece un falso negativo. | 85,3 px en 30 fotogramas; 173,5-176,5 px en 1 s sin dedo; con ALWAYS: 0,0 px | Sí |
| 10 | FROST-RT-34: arranque de la navegación tras recargar la escena (re-ejecutado) | Tests/fis/fis_reload.tscn -- --cargas=3 en mi copia; FIS también con 60, 90 y 120 fps y fis_owner_root | La guardia se salta en las recargas | Cargas 2 y 3: destinos (0,0) MAL; 6 de 9 primeros destinos malos | No |
| 11 | FROST-RT-25: deriva de la Búsqueda (re-ejecutadas las dos sondas) | ia_audit_deriva (8 semillas, desde Spawn1) y ref --caso=busqueda (semillas 1-4, suelo abierto) en mi copia | Las dos reproducen sus cifras; la diferencia es el punto de partida | IA: 76 % (Hostilidad) y 72 % (Adaptación) fuera de vision_radius, máximo 822 px. Ref: 9-67 %, máximo 217-421 px. | No |
| 12 | Orden de dibujo e índices tras reaparecer (FROST-RT-22) | audit_ply_extra, arq_sondas, rti --caso=orden y --caso=dibujo con ventana, y mi sonda con ventana | Índice del Player 5 → 8; se dibuja encima | Capturas de RTI y del integrador | No |
| 13 | Perfiles con valores extremos (FROST-RT-32 y FROST-RT-33) | arq_sondas [perfil], cmb_perfil_invalido, ia_audit_extremos, rti --caso=cero/decneg/techo0 y ref --caso=techo0 | Golpe por fotograma, ataque apagado con NaN, avisos repetidos, oscilación de estados y techo 0 no respetado | 59-60 golpes/s; 1801 cambios de estado en 30 s; 180-181 de 181 fotogramas en ALERTA con salud 40 | No |
| 14 | Ciclo de vida extremo y checkpoints (FROST-RT-35, 36, 43, 45) | audit_ply_ciclo T1-T12 y audit_ply_escena (reload / change / queue_free en el fotograma de la muerte) | 14 PASS y 2 FAIL (T4 World fuera del árbol, T8 checkpoint sobrescrito). Las recargas de escena salen limpias. | T1: nodos 22→22, 0 huérfanos. T4: muerto=true, pending=false. T8: _checkpoint_activo = PlayerSpawn. | No |
| 15 | Final de la protección (FROST-RT-27 y FROST-RT-54) | audit_rt16_ventana (60 s) y rti --caso=rafaga_forzada / rafaga_natural | Muerte a los ~4,85 s si el jugador se queda quieto en el spawn; ráfaga sincronizada sólo forzada | Vida 2: primer daño a 3,02 s y muerte a 4,85 s. k=4: 100 de daño a 3,017 s. Natural: 0 de 9. | No |
| 16 | Barrido de cámara frente a la protección | audit_ply_camara y rti --caso=camara | No interfiere | Centrada en 0,47-0,67 s | No |
| 17 | Coste del horneado (FROST-RT-38) | arq_bake/arq_bake2, fis_horneado/fis_horneado2, test_and_micro y ref bake, con mapas sintéticos y _hornear real; CPU de escritorio | Crecimiento según el número de polígonos; fusionar obstrucciones no ayuda | Mapa real: 4 ms; 128²: 184-206 ms; 192²: 1,8 s; 256²: 9,9 s; fusionado: igual | Sí |
| 18 | Coste por fotograma con N infectados (FROST-RT-39) | ia_audit_rendimiento, test_and_perf, rti --caso=perf y arq_carga; tiempo de pared en headless | Cuadrático; la separación domina | N=20: 1,3-1,9 ms; N=80: 13 ms; sin separación, lineal; con el cono +1,66 ms | Sí |
| 19 | Textura de la base del joystick (FROST-RT-37) | get_dependencies y borrado o renombrado del jpeg con reimportación (ARQ, AND) | La base queda a 0×0 con ERROR | size=(0,0) frente a (360,360) | No |
| 20 | Contenido del paquete exportado | --export-pack Android y listado con load_resource_pack (ARQ, AND) | Sin Tests/; con placeholders huérfanos | 62 entradas; 261.912 bytes | No |
| 21 | Física y navegación (rutas, ticks, multitud, deslizamiento, rehorneado, huérfanas, offset, holgura 26, marcadores en el muro) | Batería Tests/fis/* (FIS) | Sólida en el mapa actual; fragilidades de datos y guardias | 3012 rutas con holgura de 26 px; penetración ≤0,45 px; radio 26 → roce de 1,50 s sin aviso; Spawn1 a 6 px de la malla | No |
| 22 | Reentrancia de HealthComponent (FROST-RT-44) | cmb_health_edge (-s) | died doble con un oyente reentrante en health_changed | «died emitida 2 veces» | No |
| 23 | Comportamiento en un Android real, GPU, APK firmado y pantallas de 90/120 Hz | No ejecutado: no hay dispositivo | Pendiente (tarea 5.5) | Headless no renderiza ni recibe eventos de Android | Sí |
| 24 | [Director] RT-18, mecanismo | Copia limpia work/director, sonda propia Tests/dir_verif.tscn. Un Hostilidad fijo en Alerta o más; el Player entra y sale del alcance cada 0,1 s durante 3 s. Godot 4.6.2 headless, 60 ticks fijos | CONFIRMADO | 15 golpes en 3 s, con un techo de 4 por cooldown; 14 intervalos por debajo del cooldown; mínimo 0,200 s | No |
| 25 | [Director] RT-18, juego libre | La misma sonda: 3 Hostilidad en Persecución y el Player corriendo en círculo de unos 55 px de radio con el joystick (InputManager), 8 s, semillas 1, 2 y 3 | CONFIRMADO | Intervalos por debajo del cooldown: 3, 6 y 6. Mínimo: 0,100, 0,133 y 0,200 s. El total de golpes (23-25) queda por debajo del techo (27), porque no siempre están en contacto | Sí: falta medir la frecuencia con un pulgar real en el teléfono |
| 26 | [Director] RT-19, apilamiento | La misma sonda: Player quieto y 3 Hostilidad en Persecución; se miden los segundos 3-5, sólo en fotogramas con los 3 persiguiendo | CONFIRMADO | 120 fotogramas válidos: par más cercano a 1,8 px de media y 1,8 px como mínimo; distancia al Player 1,8 px | Sí: comprobar a ojo en el teléfono, porque headless no renderiza |
| 27 | [Director] RT-34, efecto colateral | Al cargar main.tscn varias veces en la misma ejecución, consultar map_get_closest_point en cuanto _navigation_started está en true | CORROBORA RT-34 | Tras recargar, ningún punto del mapa respondía todavía; hicieron falta 10 fotogramas | No |
| 28 | [Director] Integridad del repositorio | Huellas sha1 de git diff + no rastreados y de todos los archivos de juego-zombies-2d (salvo .godot), git status, HEAD, stash, worktrees y búsqueda de archivos con fecha posterior a la línea base | INTACTO | 6ca661c3… y 43f5df5a… idénticas antes y después; HEAD 9da7ac6; 0 archivos nuevos o modificados | No |


---

## I. Conclusión del equipo

### Agente 1 · Arquitectura (ARQ)

La arquitectura es sana para el tamaño actual:

- Las dependencias forman un árbol sin ciclos y las señales suben de hijo a padre.
- Los Resources compartidos sólo se leen y las 16 referencias `uid://` resuelven bien.
- Toda la batería de pruebas pasa en su copia.

No hay fallos graves que afecten hoy al juego. Lo relevante son riesgos que aparecerán al crecer hacia el Capítulo 1:

- El vector del joystick sobrevive a un cambio de escena (RT-21).
- La textura de la base del joystick se carga desde la caché `.godot/imported` (RT-37).
- El horneado de la malla es síncrono y su coste crece más que el mapa (RT-38).

Señala además que falta un dueño del estado de partida y de los checkpoints entre escenas (RT-55).

### Agente 2 · Player y ciclo de vida (PLY)

El ciclo daño letal → muerte → reaparición → protección → cámara aguanta 15 muertes seguidas sin fugas, sin duplicados y sin referencias colgantes. Aguanta también dobles muertes en el mismo fotograma y cambiar o recargar la escena en el fotograma de la muerte. No encontró nada crítico ni alto.

Lo que encontró es bajo y casi todo futuro, y conviene saberlo antes de construir los checkpoints:

- El checkpoint se pisa en `_ready` (RT-36).
- Hay ventanas en las que la reaparición se pierde (RT-35).
- La protección lleva dos relojes (RT-43).

Hoy sólo afecta el orden de dibujo tras la primera muerte (RT-22). Morir en el propio spawn y quedarse quieto es una consecuencia aceptada de RT-16 (b) (RT-27).

### Agente 3 · Salud y combate (CMB)

El núcleo de salud está sólido: RA-01, RA-02, RA-04 y RT-01 resueltos (31/31). La protección (29/29) y la decisión 2-B (4/4) funcionan como se diseñaron.

Encontró el único fallo con efecto hoy en su área, **el cooldown que se salta al reentrar (RT-18)**. Lo reprodujo con el infectado fijo, pero no en sus 8 persecuciones libres. Él mismo avisa de que la tarea 4.1 definió el golpe inmediato al reentrar y de que hay que confirmarlo con el desarrollador.

### Agente 4 · IA de infectados (IA)

Con los tres perfiles actuales, la máquina de estados es robusta: no hay estados sin salida ni oscilaciones. RT-04 (d), 3-B y 2-B se cumplen, y FIX-NAV-01 no tiene consultas tempranas en la primera carga.

Hallazgos:

- Confirmó RT-18 de forma independiente.
- La Búsqueda deriva lejos del punto donde te perdió (RT-25). Es una decisión de diseño a discutir, porque el blueprint pide a la vez rondar el sitio y derivar por el mapa.
- El infectado vibra encima de un Player quieto (RT-23).
- Lo demás es fragilidad ante la calibración: perfiles sin validar, `max_estado = 0`, la calma de RT-04 y el margen de 4 px.

### Agente 5 · Física y navegación (FIS)

En el mapa actual, física y navegación son sólidas:

- Capas y máscaras cumplen la convención.
- No hay túneles a ninguna tasa de ticks.
- Las 3012 rutas existen con la holgura de diseño.
- El arreglo del roce con esquinas aguanta con 20 infectados.

El único fallo real de hoy es **el apilamiento en Persecución (RT-19)**. Además, FIX-NAV-01 queda parcial: se salta en las recargas de escena (RT-34), aunque hoy el juego no recarga.

### Agente 6 · Android y rendimiento (AND)

El área táctil y la exportación están sanas en lo que hace hoy el juego. Lo comprobó ejecutando:

- Multitáctil por índice correcto.
- Toques cancelados gestionados.
- Escalado correcto en 16:9, 4:3 y 1:1.
- `Tests/` fuera del paquete.

L-1, medido en PC: 20 infectados cuestan unos 1,6 ms por fotograma. El coste es cuadrático por la separación, y el dibujo del cono lo duplica si se activa. Lo latente es el joystick ante pausas y cambios de escena (RT-21) y el preset, que no se puede publicar en Play tal cual (RT-51).

### Agente 7 · Red team independiente (RTI)

Atacó sin ver a los demás. Los arreglos del lote 2 aguantan los límites:

- No se puede morir estando protegido.
- La muerte simultánea no duplica nada.
- El barrido de cámara (≤ 0,67 s) cabe en los 3 s de protección.

Reprodujo **RT-18 en juego libre** (hasta 7 golpes en 1 s con 4 Hostilidad) y confirmó con captura en ventana el orden de dibujo (RT-22).

### Agente 8 · Refutación cruzada (REF)

De 57 hallazgos no refutó ninguno del todo, pero fusionó 21 duplicados y bajó cuatro severidades:

- Textura del joystick, a BAJO.
- Horneado síncrono, a BAJO. Además refutó con medición la «solución barata» de fusionar obstrucciones.
- Separación O(N²), a BAJO.
- Deriva de la Búsqueda, a BAJO.

Aportó REF-01: una prueba de pausa mal montada da verde con el bug presente.

### Agente 9 · Auditor de integración (INT)

Consolidó 38 problemas distintos y resolvió las contradicciones volviendo a ejecutar las pruebas:

- RT-18 aparece en juego libre con el patrón de círculo y vuelta al centro (6 de 6 ejecuciones).
- RT-19 queda a 1,8 px; la sonda de la refutación incluía un infectado en Rutina.

Descubrió dos fallos de integración nuevos:

- **RT-20**: atacantes invisibles tras la primera muerte, confirmado con captura.
- **RT-24**: aplicar la distancia de contacto sin el arreglo del cooldown empeora RT-18.

Probó la combinación de ambos arreglos en copias parcheadas: los dos problemas se resuelven y RT-16, RT-02 y RT-04 siguen en verde.

### Veredicto consolidado del director

**PROJECT FROST está en buen estado para seguir hacia la tarea 5.5.** No hay nada bloqueante, crítico ni alto. Los arreglos anteriores aguantan una auditoría mucho más agresiva que la que los produjo.

**El único frente que merece un lote ya es el combate en grupo.** Tres defectos pequeños y baratos (RT-18, RT-19/23 y RT-22) se combinan en un fallo de juego visible: daño más rápido que el de la ficha y atacantes que no se ven. Recomiendo resolverlo **antes de calibrar en la 5.5**, porque si no se calibraría sobre una cadencia de daño que no es la del perfil. Hay que hacerlo en un solo commit y en el orden de la sección G, después de que decidas la regla de la tarea 4.1.

Lo demás, 34 hallazgos, son una **lista de control** para tres momentos:

- **Antes de la pausa, el game over o el cambio de zona:** RT-21, RT-34 y RT-35.
- **Antes de calibrar:** RT-32, RT-33, RT-41 y RT-42.
- **Al construir el Capítulo 1:** RT-36, RT-38, RT-40, RT-43, RT-47 y RT-49.

Ninguno justifica una refactorización hoy.

**Dónde discrepo o matizo respecto al integrador:**

1. **RT-18** no es sólo un bug: la regla «golpe inmediato al reentrar» se documentó y se verificó en la tarea 4.1. Es una decisión antigua que choca con el propósito del propio cooldown, y la decides tú.
2. **RT-21** mantiene la severidad MEDIO, pero hoy no afecta al juego.
3. **RT-31 / H-4:** la línea en blanco es tuya; no es un defecto.

**Límite honesto:** nada se ha medido en el teléfono. Rendimiento en ARM, GPU, APK firmado, tacto real, pantallas de 90/120 Hz y sensación de juego quedan para la 5.5 (Anexo 1).


---

## Anexo 1. Lo que no se pudo auditar

- Rendimiento real en el teléfono: CPU ARM, tiempo de física con 20 infectados, coste del horneado al cargar y memoria. Todas las cifras son de un PC de escritorio en headless.
- GPU, draw calls y coste de dibujo: headless no renderiza. Las únicas ejecuciones con ventana fueron capturas puntuales con ANGLE sobre Intel HD 5500.
- APK o AAB reales: no se generó, firmó ni instaló ningún paquete; sólo se exportó y listó un PCK. No se inspeccionó el contenido del keystore.
- Entrada táctil en Android real: barra de notificaciones con el dedo apoyado, ACTION_CANCEL de los gestos del sistema, zonas de gesto, muesca y multitáctil físico. Se simuló con Viewport.push_input.
- Sensación de juego: legibilidad del cono, de la vibración (FROST-RT-23), de la calma de RT-04(d) y de la protección sin señal visual. Sólo hay métricas numéricas y dos capturas.
- Pantallas de 90/120 Hz e interpolación de física (FROST-RT-53).
- Plantillas release frente a debug: con el keystore de release vacío, la build del teléfono es casi seguro debug.
- El mapa del Capítulo 1 no existe: pasillos estrechos, checkpoints reales, RT-08 y escalado de la deriva y del horneado sin medir sobre geometría real.
- Con los arreglos combinados de RT-18 y RT-19 no re-ejecuté test_roce_esquinas, test_alteracion_investiga, test_nav_arranque ni test_rt06/09 (sí RT-16, RT-02 y RT-04).
- Equilibrio de la reaparición con 15-20 infectados repartidos por el mapa (sólo se midieron 3-6 junto al spawn).
- docs/bitacora.md, docs/lore y el GDD definitivo (v1): sólo leídos por encima por los especialistas.

## Anexo 2. Contradicciones que quedan abiertas

- Frecuencia real de FROST-RT-18 en el teléfono. Con el patrón de RTI (círculo cerrado con vuelta al centro) el exceso aparece en el 100 % de mis ejecuciones. Con los patrones de CMB (8) y de la refutación (4) no aparece nunca. El mecanismo está confirmado, pero cuánto ocurre con un pulgar real en el joystick táctil y en el mapa del Capítulo 1 no se puede resolver en headless.
- Intención de diseño de la Búsqueda (FROST-RT-25). La magnitud quedó resuelta: depende del punto de partida. Lo que no se resuelve es si debe anclarse: los comentarios del código y el blueprint («rondando el sitio de tu error») apuntan a anclarla, y el mismo blueprint pide que los infectados «vayan derivando por el mapa». Decide el desarrollador.
- Severidad del horneado síncrono (FROST-RT-38): MEDIO según ARQ y FIS, BAJO según AND y la refutación. Depende del tamaño y la densidad de salas del mapa del Capítulo 1, que no existe. Lo dejo en BAJO hasta medirlo con ese mapa en el teléfono.
- FROST-RT-53 (tirones a 90/120 Hz) es una hipótesis que sólo se puede confirmar o descartar en un dispositivo de alta frecuencia.
- La variante de ARQ-02 en la que el jpeg se mueve desde el editor (la caché vieja funciona en local y falla en un clon limpio o en el APK) no se probó con el dock FileSystem real; AND la simuló a mano.

## Anexo 3. Duplicados y descartes

| ID de origen | Motivo |
|---|---|
| IA-02 | Duplicado de CMB-01 (FROST-RT-18), mismo defecto en infected.gd:881-896. Se conserva como evidencia su doble golpe en zigzag a 0,22 s. |
| RTI-01 | Duplicado de CMB-01 (FROST-RT-18). Su escenario de manada es el que reprodujo el exceso en juego libre en mi copia. |
| ARQ-01 | Duplicado de AND-01 (FROST-RT-21). Su conclusión de que la variante de pausa «no se reproduce» queda refutada: su sonda (arq_pausa.gd:3) ponía la raíz en PROCESS_MODE_ALWAYS. |
| RTI-02 | Duplicado de AND-01 (FROST-RT-21). |
| REF-01 | No es un hallazgo separado: se incorpora a la solución y al riesgo de regresión de FROST-RT-21 (la prueba de pausa debe montar main en PAUSABLE). |
| PLY-05 | Duplicado de ARQ-05 (FROST-RT-22). El cambio de orden de _physics_process que aporta es despreciable (1 fotograma). |
| RTI-03 | Duplicado de ARQ-05 (FROST-RT-22). Su captura con ventana sube la certeza a CONFIRMADO. |
| CMB-02 | Duplicado de ARQ-06 (FROST-RT-32). El caso NaN y la guarda de RT-14 se fusionan. |
| IA-04 | Duplicado de ARQ-06 (FROST-RT-32). Se fusionan la cláusula de la l.538 y el decaimiento negativo. |
| RTI-07 | Duplicado de ARQ-06 (FROST-RT-32). |
| PLY-03 | Duplicado de ARQ-08 (FROST-RT-43). Se fusionan los casos del Player congelado y del muerto protegido. |
| CMB-04 | Duplicado de ARQ-08 (FROST-RT-43). Se fusiona el descarte del objetivo fuera del grupo (infected.gd:836-839). |
| RTI-06 | Duplicado de ARQ-08 (FROST-RT-43). |
| IA-10 | Duplicado de ARQ-04 (FROST-RT-46). Aporta el caso de espacios finales (strip_edges). |
| FIS-06 | Duplicado de ARQ-09 (FROST-RT-47). Su «relacion_previos: ninguno» era incorrecto (deuda del GDD v2 y del roadmap). |
| IA-11 | Duplicado de ARQ-10 (FROST-RT-28). Se fusionan las líneas 677-678, 331-333 y 694-696. |
| RTI-04 | Duplicado de IA-05 (FROST-RT-33). |
| AND-02 | Duplicado de ARQ-02 (FROST-RT-37), bajado a BAJO porque el área táctil no depende de la textura. |
| FIS-05 | Duplicado de ARQ-03 (FROST-RT-38). Su solución «fusionar obstrucciones» queda REFUTADA por medición (ARQ y refutación: el tiempo apenas baja, la partición es idéntica). |
| AND-06 | Duplicado de ARQ-03 (FROST-RT-38). Sus cifras bajas se explican por el número de polígonos, no por el área. |
| AND-03 | Duplicado de IA-08 (FROST-RT-39). Se fusiona el dato de que el cono duplica el coste y la necesidad de medir con mostrar_vision=false. |
| RTI-09 | Duplicado de IA-08 (FROST-RT-39). Su parte de apilamiento pertenece a FIS-01 (FROST-RT-19). |
| RTI-05 (parte de marcadores) | Se fusiona en FIS-03 (FROST-RT-26); la parte «sin malla» se conserva como FROST-RT-40. |
| RTI caso «caliente» (_search_countdown conserva el valor tras set_profile) | No se reporta: el blueprint establece que un individuo nunca cambia de fase en juego. |
| AND caso A2 (tras recuperar el foco hay que levantar el dedo) | Es el comportamiento seguro decidido en RT-09; no es un bug. |
| ARQ-07 (subhipótesis: un nodo de diseño llamado «Player» se libera al arrancar) | Deducida del código y no ejecutada; queda como hipótesis dentro de FROST-RT-50, sin hallazgo propio. |

## Anexo 4. Dónde están las sondas y las copias

Todo está en `C:\Users\HERICK\AppData\Local\Temp\claude\s\796911329233\scratchpad\work\`, fuera del repositorio. Es temporal: un reinicio o una limpieza pueden borrarlo. Si el agente Fix quiere reutilizar alguna sonda como prueba oficial, hay que copiarla a `Tests/` con tu permiso.

| Carpeta | Qué contiene |
|---|---|
| `work\director` | Copia limpia del director y sonda `Tests/dir_verif.gd` (RT-18 y RT-19) |
| `work\arquitectura`, `arq_fresh`, `arq_tex`, `arq_out`, `arq_empty` | Sondas `arq_*` de arquitectura: InputManager, textura del joystick, horneado y exportación |
| `work\player-ciclo-vida` | Sondas de muerte, reaparición, checkpoints y protección |
| `work\health-combate` | `cmb_reentrada`, `cmb_health_edge` y `cmb_perfil_invalido` |
| `work\ia-infectados` | `ia_audit_*`: deriva de la Búsqueda, golpes, extremos de perfil y rendimiento |
| `work\fisica-navegacion` | `Tests/fis/`: `fis_pila` (apilamiento), `fis_reload` (FIX-NAV-01 al recargar) y monitores de roce |
| `work\android-rendimiento` | Sondas táctiles, de escalado, de exportación y de coste por fotograma |
| `work\red-team-indep` | `rti_escenarios` (manada en círculo, cámara, protección…) y capturas `rti_*.png` |
| `work\refutacion` | `Tests/ref/` (`ref.tscn`, `bake.tscn`) |
| `work\integracion` | `Tests/int/int_pila_visible` (captura de RT-20) y re-ejecuciones |
| `work\int_fixA`, `int_fixB`, `int_fixAB`, `int_patch.py`, `int_out` | Copias **parcheadas** sólo para medir las soluciones de RT-18 y RT-19. No son arreglos aplicados |

Comando tipo (siempre sobre una copia, nunca sobre el original):

```text
"C:\Users\HERICK\Desktop\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe" --headless --fixed-fps 60 --path <copia>\juego-zombies-2d res://Tests/<sonda>.tscn
```

