# PROJECT-FROST — Registro de Desarrollo (Dev Log)

Registro de decisiones de diseño, soluciones a problemas técnicos y convenciones del proyecto.

---

## 2026-06-03

### Movimiento del Jugador
* **Sistema:** Player Movement
* **Decisión:** Implementar `CharacterBody2D` y leer el movimiento en `_physics_process` usando `Input.get_vector()`.
* **Motivo:** Asegura un movimiento top-down uniforme en 8 direcciones con velocidad constante en diagonales. Prepara el terreno para el joystick virtual en Android.
* **Archivos:** [player.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/player.gd) | [player.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/player.tscn)
* **Configuración:** Controles WASD + Flechas. Velocidad base: `500.0 px/s`.

---

### Controlador de Cámara Modular (Diseño Inicial)
* **Sistema:** Camera Controller
* **Decisión:** Separar la cámara del nodo del jugador e instanciarla como hermano en la escena principal.
* **Motivo:** Desacoplar el comportamiento de la cámara del transform directo del jugador, facilitando efectos como zoom, screen shake y límites del mapa.
* **Archivos:** [camera_controller.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/camera_controller.gd) | [camera_controller.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/camera_controller.tscn) | [main.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/main.tscn)

---

## 2026-06-29

### Correcciones en la Cámara y Seguimiento

#### Problema 1: Bloqueo de Movimiento del Jugador
* **Síntoma:** El Player no se movía cuando la cámara estaba activa.
* **Causa Raíz:** La cámara estaba instanciada como hija del Player mientras su script intentaba posicionarla usando `global_position`. Esto generaba una referencia circular de transforms que anulaba el movimiento físico neto.
* **Solución:** Se extrajo la cámara para ser un nodo hermano del Player en [main.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/main.tscn).

#### Problema 2: Fallo de Asignación del Target (Cámara no seguía)
* **Síntoma:** La cámara se quedaba estática en el origen.
* **Causa Raíz:** La variable `@export var follow_target: Node2D` recibía un `NodePath` en el inspector del archivo `.tscn`, lo que causaba un fallo silencioso de asignación en runtime (dejando el target como `null`).
* **Solución:** Se cambió el export a `follow_target_path: NodePath` y se resolvió a nodo real en `_ready()` mediante `get_node()`.

#### Problema 3: Efecto Elástico o de "Resorte" (Rubber-Banding)
* **Síntoma:** Al desplazarse, el personaje se sentía amarrado y regresaba a la posición de origen.
* **Causa Raíz:** Conflicto de procesamiento entre la interpolación (`lerp`) manual hecha en `_process()` por código y la actualización del viewport del nodo `Camera2D` de Godot en C++.
* **Solución:** Se cambió la actualización de la cámara a `_physics_process()` para sincronizarla al frame exacto de las físicas del Player, delegando la interpolación al sistema nativo mediante `position_smoothing_enabled = true`.

---

## 2026-07-03

### Auditoría y Reparación de Referencias Rotas
* **Sistema:** Reorganización del Proyecto / Integridad de Recursos
* **Decisión:** Reparar y re-enlazar todas las dependencias y rutas rotas causadas por la reorganización de directorios sin alterar la lógica de juego ni eliminar los recursos duplicados.
* **Motivo:** Asegurar que el proyecto cargue y abra en Godot Engine 4.6 sin errores, permitiendo continuar con el flujo normal de desarrollo.
* **Archivos:** [main.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/main.tscn) | [player.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/player.tscn) | [camera_controller.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/Player/camera_controller.tscn) | [virtual_jostick.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/UI/virtual_jostick.tscn)
* **Correcciones Realizadas:**
  1. Se actualizó la ruta a `camera_controller.tscn` en `main.tscn` a `res://Scenes/Player/camera_controller.tscn`.
  2. Se corrigió el script de control en las escenas `player.tscn` (raíz y subcarpeta) a `res://Scripts/Player/player.gd`.
  3. Se corrigió el script de control de cámara a `res://Scripts/Player/camera_controller.gd`.
  4. Se corrigió el script en ambas escenas de `virtual_jostick.tscn` a `res://Scripts/UI/virtual_jostick.gd`.
  5. Se re-enlazó la textura `base_placeholder.jpeg` en `Scenes/UI/virtual_jostick.tscn` a la ubicación correcta en `res://Assets/Placeholders/Base_Placeholder.jpeg`. *(Nota del 2026-12-08, RT-28/RT-37: en realidad la base acabó cargando `circulo_negro_base_placeholder.jpeg` desde la caché `.godot/imported`; hoy la enlaza por uid, y `Base_Placeholder.jpeg`, que no usaba nadie, se ha borrado.)*

## 2026-07-04

### Joystick Virtual (Etapa 1: Estructura e Interacción Base)
* **Sistema:** Interfaz de Usuario / Controles Táctiles (Android)
* **Decisión:** Implementar detección de toque y arrastre del Stick usando `_gui_input` nativo en el script de control, acoplado al área del nodo.
* **Motivo:** Evita cálculos redundantes de colisiones o posiciones globales al delegar la detección al propio árbol de UI (Control), dejando listo el sistema para control multitáctil independiente en fases posteriores.
* **Archivos:** [virtual_jostick.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/UI/virtual_jostick.gd) | [virtual_jostick.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/virtual_jostick.tscn) | [project.godot](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/project.godot)
* **Correcciones Realizadas:**
  1. **Anclas y offsets de UI:** Se corrigieron valores corruptos en `virtual_jostick.tscn` que enviaban el joystick fuera de la pantalla. Se restablecieron a la esquina inferior izquierda.
  2. **Emulación táctil:** Habilitada la opción `pointing/emulate_touch_from_mouse` para simular toques de Android con el ratón de PC.
  3. **Error de RefCounted:** Corregido el error de herencia nativa provocado por el archivo `virtual_jostick.gd` vacío, inicializando el script correctamente con `extends Control`.

## 2026-07-22

### Joystick Virtual (Etapa 2: Límite Radial y Consolidación de Escenas)
* **Sistema:** Interfaz de Usuario / Controles Táctiles (Android)
* **Decisión:** 
  1. Implementar restricción de movimiento del Stick para mantenerlo dentro del radio del joystick usando `Vector2.limit_length()`.
  2. Exponer un parámetro exportable `@export_range` (`max_radius_ratio`) para ajustar el rango máximo de desplazamiento.
  3. Consolidar el árbol de escenas eliminando los duplicados obsoletos de la raíz de `Scenes/` y migrando las dependencias de `main.tscn` a las subcarpetas correctas (`Scenes/Player/` y `Scenes/UI/`).
* **Motivo:** Lograr una sensación de control táctil profesional evitando que el stick salga de la base visual. Resolver la ambigüedad y confusión de desarrollo provocada por las escenas huérfanas/duplicadas en la estructura de archivos.
* **Archivos:** [virtual_jostick.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/UI/virtual_jostick.gd) | [main.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/main.tscn) | [player.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/Player/player.tscn) | [virtual_jostick.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/UI/virtual_jostick.tscn)

---

### Joystick Virtual (Etapa 3: Integración y Desacoplamiento de Controles)
* **Sistema:** Entrada de Usuario / Arquitectura
* **Decisión:** Implementar un Autoload `InputManager` como intermediario neutro entre el emisor (`VirtualJoystick`) y el consumidor (`Player`).
* **Motivo:** Desacoplar la física del jugador de la interfaz gráfica y los métodos de captura específicos. Cumple con los principios de Responsabilidad Única (SRP) y Abierto/Cerrado (OCP).
* **Archivos:** [input_manager.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Core/input_manager.gd) | [player.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/player.gd) | [virtual_jostick.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/UI/virtual_jostick.gd)
* **Detalles y Correcciones:**
  1. **Simplificación Móvil (YAGNI):** Se removió el soporte de teclado redundante del InputManager, haciendo que responda estrictamente al joystick, confiando en la emulación de clic/toque en PC.
  2. **Resolución de Referencia a Autoload:** Se corrigió un bug donde el joystick verificaba la existencia del Autoload mediante `Engine.has_singleton("InputManager")`. Como los Autoloads no son singletons nativos de C++ sino nodos del árbol de escena, se removió la verificación para llamar al manager directamente, resolviendo el fallo de transmisión de datos.

---

## 2026-09-03

### Spawn Dinámico del Player (Instanciación desde World)
* **Sistema:** World / Ciclo de Vida del Player
* **Decisión:** Retirar el Player colocado a mano en `main.tscn` y hacer que `world.gd` lo instancie en `_ready()` a partir de `player.tscn`, posicionándolo sobre un `Marker2D` llamado `PlayerSpawn`.
* **Motivo:** El mundo pasa a ser el dueño del ciclo de vida del Player. El punto de aparición se vuelve un dato editable visualmente en el editor en lugar de una posición fija incrustada en la escena principal, lo que permite escalar a nuevos mundos y habitaciones sin duplicar el Player en cada escena.
* **Archivos:** [world.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/world.gd) | [world.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/World/world.tscn) | [main.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/main.tscn)
* **Detalles y Correcciones:**
  1. **Nueva carpeta `Scripts/World/`:** Creada para alojar `world.gd`, siguiendo la convención temática ya establecida (`Scripts/Player/`, `Scripts/UI/`, `Scripts/Core/`).
  2. **Posicionamiento con `global_position`:** El Player se coloca *después* de `add_child()` y usando `global_position` (no `position`), para que el spawn siga siendo correcto aunque `World` o `PlayerSpawn` reciban su propia transformación en el futuro.
  3. **Repunte del target de cámara:** Al mover el Player dentro de `World`, la ruta `follow_target_path` de `CameraController` pasó de `"../Player"` a `"../World/Player"`.
  4. **Orden de nodos en `main.tscn`:** `World` se movió al primer lugar, por delante de `CameraController`. Godot ejecuta `_ready()` de los hijos en orden de árbol, así que `World` debe crear al Player *antes* de que la cámara resuelva su `NodePath`; de lo contrario `get_node()` falla y deja la cámara sin objetivo.
  5. **Cambio de velocidad heredado:** El nodo manual sobrescribía `speed = 400.0`. Al instanciarse desde `player.tscn`, el Player ahora usa el valor por defecto de `player.gd` (`450.0`). Aceptado; el parámetro sigue siendo editable desde el script o el inspector.
* **Verificación:** Ejecutado en Godot 4.6.2 headless. Player creado en `World/Player` sobre las coordenadas exactas de `PlayerSpawn` (comprobado tanto en la posición heredada `(362, 179)` como tras reubicar el marcador a `(78, 701)` desde el editor); movimiento vía `InputManager` funcional; colisiones confirmadas (empujado 3s contra los muros norte y oeste, se detuvo con `is_on_wall: true` en lugar de atravesarlos); cámara con distancia `0.0` al Player; sin errores en consola.

---

## 2026-09-04

### Fondo del Mundo y Respaldo de la Documentación
* **Sistema:** Render / Cámara / Documentación
* **Decisión:**
  1. Definir `default_clear_color` en `#070d14` —el "negro profundo" de la paleta del GDD §07— para el área situada fuera del mapa.
  2. **Aplazar** la configuración de los límites de cámara hasta que exista el mapa del Capítulo 1.
  3. Incorporar al control de versiones la bitácora y el dev dashboard, que hasta ahora quedaban fuera del repositorio.
* **Motivo:** La cámara siempre se centra en el Player, así que al acercarse a cualquier muro encuadraba zonas sin tiles pintados y mostraba el gris por defecto de Godot, con aspecto de error. Había dos soluciones posibles: limitar la cámara con `set_map_limits()` o pintar el fondo. La habitación actual mide 1344 × 768 px contra un viewport de 1280 × 720, es decir **apenas 64 px de recorrido horizontal**; cualquier límite correcto dejaría la cámara prácticamente estática. Como el cuarto es provisional y el mapa del Capítulo 1 será mucho mayor, limitar hoy resolvería bien un problema que todavía no existe y a cambio congelaría la cámara. El color de fondo elimina el defecto visual **sin imponer ninguna restricción a la cámara** y sigue siendo válido cuando el mapa crezca. En cuanto a la documentación, sólo el GDD estaba versionado: el dashboard permanecía sin rastrear y la bitácora vivía en la carpeta de descargas, de modo que un fallo de disco se habría llevado ambos.
* **Archivos:** [project.godot](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/project.godot) | [bitacora.md](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/docs/bitacora.md) | [antesala_dev_dashboard.html](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/docs/gdd/antesala_dev_dashboard.html)
* **Detalles y Correcciones:**
  1. **Lectura del borde del mapa:** El área exterior deja de leerse como un fallo de render y pasa a leerse como oscuridad, coherente con el GDD §07 ("las zonas oscuras son más peligrosas") y con la ambientación de una base sin iluminar.
  2. **`set_map_limits()` sigue sin llamador** en `camera_controller.gd`. Se aplicará cuando el mapa del Capítulo 1 exista; como el rectángulo se calcularía con `get_used_rect()`, el código servirá para cualquier tamaño sin ajustar números a mano.
  3. **Ubicación de la documentación:** La bitácora se traslada a `docs/bitacora.md` y el dashboard pierde el sufijo de descarga duplicada de su nombre de archivo, ajustándose a la convención de minúsculas con guion bajo que ya usaba el GDD.
* **Verificación:** Godot 4.6.2 headless: `ProjectSettings` devuelve `#070d14` y `RenderingServer.get_default_clear_color()` confirma el mismo valor. `git ls-files docs` lista los tres documentos rastreados.

---

## 2026-09-06

### Limpieza del Suelo bajo los Muros (preparación para la navegación)
* **Sistema:** Mundo / Navegación
* **Decisión:** Borrar de la capa `Ground` las 123 celdas que quedaban pintadas debajo de los muros, de modo que la capa pase a significar "dónde se puede estar" y no "dónde pinté suelo".
* **Motivo:** En Godot la colisión y la navegación son **dos sistemas independientes que no se validan entre sí**. El navmesh se genera a partir de los tiles marcados como pisables, así que al añadir el polígono de navegación al tile de suelo la zona caminable habría cubierto también el área bajo los muros. La colisión seguiría intacta, de forma que el infectado no atravesaría la pared: calcularía una ruta que pasa por dentro del muro, caminaría hacia allí y se quedaría restregándose contra él. Es un fallo caro de diagnosticar porque la IA, la colisión y el mapa parecen correctos por separado. Con el suelo limpio el navmesh queda correcto por construcción, sin sistemas paralelos que mantener sincronizados.
* **Archivos:** [world.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/World/world.tscn)
* **Detalles y Correcciones:**
  1. **Sin impacto visual:** Se comprobó que el tile de muro `(1,0)` es totalmente opaco —1024 de 1024 píxeles—, así que ese suelo nunca fue visible. La colisión no se tocó: vive en la capa `Walls`.
  2. **Edición quirúrgica:** Se sustituyó únicamente la línea `tile_map_data` del nodo `Ground`, dejando el resto del archivo byte a byte idéntico. No se volvió a guardar la escena completa, para no alterar los `unique_id` ni el resto de propiedades.
  3. **Regla de dibujo para el mapa del Capítulo 1:** no pintar suelo bajo un muro **sólido y opaco**. Las rejas, cristales o paredes rotas sí lo necesitan, porque se ve a través de ellas.
  4. **Ventaja secundaria:** ocultar la capa `Walls` en el editor muestra ahora la zona caminable como una silueta, con los muros como agujeros. Es una vista de depuración gratuita para cualquier fallo de navegación futuro.
* **Verificación:** Godot 4.6.2 headless. `Ground` pasa de 2697 a 2574 celdas (123 borradas, aritmética cuadrada) y quedan **0 muros con suelo debajo**. Integridad de la escena confirmada: script en la raíz, `PlayerSpawn` en `(78, 701)`, ambos TileSet enlazados, 3 hijos. Regresión completa del juego: el Player aparece sobre el spawn, la cámara lo sigue y los muros siguen bloqueando con valores idénticos a los previos al cambio (izquierda 32,5 px frente a 32,46; abajo 18,0 frente a 18,01).

---

## 2026-09-09

### Navegación del Mundo, Velocidad del Player y GDD v2
* **Sistema:** Navegación / Player / Documentación
* **Decisión:**
  1. Añadir una capa de navegación al TileSet y pintar el polígono navegable en el tile de suelo `(0,0)`, dejando el tile de muro `(1,0)` sin polígono.
  2. Fijar la velocidad del Player en **180 px/s** (antes 450).
  3. Redactar un **GDD v2** como documento nuevo, sin modificar el v1.
* **Motivo:** El TileSet no tenía ninguna capa de navegación, así que un `NavigationAgent2D` no habría tenido por dónde caminar: es el prerrequisito duro de todo el sistema de infectados. Sobre la velocidad, las cifras del GDD v1 se escribieron antes de que existieran los tiles; con un jugador de 52 px sobre tiles de 32, 450 px/s equivalía a 14 tiles por segundo y arrastraba la sensación al terreno arcade. 180 px/s conserva las proporciones del v1 subiendo la escala ~1,5×. El GDD v2 se crea aparte porque el v1 es el documento fundacional del universo y no debe corregirse: manda el v1 en identidad y lore, y el v2 en diseño, técnica y negocio.
* **Archivos:** [Laboratory_tileset.tres](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Assets/Tiles/Laboratory_tileset.tres) | [player.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/player.gd) | [world.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/World/world.tscn) | [gdd_v2_antesala_2032.html](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/docs/gdd/gdd_v2_antesala_2032.html)
* **Detalles y Correcciones:**
  1. **Capa duplicada eliminada:** se crearon dos capas de navegación por error y se retiró la segunda, que quedaba vacía. Se comprobó antes que el polígono vivía en la capa 0.
  2. **UID restaurados a mano:** `ResourceSaver.save()` reescribió el `.tres` sin las líneas `uid://`, tanto la del propio recurso como la de la textura. Como `world.tscn` referencia el TileSet por UID, se restauraron ambas manualmente. **Conviene recordarlo antes de volver a guardar un recurso por código.**
  3. **`world.tscn` reserializado:** al cambiar el TileSet, Godot reescribió la línea `tile_map_data` de `Ground`. Verificado que no se perdió ni una celda: 2574 totales, 880 válidas, 1694 huérfanas y 0 muros con suelo debajo, idéntico a antes.
* **Verificación:** Godot 4.6.2. Polígono de 1024 px² sobre el tile `(0,0)` —el cuadrado completo— y tile de muro sin polígono. Agente de prueba sin lógica de IA: ruta de **51 puntos** de `(78, 701)` a `(1150, 120)`, recorrido real de **1289,6 px** frente a 1219,3 px en línea recta (rodea geometría), y **0,0 px de error** al llegar.

#### Lección: el mapa de navegación no está listo al arrancar
* **Síntoma:** Toda consulta de ruta devolvía vacío y `map_get_closest_point()` respondía `(0,0)` para cualquier punto, dando la impresión de que no existía superficie navegable.
* **Causa Raíz:** El servidor de navegación necesita varios fotogramas de física para sincronizar el mapa. Antes de eso responde `(0,0)`, que **parece «aquí no hay nada» cuando significa «todavía no sé dónde estás»**. La creencia extendida de que basta un fotograma es falsa: en este proyecto el mapa quedó operativo en el **fotograma 16**, y en hardware más lento pueden ser más.
* **Solución:** No contar fotogramas. Antes de la primera consulta, preguntar al mapa cuál es el punto navegable más cercano al agente: si devuelve la posición del propio agente, el mapa está listo; si devuelve `(0,0)`, todavía no. Esta regla debe aplicarse en el `infected.gd` del Hito 009.
* **Notas de diagnóstico:** dos falsas pistas costaron tiempo y quedan registradas para no repetirlas. `region_get_connections_count()` devolvía 0 y se interpretó como «regiones aisladas»: no lo eran, esa función cuenta otra cosa. Y `NavigationAgent2D` calcula la ruta de forma **asíncrona**, así que leer `get_current_navigation_path()` en el fotograma siguiente a asignar `target_position` devuelve vacío aunque todo esté bien.

---

## 2026-09-13

### Fase 1 — Bloque 1: El Cuerpo del Infectado (tareas 1.1 a 1.4)
* **Sistema:** Infectados / Navegación / Física
* **Decisión:**
  1. **1.1** — `infected.tscn` con `CharacterBody2D`, cápsula de radio 24 y alto 80, `Sprite2D` y `NavigationAgent2D`.
  2. **1.2** — Un **contenedor** `InfectedSpawns` en `world.tscn` con varios `Marker2D` dentro, y `world.gd` creando un infectado por cada hijo. No un marcador único.
  3. **1.3** — `infected.gd` con velocidad exportada de 220 px/s, espera a la sincronización del mapa, navegación hasta un punto fijo y recálculo de ruta escalonado.
  4. **1.4** — Capas de colisión repartidas (1 Mundo, 2 Player, 3 Infectados) y **repulsión suave** entre infectados en lugar de colisión física.
* **Motivo:** El contenedor se eligió porque el objetivo de densidad del GDD es de 4 a 10 infectados simultáneos, y un marcador único no puede darlo. Con él, **añadir un infectado al nivel es duplicar un `Marker2D` en el editor**: el código no se toca nunca más, ni para tres ni para veinte. Las capas se repartieron para que los infectados choquen con los muros pero atraviesen al jugador y entre sí — el daño irá por zona de detección, porque un enemigo que te empuja fuera de una puerta en plena huida se siente injusto. La repulsión se implementó a mano y no con la evitación del `NavigationAgent2D`: esa última cuesta más y hace que los infectados **se esquiven con cortesía**, que es tonalmente lo contrario de lo que pide el juego.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [infected.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/Infected/infected.tscn) | [world.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/world.gd) | [world.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/World/world.tscn) | [player.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/Player/player.tscn) | [project.godot](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/project.godot)
* **Detalles y Correcciones:**
  1. **Nombres legibles al instanciar:** `add_child(nodo)` bautizaba al segundo y al tercer infectado como `@CharacterBody2D@2` y `@CharacterBody2D@3`. Se pasó a `add_child(nodo, true)`, que genera `Infected`, `Infected2`, `Infected3`. No afecta al funcionamiento, pero hace el árbol legible al depurar — y en el teléfono eso importa.
  2. **Capas con nombre en `project.godot`:** el panel de colisión del editor deja de mostrar dieciséis casillas numeradas. Ojo con los valores: la capa 3 se escribe como `4`, porque son bits.
  3. **El destino es un `@export`:** los tres infectados comparten el mismo por defecto, así que convergen. Es un artefacto de la prueba, no del diseño; dando a cada marcador un destino distinto se separan.
  4. **Los números de separación son provisionales.** El radio de 48 px sale de la geometría (dos cápsulas de radio 24 se tocan ahí), pero la fuerza de 60 px/s está elegida a ojo y **hay que validarla en dispositivo**.
* **Verificación:** Godot 4.6.2 headless, cuatro pasadas.
  * **Aparición:** los tres infectados sobre sus marcadores, todos sobre suelo válido y sobre la malla de navegación, con su agente presente.
  * **Navegación:** rutas de 38, 20 y 35 puntos; recorridos de 945, 504 y 928 px hacia el objetivo. **Cero incursiones en celda de muro** comprobando la capa `Walls` bajo cada infectado en cada uno de 900 fotogramas.
  * **Recálculo escalonado:** 40 emisiones de `path_changed` en 10 segundos por infectado — exactamente 4 por segundo, frente a las 600 que habría con recálculo por fotograma. **Quince veces menos trabajo.** Las tres cuentas atrás medidas en el mismo instante daban valores distintos, confirmando el desfase.
  * **Capas y repulsión:** Player en capa 2, infectados en capa 4, ambos con máscara 1. Los tres llegan al destino (antes dos se quedaban a 60 y 47 px empujándose) y la distancia mínima entre ellos nunca bajó de 8 px.

#### Lección 1: corrección sobre el tiempo de sincronización de la navegación
* **Qué se creía:** la entrada del 6 de septiembre registró que el mapa de navegación tardaba **16 fotogramas** en estar operativo.
* **Qué es cierto:** esa medición se hizo con un arnés de pruebas que instanciaba el mundo dentro de otra escena. **En el juego real, cargado con normalidad, el mapa sincroniza en el fotograma 3.**
* **Por qué importa:** el número **cambia según el contexto y el dispositivo**, así que nunca debe estar escrito en el código. Esto valida por partida doble la decisión de no contar fotogramas.
* **Solución adoptada:** `NavigationServer2D.map_get_iteration_id()` vale 0 hasta la primera sincronización. Es una pregunta directa al servidor —*¿has sincronizado ya?*— en lugar de inferirlo de un síntoma, y evita por completo tener que interpretar el `(0,0)`.
* **Nota de diagnóstico:** Godot **emite un error explícito** en estos casos: `NavigationServer navigation map query failed because it was made before first map synchronization`. Durante la depuración del 9 de septiembre se filtró la salida de consola buscando sólo los `print` propios y ese mensaje se perdió — era exactamente el diagnóstico que costó seis intentos deducir. **No filtrar la consola cuando algo no funciona.**

#### Lección 2: el radio de llegada debe ser mayor que el de separación
* **Síntoma:** al llegar al destino, los infectados rebotaban en el sitio indefinidamente.
* **Causa Raíz:** la tolerancia de llegada del `NavigationAgent2D` es de 10 px por defecto y el radio de separación es de 48. El bucle: llego → la repulsión me empuja 20 o 30 px → ya estoy a más de 10 px → «no he llegado» → vuelvo a caminar → me empuja otra vez. Dos números peleándose, uno diciendo «acércate» y el otro «apártate».
* **Solución:** `target_desired_distance` se deriva del radio de separación (`separation_radius * 1.25`) en lugar de escribirse suelto, **para que la relación no se rompa sola** el día que se ajuste la separación.
* **Por qué importa más allá de esta prueba:** en el Bloque 2 el destino será el Player, y varios infectados rodeándolo habrían producido el mismo temblor permanente — mezclado con percepción, persecución y máquina de estados, y por tanto mucho más difícil de diagnosticar.
* **Verificación:** **0,0 px de movimiento** en los tres durante los últimos 10 segundos, con la navegación marcada como terminada y una distribución en corona alrededor del punto.

---

## 2026-09-14

### Fase 1 — Bloque 2: El Cerebro del Infectado (tareas 2.1 a 2.4)
* **Sistema:** Infectados / Percepción / Máquina de estados
* **Decisión:**
  1. **2.1** — Máquina de estados **plana**: un `enum` y un `match` en el mismo script. Rutina, Persecución y Búsqueda. Ni un nodo por estado, ni árbol de comportamiento, ni IA por utilidad.
  2. **2.2** — Detección por **distancia pura** a 224 px (siete tiles). Sin cono, sin línea de visión, sin detección de movimiento. Ve a través de las paredes a propósito.
  3. **2.3** — **Memoria de última posición conocida** con 8 segundos de insistencia, guardada como copia del `Vector2` y no como referencia al Player.
  4. **2.4** — Volver a la rutina **desde donde esté**, sin punto de origen al que regresar.
* **Motivo:** La máquina plana se eligió porque con tres o cuatro conductas un nodo por estado es más ceremonia que ayuda, y porque el blueprint ya prevé que la complejidad real viva en el **medidor de agitación** del Bloque 3, no en la estructura de estados. La detección tosca es deliberada: la gracia de este bloque es que **algo te persiga por primera vez**, y meter raycast y conos a la vez impide saber cuál de las dos piezas falla cuando algo se sienta mal. La memoria entra desde el primer día porque sin ella la IA sólo puede ser clarividente —sabe siempre dónde estás— o amnésica —te olvida al instante—, y **las dos rompen el sigilo**.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [player.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/player.gd)
* **Detalles y Correcciones:**
  1. **Perseguir no tiene llegada.** El plan original paraba al alcanzar la tolerancia del agente, que son 60 px: **dos cuerpos**. El infectado habría corrido hacia el jugador para quedarse plantado a dos pasos sin tocarlo nunca. Cada conducta declara ahora si se detiene al llegar; Búsqueda sí, Persecución no.
  2. **Un solo dato de memoria.** Memoria y destino de búsqueda son la misma cosa. Separarlos en dos campos habría roto en silencio la comprobación de llegada que 2.1 ya tenía funcionando.
  3. **Cambiar de estado ya no fuerza recálculo de ruta.** El jugador quieto en el borde del radio hace entrar y salir de persecución cada fotograma; forzar un recálculo en cada cambio son **60 por segundo en vez de 4**, exactamente el ×15 que la tarea 1.3.5 existía para evitar. El temporizador es la única autoridad.
  4. **Perder al Player estando en Persecución lleva a Búsqueda.** Persecución no tiene temporizador de salida: sin esta transición, que el Player desaparezca del árbol dejaba al infectado clavado para siempre.
  5. **El Player se localiza por grupo, nunca por referencia guardada.** `is_instance_valid()` devuelve `true` para un nodo sacado del árbol pero no liberado, y con él se leería una posición obsoleta. El grupo deja de contenerlo en cuanto sale del árbol. El coste —una consulta por infectado y fotograma— está muy por debajo del bucle que la separación ya paga contra todos los demás.
  6. **Eliminados `estado_inicial` y `target_point`.** Restos de 2.1. Arrancar en Persecución sin memoria escrita manda al infectado a `(0,0)`.
  7. **`search_duration` de 5 a 8 segundos**, que es el valor de la fila «Hostilidad» del GDD. Un número del código no debe contradecir al documento de diseño.
  8. **Un solo punto del script sabe que el Player existe.** Cuando llegue la línea de visión del Bloque 3, se toca ahí y en ningún otro sitio.
* **Verificación:** Godot 4.6.2 headless, **26 comprobaciones, 0 fallos**, sobre el mundo real cargado como escena.
  * **Arranque:** los tres infectados en Rutina, sin memoria y con **0,00 px** de movimiento durante 60 fotogramas.
  * **Persecución:** entra en Persecución al cruzar el radio y se planta a **1,7 px** del jugador — no a los 60 px de la tolerancia del agente, que es lo que habría pasado con el plan original.
  * **Memoria:** al perder al jugador, la memoria queda congelada a **1132 px** de su posición real. Recorre 143 px hasta el punto recordado y se rinde en **0,65 s por llegada**, no por agotar los 8 s.
  * **Coste del recálculo:** oscilando **120 veces en 2 segundos** en el borde del radio, se registraron **7 recálculos**. Sin control habrían sido 120.
  * **Player fuera del árbol:** sale de Persecución en 3 fotogramas en lugar de quedarse clavado.
  * `main.tscn` arranca limpio, 300 fotogramas, sin un solo error en consola.

#### Lección 3: revisar el plan sale más barato que revisar el código
* **Qué pasó:** antes de escribir una línea del Bloque 2, el plan pasó por tres revisiones independientes. Salieron **26 problemas**: 9 graves, 11 medios y 6 menores. Siete se corrigieron en el plan, cuatro se rechazaron por optimización prematura o por no pertenecer a este bloque, y el resto quedaron aplazados con un bloque concreto asignado.
* **Por qué importa:** los tres hallazgos graves de verdad —la persecución que se aparca, los dos campos de memoria y el recálculo forzado— **no los habría cazado ninguna prueba automática**. Ninguno rompe nada: los tres producen un juego que funciona y se siente mal. Eso sólo se detecta leyendo el plan o jugando mucho después.
* **El que faltó:** un octavo problema apareció **probando**, no revisando. Hasta el primer recálculo, el `target_position` del agente vale `(0,0)`, que no significa «la esquina del mapa» sino «todavía nada»; el infectado caminaba hacia ahí hasta un cuarto de segundo. Ahora no se mueve hasta tener ruta entregada, y esa pausa se lee como tiempo de reacción.
* **Trampa de verificación:** la primera versión de la prueba de arranque daba verde **recorriendo una lista vacía**. El `add_child` había fallado dentro de `_ready()` —el nodo raíz todavía estaba montando la escena— y no había infectados que comprobar. Corregido con una comprobación explícita de que existen los tres. **Una prueba que no puede fallar no es una prueba.**

#### Límite conocido: Búsqueda no es alcanzable jugando todavía
* **Qué pasa:** en la habitación actual, un rectángulo vacío, **no se puede despistar a un infectado**. El infectado va a 220 px/s y el jugador camina a 180, así que la distancia sólo puede encogerse; y aunque la línea de visión existiera, no hay nada tras lo que esconderse.
* **Los números:** la diagonal de la habitación son 1548 px, cruzarla entera lleva 8,6 s caminando, y en ese tiempo el infectado recorta 344 px. Aunque la detección se rompiera justo en el límite de los 224 px, alcanza al jugador antes de que llegue al otro extremo.
* **Estado real:** Búsqueda está construida y verificada, pero hoy **sólo se alcanza forzándola**. No es una mecánica jugable todavía.
* **Cuándo se levanta:** con la **línea de visión del Bloque 3**, que hace que un muro salve, y con el **correr a 320 px/s del Hito 010**, que permite abrir distancia. Está anotado como límite en el roadmap, no como pieza terminada.

---

## 2026-09-16

### Fase 1 — Bloque 3: Los Sentidos (tareas 3.0 y 3.1a)
* **Sistema:** Mundo / Infectados / Percepción
* **Decisión:**
  1. **3.0** — Tallar geometría interior en la habitación: un bloque macizo de 29 × 6 celdas, un pasillo norte de 3 celdas de alto con una entrada de 5, y una alcoba al fondo.
  2. **3.1a** — `_percibir()` pasa de dos preguntas a tres: existe el Player, está dentro del radio, y **hay una pared en medio**. Un rayo contra la capa 1, y sólo contra la capa 1.
* **Motivo:** El criterio de verificación del Bloque 3 es *«esconderte tras un muro te salva»*, y la habitación era un rectángulo vacío — 128 celdas de muro, **todas de perímetro, cero interiores**. No había nada tras lo que esconderse, así que ni la línea de visión ni el cono ni la detección por movimiento se podían verificar jugando. Se empieza por lo que no es inteligencia artificial, igual que el Paso 0 del blueprint. Sobre 3.1a: la tarea 2.2.2 dejó escrito que un solo punto del script sabe que el Player existe, precisamente para que este cambio cupiera en un sitio.
* **Archivos:** [world.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/World/world.tscn) | [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [player.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/Player/player.tscn)
* **Detalles y Correcciones:**
  1. **El mapa pasa a ser una U con un apéndice.** De 128 a 226 celdas de muro, 109 de ellas interiores, y 753 celdas pisables. No hay atajos: la **única** ruta entre la sala norte y la sala sur es el pasillo izquierdo. Cero suelo bajo muro, comprobado antes de seguir.
  2. **El hueco de 5 celdas del muro norte es deliberado.** Da a un pasillo estrecho con un infectado justo al otro lado de la pared: es el banco de pruebas de la línea de visión y a la vez terreno de juego.
  3. **La distancia se comprueba antes que el rayo.** Es el filtro barato: con el jugador fuera del radio no se lanza ni una consulta. Medido: **0 rayos en 300 fotogramas** a 800 px, y **exactamente uno por fotograma** dentro del radio.
  4. **La máscara es sólo la capa 1.** Si incluyera la 2, el infectado se cegaría contra el propio jugador al que apunta; si incluyera la 4, uno plantado delante de otro le taparía la vista al de atrás.
  5. **Consulta directa al espacio físico, sin nodo `RayCast2D`.** El objetivo se mueve, así que habría que reescribir su `target_position` cada fotograma de todas formas, y `force_raycast_update()` cuesta lo mismo. Un nodo menos por infectado, que en Android cuenta.
  6. **Desplazamiento de la cápsula del Player corregido a (0,0).** Estaba a (7,9) y se rechazó en la revisión del Bloque 2 por ser arte y no IA — pero al apuntar rayos al centro del cuerpo dejó de serlo. Verificado: el Player se detiene en **x = 58** contra el muro oeste (32 + radio 26) y en **y = 691,9** contra el sur (736 − semialtura 44). Exacto en los dos ejes.
  7. **Los dos rayos laterales (3.1b) quedan sin construir.** Se decidió un solo rayo al centro: la fantasía de asomarse sin que te vean la va a dar 3.3 con la detección por movimiento, que es una regla que el jugador controla, no una frontera invisible.
* **Verificación:** Godot 4.6.2 headless, sobre el mundo real cargado como escena.
  * **Par controlado:** sin muro a **208 px** detecta; con muro a **192,7 px** no detecta. Las dos dentro del radio de 224, así que lo único que cambia entre ellas es la pared.
  * **Los cuerpos no tapan:** tres infectados alineados a 100, 160 y 210 px del jugador — **los tres detectan**.
  * **La memoria se congela:** ve al jugador en (700, 176), se tapa, y la memoria se queda ahí mientras el jugador está realmente a **197 px**. Es la primera demostración de la memoria construida el 14 de septiembre.
  * **Tras la pared: 0,00 px de movimiento** en 3 s. A la vista: recorre 209 px y se planta a **1,0 px**.
  * `main.tscn`, 300 fotogramas: **2 líneas de salida en total**, cero errores, sin filtrar la consola.

---

### Bloque 1.5 — Rutas con holgura (el fallo que destapó el mapa de 3.0)
* **Sistema:** Navegación / Mundo
* **Decisión:** Dejar de generar la malla de navegación tile a tile y **hornear una sola malla para todo el mundo, encogida 26 px respecto a los muros**, en tiempo de ejecución al cargar el nivel. Y cambiar el cuerpo del infectado de cápsula 48 × 80 a **círculo de radio 24**.
* **Motivo:** Al probar 3.0 aparecieron infectados clavados en las esquinas. La causa no era percepción ni memoria: **la navegación de Godot calcula la ruta como si el agente fuera un punto sin cuerpo**, así que la ruta más corta sale pegada al filo del muro. Un cuerpo de 48 px de ancho que la sigue mete medio cuerpo en la pared, empuja en perpendicular exacta, y `move_and_slide()` no puede deslizar — deslizar consiste en restar la componente contra el muro, y si toda la velocidad va contra el muro lo que queda es cero. El infectado pide la misma dirección imposible para siempre.
* **Archivos:** [navigation_baker.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/navigation_baker.gd) | [world.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/World/world.tscn) | [world.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/world.gd) | [infected.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/Infected/infected.tscn)
* **Detalles y Correcciones:**
  1. **El diagnóstico se hizo descartando, no adivinando.** El radio del cuerpo **no** era la causa: con radio 14 en vez de 24 las rutas fallaban **en el mismo píxel y con el mismo decimal** (472,3 · 839,6 · 726,1). El post-proceso `EDGECENTERED` de Godot lo **empeoraba**. Y con memoria infinita se atascaba igual, así que tampoco era el olvido.
  2. **No era cosa de sitios estrechos, era cosa de esquinas.** También se clavaba en la esquina del bloque central, donde el pasillo mide 10 celdas de ancho — y esa esquina está en la única ruta que une las dos mitades del mapa.
  3. **Sólo se liberaba si el jugador caminaba hacia él.** Quieto: atascado. Alejándose: atascado. Acercándose: se libera en 8,6 s. Los dos casos que fallan son **esconderse y huir**, que son las dos únicas cosas que hace un jugador de sigilo — y quedarse quieto va a ser la mecánica defensiva principal a partir de 3.3.
  4. **Se hornea en ejecución, no en el editor.** El blueprint había descartado esta opción en su Decisión 1 porque *«exige volver a hornear tras cada cambio del mapa»*. Esa objeción deja de aplicar al medir el coste: **5,9 ms**. Se hornea en cada carga a partir de los tiles, así que el mapa sigue siendo la única fuente de verdad y **pintar una habitación nueva se hace exactamente igual que antes**.
  5. **La cápsula era un error de modelado para un juego cenital.** 48 px de ancho pero **80 de alto**: el horneado supone un agente circular, así que 26 px de holgura sobraban a los lados y faltaban arriba y abajo. En el pasillo norte la malla dejaba 44 px de franja pero el cuerpo sólo cabía en 16, y se pasaba el trayecto rozando. **Ruta 1: de 15,70 s a 5,77 s**, con un mínimo teórico de 5,8. De regalo, `separation_radius = 48` pasa a ser *exactamente* «dos cuerpos que se tocan» en vez de una aproximación.
  6. **Tres guardias nuevos**, porque el fallo era silencioso por naturaleza: `world.gd` compara el cuerpo real de cada infectado contra la holgura de la malla y avisa si no cabe (y a una cápsula le pide su semieje mayor, no su radio); `infected.gd` avisa si `vision_mask` está a 0; y el baker avisa si la navegación por tile sigue encendida y hay dos superficies superpuestas.
  7. **La capa de navegación del TileSet se conserva, apagada.** Editar ese polígono ya no tiene ningún efecto. Se deja documentado en la cabecera del baker en vez de borrarlo, para no quemar el camino de vuelta mientras 1.5 no se haya jugado.
* **Verificación:** **23 comprobaciones, 0 fallos.**
  * **Rutas: de 1/4 a 7/7.** Ruta 1 en 5,77 s (mínimo teórico 5,8), la arteria norte↔sur en 8,35 s, y los dos casos que nunca se soltaban —jugador quieto y jugador alejándose— en 5,75 s y 7,17 s.
  * **Holgura:** 420 rutas y 754 puntos intermedios, **ninguno a menos de 26 px de un muro**; el peor a 36,6. Antes, el punto que atascaba estaba a **0 px**.
  * **Conectividad: 753/753 celdas** alcanzables desde el spawn del Player. Encoger 26 px no aisló ni el pasillo de 3 celdas ni la alcoba.
  * **Regresión:** cero incursiones en celda de muro con los tres infectados navegando 900 fotogramas, y las 10 comprobaciones de 3.1a otra vez en verde.
  * **Polígonos de navegación: de 136 a 7**, lo que abarata cada consulta de ruta justo donde hará falta en las oleadas del Bloque 5.

#### Lección 4: una ruta correcta no es lo mismo que una ruta recorrible
* **Qué pasó:** Este fallo llevaba ahí desde el Bloque 1 y ninguna de las verificaciones anteriores podía cazarlo, aunque las dos estaban bien hechas.
* **Por qué no lo cazaron:** La del 9 de septiembre —*51 puntos de ruta, 1289,6 px, 0,0 px de error*— se hizo con **un agente de prueba sin cuerpo**. Midió si la ruta es correcta, que es una pregunta distinta de si el cuerpo puede recorrerla. Y la del Bloque 1 midió *«cero incursiones en celda de muro»*, que es literalmente **la pregunta contraria**: aquí el problema no es que entre en la pared, es que **no entra y por eso se para**.
* **Y lo que lo mantuvo invisible:** la habitación era un rectángulo vacío. **Sin esquinas interiores, ninguna ruta tenía por qué pegarse a un filo.** El fallo no apareció porque el mapa de 3.0 lo creara, sino porque fue el primer mapa capaz de revelarlo.
* **La regla que queda:** cuando se valide navegación, el agente de prueba tiene que tener **el mismo cuerpo** que quien va a recorrerla. Un punto sin cuerpo pasa por sitios que no existen.

#### Lección 5: un ajuste de depuración que apaga un sistema tiene que gritar
* **Síntoma:** La batería de regresión dio tres fallos de línea de visión. El rayo funcionaba perfectamente —se comprobó que choca con el muro en (652, 32)— pero se lanzaba con **máscara 0**, que no choca con nada.
* **Causa Raíz:** `vision_mask` se había dejado a 0 para probar el pasillo. Un cero ahí **apaga la subetapa 3.1 entera sin un error, sin un aviso y sin ningún síntoma visible** salvo que los infectados vuelvan a ver a través de las paredes — que es exactamente lo que se estaba probando.
* **Solución:** `infected.gd` avisa por consola al nacer si la máscara está a 0. En la prueba de los guardias, el aviso saltó **en el primer arranque** y señaló el problema en dos segundos.
* **Por qué importa más allá de este caso:** los tres números nuevos que introduce el 1.5 —holgura de malla, radio del cuerpo, máscara de visión— fallan todos **hacia el silencio**. Ninguno rompe nada; los tres producen un juego que funciona y se siente mal. Por eso los tres guardias, y por eso los tres avisan al arrancar y no cuando ya es tarde.
* **Nota de coordinación:** el cambio se perdió dos veces porque Godot estaba abierto con el script en su editor y volcó su buffer encima. **Con Godot abierto, un `.gd` editado desde fuera puede revertirse sin avisar.**

#### Límite conocido: 3.1b sin construir y el Player sigue en cápsula
* **3.1b** —los dos rayos laterales que miden la silueta real en vez del centro— está diseñado y decidido, pero no escrito. Con un solo rayo al centro hay una franja de ±26 px en la que lo que ves en pantalla y lo que el infectado sabe no coinciden.
* **El Player conserva su cápsula de 52 × 88.** No navega, así que no le afecta este fallo — pero el pasillo norte mide 96 px de alto y eso le deja **8 px de margen** para maniobrar. Con un círculo de radio 26 serían 44.

---

## 2026-09-18

### Fase 1 — Bloque 3: tarea 3.1b (los dos rayos laterales)
* **Sistema:** Infectados / Percepción / Player
* **Decisión:**
  1. La visión pasa de un rayo a tres: uno al centro y **dos a los costados del cuerpo del jugador**, perpendiculares a la línea que los une. Los costados sólo se lanzan si el del centro falla.
  2. Una perilla única, `silueta_factor` de 0 a 1, que **arranca en 0** — o sea, en el comportamiento de un solo rayo.
  3. `player.gd` gana un método público `media_silueta()`, y el cuerpo del Player pasa de cápsula 52 × 88 a **círculo de radio 26**.
* **Motivo:** Con un solo rayo al centro hay una franja de ±26 px —casi un tile— en la que medio cuerpo del jugador está a la vista y el infectado dice que no lo ve. El problema no es la precisión: es que la regla de estar escondido pasa a ser *«mi centro está tapado»*, y **el centro no se dibuja en ninguna parte**. No se puede ver, ni apuntar, ni aprender: es suerte, no habilidad. Con tres rayos la regla pasa a ser «todo mi cuerpo está tapado», que es la que cualquiera asume y la única comprobable mirando la pantalla. Arranca apagado porque la fantasía de asomarse sin ser visto la va a dar **3.3 con la detección por movimiento**, que sí es una regla que el jugador controla.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [player.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/player.gd) | [player.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/Player/player.tscn)
* **Detalles y Correcciones:**
  1. **El rayo del centro corta y decide solo.** Si llega, no se lanza nada más. Persiguiéndote estás a la vista, así que el caso normal —y el único que importará con veinte infectados— **sigue costando un rayo** aunque los costados estén encendidos. Medido: 0 rayos fuera del radio, 1 a la vista con el factor a 1, y 3 sólo cuando estás tapado del todo.
  2. **Los costados salen perpendiculares a la línea de visión**, no fijos a los lados de la pantalla. Si fueran fijos, al mirarte desde arriba los dos caerían uno detrás del otro y no medirían nada.
  3. **El ancho se le pregunta al Player, no se copia.** Un número escrito en `infected.gd` sería un cuarto valor capaz de desincronizarse en silencio el día que el cuerpo cambie de tamaño. Por eso `silueta_factor` es un factor y no una medida en píxeles.
  4. **La cápsula del Player era el mismo error de modelado que la del infectado.** 52 de ancho pero 88 de alto: visto desde el norte mide 52 y visto desde el este mide 88, **casi el doble**, así que un solo número no puede describir su silueta. En cenital la forma de colisión es la huella en el suelo, no la silueta del sprite. Con el círculo, la media silueta vale 26 desde cualquier dirección.
  5. **Y de regalo, el pasillo norte.** Mide 96 px de alto; la cápsula de 88 dejaba **8 px** de margen y cualquier roce frenaba. El círculo deja **44**. Medido: lo cruza a 360,0 px en 2 s —velocidad de diseño exacta— incluso pegado al techo.
  6. **`search_duration` devuelto a 8.0.** Se había quedado en 10000 de una prueba y se coló en el commit del 16 de septiembre. Con ese valor el infectado seguía rindiéndose al llegar al punto recordado, que es la salida habitual, pero perdía el techo de tiempo para cuando no consigue llegar.
* **Verificación:** **40 comprobaciones, 0 fallos**, repartidas en las tres baterías nuevas.
  * **La prueba A/B de los costados:** barriendo 91 posiciones alrededor de la esquina del bloque central, **34 pasan de oculto a visto** al encender los costados, y 5 ya se veían con el rayo del centro. Esa es la franja que hoy es invisible para el infectado.
  * **Y una que nunca saltó:** añadir costados **jamás quita visión**. Si algún día la quita, la perpendicular está mal.
  * **Coste en rayos:** 0,00 fuera del radio · 1,00 a la vista con factor 0 · **1,00 a la vista con factor 1** · 3,00 tapado del todo con factor 1.
  * **El Player redondo:** se para en x = 58 contra el muro oeste (32 + 26) y en y = 710 contra el sur (736 − 26), donde la cápsula se paraba en 691,9.
  * **Regresión:** con el factor a 0 las comprobaciones de 3.1a dan idéntico, así que es un no-op de verdad. Y `main.tscn`, 300 fotogramas: 2 líneas de salida, cero avisos.

---

### Decisión de arquitectura: las pruebas se versionan en `Tests/`
* **Sistema:** Estructura del proyecto
* **Decisión:** Crear `juego-zombies-2d/Tests/` con cuatro guiones —`test_base.gd`, `test_player.gd`, `test_perception.gd` y `test_navigation.gd`— más un `README.md`, y declarar la carpeta en `AGENT.md`.
* **Motivo:** Hasta hoy las pruebas se escribían, se ejecutaban y se borraban. Las 26 comprobaciones del Bloque 2, las 23 del Bloque 1.5 y las 10 de 3.1a quedaron en este documento como **números que ya no se pueden repetir**: si algo rompiera la percepción mañana, nada lo notaría. La que más valor tiene a largo plazo es la de **holgura de ruta**: mide que ningún punto de ruta quede a menos de 26 px de un muro, que es exactamente lo que habría cazado el fallo de las esquinas el primer día en vez de tras varios días de depuración.
* **Archivos:** [Tests/](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests) | [AGENT.md](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/AGENT.md)
* **Detalles y Correcciones:**
  1. **Se ejecutan contra el mundo real cargado como escena**, nunca contra un montaje aparte. Es la lección del 13 de septiembre: medir a través de un arnés que instanciaba el mundo dentro de otra escena dio 16 fotogramas de sincronización cuando en el juego real son 3, y esa cifra falsa estuvo escrita aquí durante días.
  2. **Cada batería sale con código 1 si algo falla**, así que valen encadenadas y no sólo a ojo.
  3. **`navigation_baker.gd` se queda en `Scripts/World/`.** Es código de producción: sin él el mundo no tiene malla de navegación, y ponerlo en `Tests/` diría algo falso sobre lo que es. La regla de la carpeta queda escrita en `AGENT.md`: sólo código de prueba, nada que el juego necesite para funcionar.
  4. **Las pruebas llevan coordenadas del mapa escritas a mano** —(640, 176), (656, −16), la esquina del bloque—. Si el mapa se reforma hay que revisarlas: una prueba que mide otra cosa es peor que no tenerla.
  5. **Reparto:** 461 líneas de prueba contra 334 de producción. Es normal a esta escala, pero conviene mirarlo de vez en cuando.
* **Verificación:** Las tres baterías en verde de forma independiente: **Player 9/9**, **Percepción 18/18**, **Navegación 13/13**. La de navegación tarda unos 60 s porque recorre las siete rutas con el cuerpo de verdad; las otras dos, unos 10 s.

#### Pendiente antes del export a Android
`Tests/` entraría en el paquete. Hay que excluirla en los ajustes de exportación cuando exista `export_presets.cfg` — tarea 0.2 del roadmap, que sigue abierta.

---

### Fase 1 — Bloque 3: tarea 3.2 (el cono de visión)
* **Sistema:** Infectados / Percepción
* **Decisión:**
  1. **3.2a** — El infectado gana una **mirada**: un vector propio que persiste al pararse, gira a velocidad limitada, y persiguiendo apunta al objetivo en vez de a la marcha.
  2. **3.2b** — La detección pasa de un círculo a **(dentro del cono de 120° Y a menos de 224 px) O (a menos de 64 px, mire donde mire)**, y en los dos casos con línea de visión limpia.
* **Motivo:** Hasta ahora te detectaba igual de bien por delante que por detrás, así que acercarse nunca era una decisión. El cono deja que lo rodees a distancia; el alcance corto de 360° impide que pegarse a su espalda salga gratis. Ancho a propósito —120° y no 60— porque en un cenital táctil no hay forma clara de leer hacia dónde mira un sprite pequeño, y un cono estrecho se sentiría injusto. La mirada tuvo que construirse antes: **en el código no existía el concepto de hacia dónde mira**, y sin él el cono no tenía eje.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd)
* **Detalles y Correcciones:**
  1. **La mirada no se deduce de la velocidad en el momento.** Si se dedujera, al pararse la velocidad valdría cero y quedaría indefinida y temblorosa. Es un dato propio que persiste, y arranca encarando hacia abajo.
  2. **Sigue al rumbo, no a la velocidad final.** El rumbo se guarda antes de sumar la repulsión entre infectados, así que un codazo de un compañero no le gira la cabeza. De paso ahorró un umbral exportado que habría hecho falta para filtrar los empujones: el problema desaparece en vez de parchearse.
  3. **Persiguiendo mira a su objetivo y no a su marcha.** Si mirase hacia donde camina, al rodear un obstáculo el jugador le saldría fuera del cono, lo perdería, lo recuperaría al fotograma siguiente, y habría un parpadeo permanente entre Persecución y Búsqueda. Persiguiéndote te mira: sólo un muro te salva.
  4. **El giro va limitado a 120°/s**, tres segundos por vuelta completa, ajustado jugando desde los 360 de partida. Girar de golpe es ilegible: el jugador no podría anticipar hacia dónde va a mirar, y con el cono eso se convierte en detecciones que se sienten arbitrarias.
  5. **El alcance corto sigue siendo vista, no un sexto sentido.** Una pared lo corta igual. Se comprobó colocando al jugador dentro del muro, porque con 32 px de roca y cuerpos de 48 es geométricamente imposible estar a menos de 64 px al otro lado sin solaparse.
  6. **La geometría se comprueba antes que el rayo.** El cono es una comparación de ángulo y filtra lo que está a la espalda, así que con el cono estrecho se lanzan **menos** rayos que antes, no más.
  7. **`detection_radius` pasa a `vision_radius`.** Con dos radios en juego, «el radio de detección» dejaba de identificar a ninguno.
  8. **Se construyó con el cono apagado.** `vision_angle` arrancó en 360 —que abarca todo y reproduce el comportamiento anterior— para poder montar la mirada y el cono sin cambiar nada del juego hasta tenerlos verificados. Se encendió a 120 después de jugarlo.
* **Verificación:** Con el cono activo, **15 comprobaciones, 0 fallos**.
  * **El cono mide lo que dice:** 24 posiciones repartidas en corona alrededor del infectado. Con el cono abierto ve las 24; **a 120° ve exactamente 8**, que es el tercio que 120° de 360 tiene que dar. Las muestras van desplazadas 7,5° para que ninguna caiga justo en el borde.
  * **Encarándote a 208 px te ve; de espaldas a la misma distancia, no. De espaldas a 50 px, sí** — por el alcance corto.
  * **El giro:** pidiéndole media vuelta de golpe gira exactamente su ración de un fotograma, medida llamando a la función con un delta conocido en vez de simulando.
  * **La mirada persiste:** 4 s parado sin moverse ni un grado. Y tres infectados apartándose a codazos no cambian de mirada ni uno.
  * `main.tscn`, 300 fotogramas: 2 líneas de salida, cero avisos.

---

### Decisión de arquitectura: se retira `Tests/` y el proyecto queda limpio
* **Sistema:** Estructura del proyecto
* **Decisión:** Eliminar `juego-zombies-2d/Tests/` y su declaración en `AGENT.md`, y retirar del código de producción todo el andamiaje de depuración: el dibujo del cono, su interruptor `mostrar_vision` y la llamada al redibujado.
* **Motivo:** Dejar el proyecto con **sólo lo que el juego necesita para funcionar**. `juego-zombies-2d/` queda en `Assets`, `Scenes`, `Scripts` y `project.godot`, sin una línea que exista para probar o para mirar.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [AGENT.md](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/AGENT.md)
* **Detalles y Correcciones:**
  1. **Las pruebas se usaron para validar su propia retirada.** Antes de borrarlas se pasó el código ya limpio por ellas, y ahí salió el dato más interesante de la decisión: **encender el cono invalidó cuatro comprobaciones que el día anterior eran correctas**. No fallaba el juego — fallaban las pruebas, escritas cuando el infectado veía en redondo y el giro era el doble de rápido. Es exactamente el coste de mantenimiento que se había anotado al versionarlas, cobrado a las veinticuatro horas.
  2. **Lo que se pierde, dicho claro:** las 54 comprobaciones dejan de poder repetirse. Cuando llegue el mapa del Capítulo 1 —que es justo lo que puede volver a romper la navegación— habrá que reescribir la comprobación de holgura de ruta en vez de ejecutarla. Quedan en el historial de git, recuperables.
  3. **El andamiaje de depuración también sale.** El dibujo del cono hizo falta para verificar 3.2 —el sprite es un círculo y no delata nada— pero es código que existe para mirar, no para jugar. Cuando 3.3 lo vuelva a necesitar, se vuelve a añadir temporalmente.
  4. **Los tres guardias se quedan.** No son código de prueba: avisan por consola cuando dos números de archivos distintos se desincronizan, y eso protege al juego en ejecución, no a la verificación.
* **Verificación:** Con el código ya limpio y el cono encendido, **15 comprobaciones en verde** sobre el mundo real: percepción encarando y de espaldas, el alcance corto, la memoria congelándose, los cuerpos que no tapan, y la persecución de extremo a extremo. Después se retiró también ese guion. La consola del juego real sigue dando 2 líneas y cero avisos.

---

## 2026-09-21

### Fase 1 — Bloque 3: Tarea 3.3 (Sigilo y Detección por Movimiento)
* **Sistema:** Infectados / Percepción / Sigilo
* **Decisión:**
  1. Ignorar por completo al jugador en `_percibir()` si no se está moviendo físicamente y está fuera del radio a quemarropa (`close_radius`).
  2. Subir `silueta_factor` a `1.0` por defecto, activando los rayos de visión laterales.
* **Motivo:** La inmovilidad como mecánica defensiva. Si el infectado no ve tu movimiento y estás lo suficientemente lejos, pasas desapercibido incluso dentro de su cono de visión. Además, al forzar `silueta_factor` a 1.0, se requieren coberturas completas (asomarse revela al jugador), lo que fomenta el sigilo táctico y recompensa el posicionamiento correcto.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd)
* **Detalles y Correcciones:**
  1. **Velocidad como prueba de movimiento.** En lugar de añadir variables booleanas al jugador, el infectado consulta `jugador.velocity.length_squared() > 0.001` asegurando que cualquier inmovilidad física real sirva como defensa.
  2. **El peligro a quemarropa se mantiene.** Si la distancia es menor a `close_radius` (64 px), la inmovilidad no salva al jugador.
  3. **Comprobación barata.** Esta verificación ocurre inmediatamente después de obtener la distancia, descartando el resto de validaciones costosas (raycasts, ángulos del cono) cuando el jugador cumple los requisitos del sigilo.
* **Verificación:** Jugador inmóvil a más de 64 px dentro del cono: no detectado. Jugador se mueve ligeramente: detectado. Jugador inmóvil a menos de 64 px: detectado.

---

### Fase 1 — Bloque 3: Tarea 3.4 (Medidor de Agitación y Alerta)
* **Sistema:** Infectados / IA / Máquina de Estados
* **Decisión:**
  1. Implementar `agitacion` (de 0.0 a 1.0) como motor de transiciones, con un decaimiento automático de 0.1/s por defecto.
  2. Sustituir transiciones directas por comprobaciones contra el medidor.
  3. Añadir el estado `ALERTA`.
* **Motivo:** Evitar la oscilación rápida de estados (intermitencia Persecución/Búsqueda) cuando el jugador entra y sale de la detección. El decaimiento ofrece histéresis natural: la aguja debe vaciarse para abandonar el estado de sospecha, haciendo al infectado más persistente y "humano".
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd)
* **Detalles y Correcciones:**
  1. **Subida instantánea.** Ver al jugador moviéndose dispara la agitación a `1.0`.
  2. **Alerta como estado intermedio.** Si la agitación baja de `1.0` pero sigue por encima de `0.0`, el infectado investiga la última posición conocida a una velocidad reducida (`alert_speed = 120.0`).
  3. **El tiempo manda.** Durante `BUSQUEDA`, el decaimiento sigue operando; al terminar los 8s, la agitación dicta el siguiente estado fluidamente (`ALERTA` o `RUTINA`).
* **Verificación:** Jugador detectado dispara persecución. Al perder visión, se pasa a búsqueda. Transcurridos los segundos de búsqueda, si resta agitación, el infectado adopta `ALERTA` y camina despacio, hasta que se agota el medidor y vuelve a `RUTINA`.

---

### Fase 1 — Bloque 4: Tarea 4.1 (Daño por Proximidad y Cooldown del Infectado)
* **Sistema:** Infectados / Combate / Salud y Daño
* **Decisión:**
  1. Integración de `AttackArea` (`Area2D`) en `infected.tscn` con forma circular de 28 px de radio, detectando la capa 2 (`Player`) con `collision_layer = 0` y `monitorable = false`.
  2. Implementar `@export var damage_amount: float = 25.0` y `@export var attack_cooldown: float = 1.0` en `infected.gd`.
  3. Aplicar daño inmediato al entrar en contacto con el Player y de forma periódica cada 1.0 s mientras permanezca dentro.
  4. Desacoplamiento total: el infectado delega el daño en `player.receive_damage(amount)` (que canaliza a `HealthComponent`).
  5. Corrección de robustez en `health_component.gd`: inicializar `_current_health` a 100.0 por defecto para evitar estados transitorios incoherentes antes de `_ready()`.
* **Motivo:** Convertir el contacto en consecuencia jugable sin empujones físicos que bloqueen al jugador en puertas o pasillos. El cooldown garantiza que el daño no se aplique cada frame y opere de forma independiente por cada infectado.
* **Archivos:** [infected.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/Infected/infected.tscn), [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd), [health_component.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/health_component.gd)
* **Verificación:** Ejecutada con Godot 4.6.2 headless: al entrar, salud baja de 100 a 75; tras 1.0s continuo dentro baja a 50; al salir se detiene el daño; al reingresar aplica 25 más; al llegar a 0 el Player emite `player_died`, detiene física y sale del grupo.

---

### Fase 1 — Bloque 4: Tarea 4.3 (Objetivo Dinámico de Cámara)
* **Sistema:** Player / Cámara / Seguimiento
* **Decisión:**
  1. Sustituir resolución estática única de `_follow_target` en `_ready()` por resolución dinámica y protegida.
  2. Implementar `is_instance_valid(_follow_target)` en `_physics_process()`. Si la instancia previa fue liberada (`queue_free()`), no intentar acceder a `.global_position` para evitar errores de puntero colgado / instancia liberada.
  3. Búsqueda automática y segura del Player mediante el grupo oficial `&"player"` como fallback ante `follow_target_path`, de acuerdo con la Convención 6 de arquitectura.
  4. Añadir método público `set_target(new_target: Node2D, instant: bool = false)` para permitir reasignación explícita desde sistemas de respawn.
* **Motivo:** Desbloquear la tarea 4.2 (muerte y reaparición). Cuando el Player se destruye, la cámara queda en su última posición sin emitir errores de motor, y retoma el seguimiento fluido tan pronto como la nueva instancia ingresa al árbol de nodos.
* **Archivos:** [camera_controller.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/camera_controller.gd)
* **Verificación:** Ejecutada prueba headless con 3 ciclos consecutivos de spawn $\rightarrow$ seguimiento verificado $\rightarrow$ destrucción de instancia $\rightarrow$ 5 frames de física sin target $\rightarrow$ reaparición y re-enlace automático sin errores de instancia liberada (0 fallos).

---

## 2026-11-04

### Fase 1 — Bloque 5: Tarea 5.1 (Extracción de Parámetros a Resource y Perfiles de Fase)
* **Sistema:** Infectados / Inteligencia Artificial / Configuración de Fases
* **Decisión:**
  1. Creación de la clase Resource `InfectedProfile` ([infected_profile.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected_profile.gd)) que encapsula los 13 parámetros biológicos y de comportamiento que varían entre fases evolutivas: movimiento (`speed`, `alert_speed`, `wander_speed`, `turn_speed`), percepción (`vision_radius`, `vision_angle`, `close_radius`), merodeo (`wander_radius`, `wander_pause`), combate (`damage_amount`, `attack_cooldown`), persistencia (`search_duration`, `agitacion_decaimiento`) y el techo de transición (`max_estado`).
  2. Creación de los tres Resources de fase en `Resources/Infected/`:
     - [perfil_hostilidad.tres](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Resources/Infected/perfil_hostilidad.tres): Fase base. Mantiene con exactitud los valores probados en dispositivo móvil del código existente (`speed = 220.0`, `alert_speed = 70.0`, `damage_amount = 20.0`, `attack_cooldown = 1.0`, etc.).
     - [perfil_alteracion.tres](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Resources/Infected/perfil_alteracion.tres): Fase inicial/desorientada. Sentidos reducidos, marcha lenta, menor daño y techo en `ALERTA` (`max_estado = 1`).
     - [perfil_adaptacion.tres](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Resources/Infected/perfil_adaptacion.tres): Fase de cazador persistente. Velocidad incrementada, mayor visión y memoria sensorial prolongada.
  3. Refactorización de [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd): sustitución de los 13 `@export` dispersos por `@export var profile: InfectedProfile`. Se conservan como variables miembro locales y se sincronizan al inicio mediante `_aplicar_perfil()`, garantizando cero impacto en rendimiento durante `_physics_process` y fallback automático a Hostilidad si no se asigna perfil.
  4. Preservación estricta de parámetros estructurales locales: `RADIO_CUERPO`, `separation_radius`, `separation_strength`, `repath_interval`, `vision_mask` y `silueta_factor` permanecen en el nodo/código base para no alterar el acoplamiento crítico con el horneado de navegación (`navigation_baker.gd`).
  5. Asignación del perfil por defecto `perfil_hostilidad.tres` en la escena base [infected.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/Infected/infected.tscn).
* **Motivo:** Cumplir el primer paso del Bloque 5 ("Las tres fases"), desacoplando los datos de comportamiento de la lógica algorítmica de la IA y habilitando la configuración escalable de fases evolutivas para spawner y diseño de niveles.
* **Archivos:** [infected_profile.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected_profile.gd) | [perfil_hostilidad.tres](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Resources/Infected/perfil_hostilidad.tres) | [perfil_alteracion.tres](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Resources/Infected/perfil_alteracion.tres) | [perfil_adaptacion.tres](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Resources/Infected/perfil_adaptacion.tres) | [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [infected.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/Infected/infected.tscn)

---

### Fase 1 — Bloque 5: Tarea 5.2 (Techo de Conducta por Fase)
* **Sistema:** Infectados / Inteligencia Artificial / Máquina de Estados
* **Decisión:**
  1. Integración de `max_estado` en [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd): lectura directa desde el Resource `profile.max_estado` en `_aplicar_perfil()`.
  2. Control de escalada en `_evaluar_transiciones()`: si un infectado con `max_estado == ALERTA` detecta al jugador (`agitacion = 1.0`), transiciona a `Estado.ALERTA` en vez de `Estado.PERSECUCION`. Dentro de `ALERTA`, permanece investigando hacia `_ultima_posicion_conocida` a `alert_speed` (50 px/s) sin escalar a `PERSECUCION`. Al cesar los estímulos, la agitación decae a `0.25/s` retornando limpiamente a `RUTINA`.
  3. Protección defensiva universal en `cambiar_estado()`: si una invocación externa o interna solicita un estado superior al techo permitido por la fase (`max_estado < Estado.PERSECUCION`), degrada suavemente a `Estado.ALERTA` (o `Estado.RUTINA`), evitando saltos ilegítimos sin introducir errores ni bloqueos.
  4. Preservación absoluta de las fases con acceso completo: los perfiles de `Hostilidad` y `Adaptación` (`max_estado = 2`) conservan el 100% de la funcionalidad del ciclo completo de 4 estados (`RUTINA`, `ALERTA`, `PERSECUCION`, `BUSQUEDA`).
* **Motivo:** Materializar la regla de diseño central del GDD y Roadmap para el Bloque 5 ("Un Alteración llega a Alerta y nunca a Persecución, por mucho ruido que hagas. Se pone nervioso, investiga y se va").
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd)

---

## 2026-11-11

### Fase 1 — Bloque 5: Tarea 5.3 (Inyección de Perfiles al Nacer y Coexistencia Multiclase)
* **Sistema:** World / Spawn / Inteligencia Artificial / Inyección de Dependencias
* **Decisión:**
  1. Adición de la interfaz de inyección `set_profile(new_profile: InfectedProfile) -> void` en [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd):
     - Soporta asignación antes de ingresar al árbol de escenas (`is_node_ready() == false`): almacena `profile` de manera atómica para que `_ready()` ejecute `_aplicar_perfil()` una única vez sin coste de doble inicialización ni saltos de fotograma.
     - Soporta reasignación reactiva en caliente (`is_node_ready() == true`): sincroniza parámetros locales de inmediato y aplica cláusula de guarda si el nuevo perfil tiene un `max_estado` inferior al estado actual, degradando `PERSECUCION` o `BUSQUEDA` a `ALERTA` (o `RUTINA`).
  2. Implementación de resolución dinámica de perfiles en [world.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/world.gd):
     - Exportación y precarga (`preload`) de los Resources `@export var perfil_alteracion`, `perfil_hostilidad` y `perfil_adaptacion`.
     - Creación de función auxiliar robusta `_resolver_perfil_para_marcador(marcador: Marker2D) -> InfectedProfile` que consulta los metadatos del nodo (`metadata/profile`, `metadata/perfil` o `metadata/fase`, aceptando tanto recursos tipados como nombres en texto). *(Nota del 2026-12-08: la 5.4 dejó sólo `profile` y `fase`; desde RT-46 se aceptan las tres.)*
     - Mecanismo de fallback seguro hacia `perfil_hostilidad` (y subsidiariamente `perfil_alteracion`) ante marcadores sin metadata o con valores no reconocidos, protegiendo contra excepciones `null`.
     - Inyección del perfil a la instancia recién creada *antes* de añadirla al árbol de la escena con `add_child(infected, true)`.
  3. Configuración de marcadores de spawn en [world.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/World/world.tscn):
     - `Spawn1` asignado con metadato `fase = "alteracion"`.
     - `Spawn2` asignado con metadato `fase = "hostilidad"`.
     - `Spawn3` asignado con metadato `fase = "adaptacion"`.
* **Motivo:** Conectar los Resources de comportamiento desarrollados en 5.1 y las restricciones de 5.2 con el ciclo de vida real de instanciación en el mundo. Desacoplar al infectado de la responsabilidad de decidir qué tipo de enemigo es, permitiendo que el Spawner / World determine la composición de amenazas de la sala y habilitando la coexistencia de distintas fases en una misma escena sin interferencias de memoria.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [world.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/world.gd) | [world.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/World/world.tscn)

---

## 2026-11-13

### Fase 1 — Bloque 5: Tarea 5.4 (Tabla de Aparición por Probabilidades Ponderadas)
* **Sistema:** World / Spawner / Resources / Balance de Fases
* **Decisión:**
  1. Creación de los recursos de datos `SpawnTable` ([spawn_table.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/spawn_table.gd)) y `SpawnTableEntry` ([spawn_table_entry.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/spawn_table_entry.gd)):
     - Encapsulan una lista tipada de entradas compuestas por un `InfectedProfile` y un peso (`weight >= 0.0`).
     - Algoritmo de selección ponderada en `pick_profile()`: acumulación de pesos totales, tirada estocástica normalizada (`randf() * peso_total`) y fallback de frontera numérico ante imprecisiones de punto flotante.
  2. Creación del recurso [tabla_default.tres](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Resources/World/tabla_default.tres) con distribución calibrada para el mapa de pruebas:
     - Alteración: peso 5.0 (50.0%)
     - Hostilidad: peso 3.0 (30.0%)
     - Adaptación: peso 2.0 (20.0%)
  3. Modificación de [world.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/world.gd):
     - Exportación del recurso `@export var spawn_table: SpawnTable` con carga por defecto de `tabla_default.tres`.
     - Actualización de `_resolver_perfil_para_marcador(marcador: Marker2D)` con precedencia por capas:
       1) Override manual prioritario si el `Marker2D` conserva metadato `profile` o `fase`.
       2) Selección dinámica estocástica desde `spawn_table.pick_profile()` si el marcador carece de metadatos.
       3) Fallback defensivo a `perfil_hostilidad` si la tabla no está asignada o sus pesos suman cero.
  4. Actualización de [world.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/World/world.tscn):
     - Liberación de los metadatos fijos en `Spawn1`, `Spawn2` y `Spawn3`, delegando la resolución de perfiles a la tabla de aparición activa del mundo.
* **Motivo:** Cumplir el objetivo del Bloque 5.4 permitiendo modular y escalar la dificultad y composición de enemigos entre capítulos/niveles mediante configuración de Resources sin alterar código ni lógica de la IA.
* **Archivos:** [spawn_table.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/spawn_table.gd) | [spawn_table_entry.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/spawn_table_entry.gd) | [tabla_default.tres](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Resources/World/tabla_default.tres) | [world.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/world.gd) | [world.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/World/world.tscn)
* **Verificación:** Ejecutada prueba headless con Godot 4.6.2 sobre el árbol de juego real:
  - 10,000 tiradas estocásticas en `tabla_default.tres`: Alteración 50.0% (5000), Hostilidad 30.1% (3007), Adaptación 19.9% (1993) — concordancia con los pesos de diseño.
  - Instanciación real en `world.tscn`: 3 marcadores procesados, 3 infectados creados en escena con perfiles asignados desde la tabla y sincronización exacta de velocidad local con `profile.speed`.
  - Override manual verificado con marcador con metadata `fase = "alteracion"`.
  - Fallback a Hostilidad verificado con `spawn_table = null` (0 fallos reportados).

---

### Limpieza de artefactos de exportación
* **Acción:** Eliminados archivos binarios locales de compilación Android (`JUEGO_ZOMBIES_2D.apk` y `.idsig`) y restablecido [export_presets.cfg](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/export_presets.cfg) a su estado limpio original sin ruta asignada.

---

## 2026-12-02

### Red Team · FROST-RT-01 y RT-06 (salud blindada y respawn sin colisión de nombres)
* **Sistema:** Player / Salud / World / Respawn / Cámara
* **Origen:** informe Red Team (`docs/red-team/informe_red_team_2026-12-02.md`), tarea H-1. Corrige dos hallazgos del informe heredado.
* **RT-01 — `HealthComponent` aceptaba daño inválido:**
  1. `take_damage()` rechaza `amount` negativo, cero y no finito (`NaN`, `±INF`) con `push_warning` y devuelve `false`. La salud se acota con `clampf(_, 0.0, max_health)`, no sólo por abajo.
  2. `max_health` e `invulnerability_duration` pasan a tener `set()` que rechaza valores inválidos (≤ 0 / < 0 / no finitos) y conserva el valor anterior o el por defecto. `_ready()` y `reset()` los sanean también por si llegaron antes del setter.
  3. `reset()` pone a cero `_invulnerability_timer`, que antes podía arrastrar invulnerabilidad de la vida anterior.
* **RT-06 — el Player reaparecía como `Player2`, `Player3`…:** `queue_free()` no saca el nodo del árbol hasta fin de fotograma, así que el `_spawn_player()` diferido encontraba el nombre `Player` ocupado y Godot renombraba al nuevo; el `NodePath` de `CameraController` (`../World/Player`) dejaba de resolver.
  1. `world.gd` declara `PLAYER_NODE_NAME = &"Player"`, hace `remove_child()` síncrono del jugador residual antes de instanciar y fuerza `player.name` antes del `add_child()`.
  2. Guardia `_respawn_pending` contra respawns apilados por varias señales de muerte.
  3. `_on_player_died()` deja de recibir la instancia muerta por `bind`: el residual se localiza por nombre en el propio `_spawn_player()`.
  4. `camera_controller.gd`: `_is_target_valid()` acepta `Variant` y comprueba `is Node2D` antes de usar el objetivo, para no fallar con una referencia liberada tipada.
* **Decisiones de diseño registradas** (para que ningún agente vuelva a reportarlas):
  - **RT-03 · La vista es instantánea.** Si te ve moviéndote, te persigue; no hay tiempo de sospecha por vista. Alteración ya hace de «fase que sólo sospecha» (`max_estado = 1`). La subida gradual del blueprint llegará con los estímulos de ruido, sin tocar la vista. *Diverge del blueprint a propósito.* Se revisará sólo si las pruebas en el teléfono (5.5) dan detecciones que se sientan injustas.
  - **RT-07 · El barrido de cámara al reaparecer se queda** (provisional). Se reserva como estética para futuros efectos de muerte y UI. No implementar `set_target(..., true)` ni `reset_smoothing()` en el respawn.
* **Archivos:** [health_component.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/health_component.gd) | [world.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/world.gd) | [camera_controller.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/camera_controller.gd) | [tabla_default.tres](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Resources/World/tabla_default.tres) (sólo `uid` añadidos por el editor)
* **Verificación** (Godot 4.6.2 headless, 2026-12-02):
  - `Tests/test_health_component_hardening.gd` (`-s`): **27 PASS, 0 FAIL**.
  - `Tests/test_rt06_respawn_names.gd` (`-s`): **7 PASS, 0 FAIL**.
  - `Tests/test_rt06_integration.tscn` sobre `main.tscn` real: **29 PASS, 0 FAIL** — 5 respawns consecutivos, siempre `World/Player`, 1 nodo en el grupo `player`, cámara reasignada y la instancia anterior liberada.

---

### Red Team · FROST-RT-17 (comentarios de `infected.gd` que ya no decían la verdad)
* **Sistema:** Infectados / Documentación en código
* **Origen:** informe Red Team 2026-12-02. Sólo comentarios: ni una línea de lógica cambia.
* **Corregido:**
  1. Cabecera: decía que el infectado aún no distinguía si te mueves. Desde la 3.3 quedarse quieto fuera del alcance corto es una defensa.
  2. Lista de conductas: eran «tres» y faltaba **Alerta**; además Rutina «se queda donde está» cuando en realidad merodea. Ahora describe las cuatro.
  3. `vision_mask`: los infectados están en la **capa 3**, no en la 4 (`collision_layer = 4` es la máscara de bits de la capa 3).
  4. `silueta_factor`: decía «arranca en 0 a propósito» cuando vale 1.0 desde la 3.3. El comentario cuenta ahora por qué estuvo en 0 y por qué está en 1.
  5. El comentario del dibujo de depuración (`RADIO_CUERPO`, `TRAMOS_CONO`) estaba pegado encima de `MIRADA_MINIMA`, que no tiene nada que ver. Cada constante vuelve a tener su comentario encima.
* **Pendiente de decisión del desarrollador:** el andamiaje de depuración (`mostrar_vision`, colores y `_draw()` del cono) volvió al código tras retirarse el 18 sep. No se toca hasta que decida si lo conserva mientras calibra en el teléfono (5.5) o lo retira.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd)
* **Verificación:** `Tests/test_rt06_integration.tscn` (carga `main.tscn` con los infectados reales): sigue en **29 PASS, 0 FAIL**, sin errores de análisis del script.

---

### Red Team · FROST-RT-09 (el joystick se quedaba pulsado al perder el foco)
* **Sistema:** UI / Joystick virtual / Entrada
* **Origen:** informe Red Team 2026-12-02.
* **Problema:** si la app pierde el foco o se pausa con el dedo apoyado (barra de notificaciones, bloqueo de pantalla, cambio de app), el `InputEventScreenTouch` de soltar puede no llegar nunca. `_is_pressed` seguía en `true` e `InputManager` conservaba el último vector: el personaje caminaba solo al volver.
* **Decisión:** `virtual_jostick.gd` implementa `_notification()` y, ante `NOTIFICATION_APPLICATION_FOCUS_OUT`, `NOTIFICATION_APPLICATION_PAUSED` o `NOTIFICATION_WM_WINDOW_FOCUS_OUT`, llama a `_release()` si había un dedo apoyado. `_release()` ya existía y ya limpiaba el vector en `InputManager`, así que no hay lógica nueva de estado: sólo un disparador más para la misma salida. Recuperar el foco **no** suelta nada: si el dedo sigue apoyado al volver, moverse es la intención real del jugador (se descarta la «inercia al morir» del informe anterior).
* **Archivos:** [virtual_jostick.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/UI/virtual_jostick.gd) | [test_rt09_joystick_focus.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_rt09_joystick_focus.gd) | [test_rt09_joystick_focus.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_rt09_joystick_focus.tscn)
* **Verificación** (Godot 4.6.2 headless, sobre `main.tscn` real, toque inyectado con `Viewport.push_input()` a 60 px del centro de la base):
  - **Antes del arreglo: 8 PASS, 6 FAIL.** Tras cada una de las tres notificaciones el joystick seguía activo e `InputManager` devolvía `(0.98, 0.0)`.
  - **Después: 14 PASS, 0 FAIL.** Las tres notificaciones dejan `is_active() == false` y `Vector2.ZERO`; `APPLICATION_FOCUS_IN` no suelta (caso de control); el evento de soltar que llega tarde es inofensivo y un toque nuevo vuelve a mover.
  - `Tests/test_rt06_integration.tscn` sigue en **29 PASS, 0 FAIL**.
  - **Pendiente en dispositivo:** la comprobación en Android (bajar la barra de notificaciones con el dedo en el joystick) depende de tener build (RT-10).

---

### Red Team · FROST-RT-15, RT-12 y RT-13 + mantenimiento H-2 (`Tests/` documentada y fuera del paquete)
* **Sistema:** Exportación / Pruebas / Documentación
* **Origen:** informe Red Team 2026-12-02 (`docs/red-team/informe_red_team_2026-12-02.md`, que se versiona en este commit).
* **RT-15 — `Tests/` se empaquetaba:** `export_presets.cfg` tenía `exclude_filter=""`, así que los guiones de prueba (`extends SceneTree`, con `quit()`) iban dentro del paquete Android. Ahora `exclude_filter="Tests/*"`.
* **H-2 — `Tests/` documentada:** declarada en `AGENT.md` (§3) y actualizada la convención 8 de este documento, que decía que los guiones «se escriben, se ejecutan y se retiran» y ya no era cierto desde que el desarrollador autorizó versionarlos.
* **RT-12 — el Player no compila con `-s`:** confirmado (`Identifier not found: InputManager`: el autoload no existe en ese modo). No se toca código de producción; `class_name InputManager` chocaría con el autoload. Queda como regla en AGENT.md y en la convención 8: las pruebas que necesiten autoloads se ejecutan como escena, como ya hacen `test_rt06_integration.tscn` y `test_rt09_joystick_focus.tscn`.
* **RT-13 — `test_frost_fixes.gd` eliminado** (con permiso del desarrollador). Medido **18/20 con el código correcto**: las lambdas capturan los `int` locales por valor, así que `died_count += 1` incrementaba una copia; hacía `preload` del Player bajo `-s` (RT-12) y comprobaba RT-06 buscando texto en el código fuente, no comportamiento. Toda su cobertura ya está en verde en `test_health_component_hardening.gd` (27/27), `test_rt06_integration.tscn` (29/29) y `test_rt06_respawn_names.gd` (7/7).
* **Archivos:** [export_presets.cfg](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/export_presets.cfg) | [AGENT.md](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/AGENT.md) | `Tests/*.gd.uid` (generados por el editor al exportar) | `docs/red-team/informe_red_team_2026-12-02.md`
* **Verificación** (Godot 4.6.2 headless, `--export-pack Android`, preset real):
  - Índice del `.pck` leído con el propio motor (`ProjectSettings.load_resource_pack` + `DirAccess` recursivo desde un proyecto vacío).
  - **Antes:** 75 entradas, **12 de `res://Tests/`** (`.gdc` + `.gd.remap` por guion y `.tscn.remap` por escena).
  - **Después:** 61 entradas, **0 de `res://Tests/`**. Las 4 menciones textuales que quedan a `res://Tests/*.gd` están dentro de `.godot/uid_cache.bin` (mapa uid→ruta), no son archivos.
  - Para APK (`export_filter="all_resources"`) se aplica el mismo filtro, pero no se ha podido comprobar con un APK real: falta el build Android (RT-10).

---

### Red Team · FROST-RT-10 (la pantalla no escalaba en el teléfono)
* **Sistema:** Display / Móvil / UI
* **Origen:** informe Red Team 2026-12-02. Bloqueaba el lanzamiento y la tarea 5.5.
* **Problema:** `project.godot` sólo tenía `viewport_width/height = 1280×720`, sin `window/stretch/*`, así que el modo era `disabled`: en un teléfono de 2400×1080 el juego se dibujaba a resolución nativa sin escalar y el joystick (200×200 px) quedaba diminuto.
* **Decisión:** `window/stretch/mode = "canvas_items"` y `window/stretch/aspect = "expand"`.
  - **`expand` es decisión del desarrollador:** en el futuro el jugador **no verá todo lo que cabe en la pantalla** —el mapa fuera de su alcance será oscuro, e infectados y eventos no se verán ahí—, así que una pantalla más ancha enseña más mapa oscuro, no más información. Y el juego no está pensado para multijugador online, así que que dos teléfonos vean anchos distintos no desequilibra a nadie. *No reabrir keep/expand.*
  - La orientación no se toca: sin configurar, Godot ya usa horizontal en Android.
* **Archivos:** [project.godot](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/project.godot) | [test_rt10_stretch.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_rt10_stretch.gd) | [test_rt10_stretch.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_rt10_stretch.tscn) | [test_rt09_joystick_focus.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_rt09_joystick_focus.gd) (ver efecto secundario)
* **Verificación** (Godot 4.6.2, `main.tscn` real, `Tests/test_rt10_stretch.tscn`):
  - **Headless no sirve para esto:** su ventana es fija de 64×64 e ignora `--resolution`. Se midió con ventana real. Windows acota la ventana al área de trabajo del monitor (1370×749), así que **2400×1080 no se pudo alcanzar en este PC**; el escalado se comprobó con la proporción que sí se alcanzó.
  - **Antes:** `--resolution 2400x1080` → ventana 1370×749, rect visible **1370×749** (modo 0): el mundo se dibuja a píxeles nativos. **6 PASS, 4 FAIL.**
  - **Después:** misma ventana → visible **1316×720** (= 720 · 1370/749); `--resolution 1600x720` → **1370×720**; `--resolution 1280x720` → **1280×720**. En los tres casos el joystick mide 200×200 unidades de diseño, está a 64 px del borde izquierdo y a 64 del inferior visible, y un toque dentro de la base lo activa (vector 0.98). **10 PASS, 0 FAIL** en los tres.
  - Regresión tras el cambio: hardening 27/27, nombres 7/7, integración RT-06 29/29, RT-09 14/14 (headless y ventana real 1600×720).
  - **Pendiente en dispositivo:** el teléfono real de 2400×1080 (tarea 5.5), donde por proporción el rect visible debe ser 1600×720.
* **Efecto secundario corregido:** `test_rt09_joystick_focus.gd` inyectaba el toque con `push_input(ev)` en píxeles de ventana. Con el estiramiento activo el motor transforma esa posición al espacio del viewport y el toque caía fuera de la base (la prueba pasó de 14/14 a 7/14 en headless, ventana 64×64). Ahora usa `push_input(ev, true)`: la posición sale del rect del joystick, que ya está en coordenadas del viewport. En el teléfono esa transformación es justo la que hace que un dedo real caiga donde debe.

---

### Red Team · FROST-RT-04 (el infectado se quedaba congelado después de rendirse)
* **Sistema:** Infectados / Máquina de estados
* **Origen:** informe Red Team 2026-12-02.
* **Problema:** al agotarse `search_duration` el infectado pasaba a Rutina con agitación sobrante (1 − `search_duration` · `agitacion_decaimiento`: 0,36 en Hostilidad, 0,40 en Adaptación). Rutina lo devolvía a Alerta en el fotograma siguiente, y Alerta, que aún recordaba el punto, volvía caminando hasta él y se plantaba allí sin girar la cabeza hasta vaciar el medidor. La persistencia real no la decidía `search_duration`, sino `1 / agitacion_decaimiento`.
* **Decisión del desarrollador — opción (d), «al rendirse olvida dónde te vio»:** `_conducta_busqueda()` pone `_tiene_memoria = false` antes de pasar a Rutina. La agitación que sobra sigue llevándolo a Alerta, pero Alerta sin memoria ya tenía su conducta: deambular nervioso a `alert_speed` con las pausas a la mitad. Se le ve **calmarse** (4,5 s en Hostilidad, 13,3 s en Adaptación) y después vuelve a Rutina.
  - Descartada la (a), `agitacion = 0` al rendirse: Búsqueda ya acaba rondando a `wander_speed`, así que pasar directo a Rutina no tiene ningún momento visible de rendición. Se vería «como si nada hubiera pasado».
  - Descartada la (b), que Alerta merodee siempre: cambiaba Alerta para todas las fases, también para Alteración, que necesita ir al punto para «investigar».
  - Cada reloj pasa a significar una sola cosa: `search_duration` es cuánto te busca y la agitación, cuánto tarda en calmarse.
  - Comentarios actualizados en el punto de rendición y en `_evaluar_transiciones()`, que ahora describe el rebote a Alerta como la fase de calma, a propósito.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [test_rt04_rendicion.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_rt04_rendicion.gd) | [test_rt04_rendicion.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_rt04_rendicion.tscn)
* **Verificación** (Godot 4.6.2 headless, `--fixed-fps 60`, `main.tscn` real, un solo infectado, Player fuera del grupo, punto recordado sobre la malla a 150 px, 8 semillas). La prueba mide las paradas **que decide la conducta** (rumbo pedido nulo), no el desplazamiento: así no la confunden los roces con esquinas (observación 3).
  - **Antes (código original): falla en 8 de 8 semillas.** Adaptación se planta en Alerta **5,4–9,3 s** en 6 semillas y 0,9–1,1 s en las otras 2. Hostilidad no llegó a plantarse en este escenario: sólo se congela si se rinde a menos de unos 375 px del punto (4,5 s × 70 px/s + 60 px de llegada), y aquí la búsqueda acabó a 238–890 px. Con el punto en una esquina sí se midieron 2,75 s.
  - **Opción (a), aplicada en temporal: falla.** No hay fase de calma: 0 s en Alerta, cuando lo previsto son 4,5 y 13,3 s.
  - **Después (d): 16/16 en las 8 semillas.** Olvida el punto; se calma en Alerta 4,48 s y 13,33 s (previsto 4,50 y 13,33); la parada más larga en Alerta es de 0,43–0,60 s en Hostilidad y 0,33–0,45 s en Adaptación.
  - Regresión: hardening 27/27, nombres 7/7, integración RT-06 29/29, RT-09 14/14, RT-10 10/10.
* **Detalle de la (d) para mirar jugando:** si se calma en mitad de una pausa nerviosa, el cambio a Rutina empieza una pausa entera, así que puede quedarse quieto hasta ~2 s en Hostilidad (medido: 1,57 s = 0,38 s ya parado en Alerta + 1,03 s de pausa de Rutina + 0,12 s hasta recibir la ruta). Coincide con el momento en que «se calma»; la prueba lo admite como máximo.
* **Observaciones (no corregidas, pendientes de decisión):**
  1. **Alteración también se planta tras investigar.** Es su conducta de la 5.2 («se pone nervioso, investiga y se va»): camina al punto, se para a 60 px y se queda quieto, sin girar la cabeza (1–2°), hasta calmarse. Medido: 4,02 s si te perdió a 40 px, 3,27 s a 90 px y 2,62 s a 128 px. No entra en RT-04 porque nunca busca.
  2. **Hallazgo nuevo: al arrancar, los infectados eligen (0, 0) como primer destino de merodeo.** En Godot 4.6 las regiones de navegación se integran al mapa de forma asíncrona (`navigation/world/region_use_async_iterations = true`): la iteración 1 del mapa llega vacía y la malla aparece en la 2. `_try_start_navigation()` sólo espera a `map_get_iteration_id() != 0`, así que en el primer merodeo `map_get_closest_point()` devuelve (0, 0) y los tres infectados de `main.tscn` lo eligieron como destino (medido fotograma a fotograma). Contradice el supuesto de la convención 3. **Corregido el 2026-12-03** por orden del desarrollador (ver la entrada «Arranque de la navegación»).
  3. **Roces con esquinas.** Trazado en una semilla: al echar a andar tras una pausa, el infectado avanzó a 3–9 px/s durante ~1,8 s rozando geometría antes de despegarse. La conducta pide moverse, así que no es una parada de RT-04: es de navegación.
  4. **RT-05, en parte.** Hostilidad y Adaptación ya borran la memoria al rendirse. Alteración no la borra nunca; sigue latente para cuando existan estímulos que no sean la vista.

---

## 2026-12-03

### FIX · Arranque de la navegación: el primer merodeo iba a (0, 0)
* **Sistema:** Infectados / Navegación
* **Origen:** hallazgo del agente Fix al verificar RT-04 (observación 2 de esa entrada). No estaba en el informe Red Team; el desarrollador ordenó reproducirlo y corregirlo para pasárselo después al Red Team.
* **Problema:** al arrancar `main.tscn`, los tres infectados elegían (0, 0) como primer destino de merodeo, fuera de la malla y a 520–1235 px de ellos (su `wander_radius` es 180–480 px). Ese destino los mandaba hacia la esquina superior izquierda en lugar de pasear cerca de su spawn.
* **Causa raíz:** en Godot 4.6 la malla horneada entra en el mapa de forma asíncrona (`navigation/world/region_use_async_iterations = true`). Medido fotograma a fotograma: iteración 0 en los fotogramas 1–2, **iteración 1 con el mapa vacío** en los 3–4 y la malla dentro en el 5. `_try_start_navigation()` sólo esperaba a `map_get_iteration_id() != 0`, así que arrancaba en el fotograma 4 y el primer `_elegir_merodeo()` recibía (0, 0) de `map_get_closest_point()`. Esa (0, 0) está a ≥ `wander_radius · 0,5` del infectado, así que pasaba el filtro de distancia mínima.
* **Reparación:** `_try_start_navigation()` comprueba además que el mapa tenga suelo: `map_get_closest_point_owner(mapa, global_position).is_valid()`. Con el mapa vacío no hay polígono dueño y el RID es inválido (medido). La comprobación de iteración se mantiene delante, porque consultar antes de la primera sincronización da error. El arranque se retrasa sólo lo que tarde la malla en entrar, sin contar fotogramas. El hilo asíncrono puede tardar más en un teléfono y la comprobación no depende de eso.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [test_nav_arranque.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_nav_arranque.gd) | [test_nav_arranque.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_nav_arranque.tscn) | convención 3 de este documento
* **Verificación** (Godot 4.6.2 headless, `--fixed-fps 60`, `main.tscn` real, `Tests/test_nav_arranque.tscn`):
  - **Antes: 4 PASS, 9 FAIL en las 8 ejecuciones** (3 semillas y 5 repeticiones). Los 3 infectados arrancan en el fotograma 4 con el mapa en iteración 1 vacía y su primer destino es (0, 0), a 58 px del borde de la malla.
  - **Después: 13 PASS, 0 FAIL en 8 semillas y 3 repeticiones.** Arrancan cuando la malla ya está dentro; los primeros destinos quedan sobre la malla y a su alcance (p. ej. 163, 330 y 221 px).
  - Regresión: hardening 27/27, nombres 7/7, integración RT-06 29/29, RT-09 14/14, RT-04 16/16 (semillas 20261202, 1, 5 y 7), RT-10 10/10.
* **Convención 3 actualizada:** decía que bastaba con esperar a `map_get_iteration_id()`. En Godot 4.6 eso garantiza que el mapa se ha sincronizado, no que ya tenga la malla.
* **Para el Red Team:** revisar si hay otras consultas al mapa que puedan correr antes de que la malla esté dentro. Hoy sólo las hace `infected.gd` y todas pasan por `_navigation_started`.

---

## 2026-12-04

### Red Team · FROST-RT-16 (bucle de muerte al reaparecer): reproducido y corregido con la opción (b)
* **Sistema:** World / Respawn / Salud / Infectados
* **Origen:** informe Red Team 2026-12-02. Regla del informe: primero reproducir. **Reproducido; no se ha corregido nada.**
* **Procedimiento** (`Tests/test_rt16_respawn.tscn`, Godot 4.6.2 headless, `--fixed-fps 60`, `main.tscn` real, con RT-04 (d) y FIX-NAV-01 aplicados): tres infectados a ~40 px del `PlayerSpawn` (el ataque alcanza a 54 px), el Player muere ahí y se cuentan las muertes en los 5 s siguientes a la primera reaparición. Dos jugadores: uno quieto y otro que huye a toda velocidad (180 px/s) en cuanto aparece.
* **Medido:**
  | Infectados | Quieto | Huyendo |
  |---|---|---|
  | 3 × Adaptación (30 de daño / 0,8 s, 280 px/s) | **6 muertes**, cada vida dura 0,80 s | **3 muertes** (0,80 · 1,02 · 2,08 s) |
  | 3 × Hostilidad (20 / 1,0 s, 220 px/s) | **4 muertes**, cada vida dura 1,00 s | **2 muertes** (1,00 · 1,43 s) |
  | 3 × Alteración (10 / 1,5 s, 110 px/s) | 0 | 0 |
  | Alteración + Hostilidad + Adaptación | — | **2 muertes** (1,00 · 1,97 s) |
  - El primer golpe de cada reaparición llega **en el mismo fotograma** en que aparece (0,00 s): nace dentro del `AttackArea`.
  - Aunque huya, Hostilidad y Adaptación corren más que el Player (220 y 280 frente a 180 px/s) y lo alcanzan en 0,2–0,5 s.
* **Experimento sin tocar el código del juego** (la prueba activa `_invulnerable` 2 s en cada reaparición, emulando la protección que propone el informe): las muertes en 5 s bajan a 1 en todos los casos, pero **el bucle no se rompe**. El primer golpe pasa a llegar a los 2,4 s (Adaptación) o 3,0 s (Hostilidad) y el Player muere a los 3,2–5,0 s, **también huyendo** (hasta 576–900 px del spawn): lo persiguen pegados durante la protección y golpean en cuanto se acaba.
* **Experimento (b), también sin tocar el código del juego:** protección = invulnerable **y** fuera del grupo `player` (no te ven ni te atacan), ventana de 10 s.
  | Caso | 2 s de protección | 3 s de protección |
  |---|---|---|
  | Quieto (Adaptación, Hostilidad, Alteración) | **0 muertes** | **0 muertes** |
  | Huyendo, 3 × Hostilidad / 3 × Alteración | **0 muertes** | **0 muertes** |
  | Huyendo, 3 × Adaptación | 1 muerte a los 7,6 s | 1 muerte a los 7,6 s |
  | Huyendo, una de cada fase | 1 muerte a los 8,05 s | **0 muertes** |
  - Al volver a ser visible, Hostilidad y Adaptación están en Búsqueda a 130–750 px: mientras no te ven se dispersan rondando el sitio donde moriste. Las muertes que quedan ocurren a 7–8 s y a cientos de px del spawn, en una persecución normal (y el jugador simulado corre en línea recta), no en el bucle.
  - **Lo que la emulación no resuelve y una implementación real sí debe resolver:** (1) sacar al Player del grupo también rompe el seguimiento de `CameraController`, que exige estar en el grupo; (2) si al acabar la protección un infectado ya lo tiene encima, no le pega nunca, porque el ataque sólo arranca en `body_entered` (medido con Alteración a 30 px: 0 golpes).
* **Conclusión para el desarrollador:** la invulnerabilidad por sí sola sólo retrasa la muerte contra las fases más rápidas que el jugador. Romper el bucle exige además decidir **dónde** o **cuándo** reaparece el jugador respecto a los infectados. Es una decisión de diseño.
* **Decisión del desarrollador:** opción (b), protección al reaparecer = invulnerable **y** fuera de la percepción y el ataque de los infectados, 3 s. Con una condición: que lo construido prepare el proyecto para un **respawn inteligente** futuro, porque morir cerca del final de una etapa y volver a empezar de cero con infectados al lado sería tedioso.
* **Implementación:**
  1. **`HealthComponent.grant_invulnerability(seconds)`** e `is_invulnerable()`: invulnerabilidad pedida desde fuera, no por un golpe. Nunca acorta una que ya dure más; rechaza 0, negativos, NaN e INF; no hace nada si ya está muerto.
  2. **`Player.proteger(segundos)`** e `is_protected()`: la protección es una capacidad del Player, reutilizable para checkpoints, cinemáticas o al cargar partida. **No saca al Player del grupo `player`** (la emulación sí lo hacía y rompía el seguimiento de `CameraController`): son los infectados los que preguntan `is_protected()`.
  3. **`infected.gd`, en sus dos únicos puntos de contacto con el Player:** `_jugador()` no devuelve a un Player protegido, así que la percepción lo pierde y los que lo mataron se dispersan buscándolo; el ataque no le pega mientras está protegido, pero deja el temporizador listo, de modo que **quien ya lo tenga encima le pega justo al acabar la protección** (arregla el hueco que dejaba la emulación).
  4. **`world.gd`, preparado para checkpoints:** `_punto_de_reaparicion()` es el **único sitio que decide dónde reaparece el Player**; hoy devuelve el checkpoint activo, que empieza siendo `PlayerSpawn`. `activar_checkpoint(punto: Marker2D)` es la puerta pública para que los checkpoints de los capítulos lo cambien. Un criterio más listo (p. ej. el checkpoint desbloqueado más alejado de los infectados) se escribe sólo en `_punto_de_reaparicion()`. `respawn_protection_seconds` (3 s, editable en el inspector, 0 la desactiva). La protección se aplica al reaparecer, no al empezar el mundo.
  5. Fuera de RT-16: `health_component.gd` recupera las líneas en blanco entre funciones que el script de limpieza de H-3 (commit `fb8c2eb`, que luego quedó unido en `28c5fb1`) borró por error.
* **Archivos:** [health_component.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/health_component.gd) | [player.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/player.gd) | [world.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/world.gd) | [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [test_rt16_respawn.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_rt16_respawn.gd) | [test_rt16_respawn.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_rt16_respawn.tscn) | [test_health_component_hardening.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_health_component_hardening.gd)
* **Verificación** (Godot 4.6.2 headless, `--fixed-fps 60`, `main.tscn` real):
  - `Tests/test_rt16_respawn.tscn` con la protección real: **29 PASS, 0 FAIL**. En los 7 casos reaparece protegido, **0 muertes en 5 s** y ningún daño antes de 3 s (el primero llega a los 3,02 y 3,72 s, o no llega). Caso de contacto: un Adaptación pegado al Player durante la protección le pega a los **3,02 s**.
  - Control `-- --proteccion=0`: vuelve a **9 PASS, 5 FAIL** (6, 3, 4, 2 y 2 muertes): la prueba sigue detectando el bug.
  - `test_health_component_hardening.gd`: **31/31** (4 casos nuevos de `grant_invulnerability`).
  - Regresión: nombres 7/7, integración RT-06 29/29, RT-09 14/14, RT-04 16/16, arranque de navegación 13/13, RT-10 10/10.
* **Pendiente:**
  - **Señal visual de la protección** (p. ej. parpadeo del sprite): sin ella el jugador no percibe que es intocable. Para cuando llegue el arte.
  - **Checkpoints reales** en el mapa del Capítulo 1: sólo tienen que llamar a `activar_checkpoint()`.
  - Probarlo jugando y en el teléfono (5.5).

---

## 2026-12-06

*El juego ya está instalado en el teléfono del desarrollador y se puede probar en cualquier momento (tarea 5.5 desbloqueada).*

### Decisión 1 (RT-17): el dibujo del cono de visión se conserva
* **Decisión del desarrollador:** se mantiene el andamiaje de depuración (`mostrar_vision` y `_draw()` en `infected.gd`). **Excepción a la convención 8** («el código de producción no conserva andamiaje de depuración»).
* **Motivo:** el sprite del infectado es un círculo negro, sin cabeza ni ojos, y no deja ver hacia dónde mira. El cono es hoy la única forma de saberlo jugando.
* **Cuándo se retira:** cuando el arte del infectado muestre su dirección. Queda anotado junto a `mostrar_vision`.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) (sólo comentario).

### Decisión 2-B (RT-02, cierra RT-14): sólo golpea el infectado que te ha notado
* **Problema:** el ataque no miraba si el infectado te había detectado. Alteración detecta en redondo a 48 px y su ataque alcanza a 54, así que en esa franja de 6 px te golpeaba por la espalda sin haberte notado. Medido: **2 golpes en 3 s** a un Player quieto a 51 px de su espalda, sin salir de Rutina.
* **Decisión del desarrollador:** regla general para todas las fases: sólo golpea quien está en Alerta o más. Detectarte ya lo pone ahí en el mismo fotograma, así que «haberte detectado» queda incluido. «Si pasas por su espalda y no te ha notado, no te hace daño; si está en alerta y te toca, sí.»
* **Reparación:** `_puede_golpear()` en `infected.gd` (estado distinto de Rutina y Player no protegido) sustituye a la comprobación de protección en `_procesar_ataque()` y en `body_entered`. Igual que con la protección, quien ya está encima deja el ataque listo y golpea en cuanto te nota.
* **RT-14 queda cerrado:** sólo existía si se elegía «Alteración no hace daño» con `damage_amount = 0`. Con la B, Alteración conserva su daño de 10.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [test_rt02_ataque_sin_detectar.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_rt02_ataque_sin_detectar.gd) | [test_rt02_ataque_sin_detectar.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_rt02_ataque_sin_detectar.tscn)
* **Verificación** (`main.tscn` real, infectado clavado en suelo abierto y Player quieto a 51 px de su espalda): antes **3 PASS, 1 FAIL** (2 golpes sin notarte); después **4/4**: 0 golpes sin notarte, 1 golpe al momento si está en Alerta, y Hostilidad, que a 51 px te detecta, te sigue golpeando.

### Decisión 3-B (cierra RT-05 para Alteración): al investigar, Alteración olvida el sitio y deambula
* **Problema:** Alteración caminaba al sitio donde te vio, se paraba a 60 px y se quedaba plantado mirando a un punto fijo hasta calmarse: **4,02 s** si te perdió a 40 px (ni siquiera caminaba), 3,28 s a 90 px y 2,68 s a 128 px.
* **Decisión del desarrollador:** al llegar, olvida el sitio y deambula nervioso hasta calmarse, como en RT-04. «Alteración es la fase menos peligrosa y ese comportamiento le va bien.»
* **Reparación:** en `_conducta_alerta()`, cuando llega al punto recordado (`_llego_a()`), `_tiene_memoria = false`. Desde el fotograma siguiente usa la conducta que ya existía de Alerta sin memoria: merodear con pausas a la mitad. Hostilidad y Adaptación no llegan a Alerta con memoria (desde RT-04 olvidan al rendirse), así que en la práctica sólo afecta a Alteración.
* **RT-05:** la memoria de Alteración ya no sobrevive a la investigación. Con lo de RT-04, ninguna fase conserva memoria vieja.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [test_alteracion_investiga.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_alteracion_investiga.gd) | [test_alteracion_investiga.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_alteracion_investiga.tscn)
* **Verificación:** antes **3 PASS, 9 FAIL**; después **12/12 en 8 semillas**. Olvida el sitio a los 0,2–1,5 s según la distancia y su parada más larga baja a 1,2–1,8 s (límite 2,0 s = una pausa nerviosa más dos esperas de ruta).
* Regresión de las decisiones 2-B y 3-B: salud 31/31, nombres 7/7, integración RT-06 29/29, RT-09 14/14, RT-04 16/16, arranque de navegación 13/13, RT-16 29/29, RT-10 10/10.

### Roce con esquinas: medido y corregido (`path_desired_distance` = 8)
* **Origen:** el desarrollador lo vio jugando («se pega a un muro, avanza muy lento y no se ve inteligente») y pidió medirlo y plantear una solución.
* **Medición** (`Tests/test_roce_esquinas.tscn`, `main.tscn` real, tres infectados merodeando, Player fuera del grupo). Un roce es un tramo de ≥ 0,25 s en que el infectado quiere moverse pero avanza a menos de la mitad de lo que pide:
  - **3 fases × 5 semillas × 90 s: 255 roces, 221 de más de 0,5 s; 12,8 % del tiempo en movimiento se pierde rozando; el más largo, 55,6 s** (un Hostilidad atascado en el pasillo norte con un compañero empujándolo).
  - Siempre en los mismos sitios: el pasillo norte (128–192, 0–64) y dos esquinas del bloque interior (329, 217) y (329, 487).
  - En el 100 % de los casos el infectado choca con el muro, tiene el centro ~3 px fuera de la malla y empuja casi en perpendicular (0,95). En los roces de esquina, la navegación le marca como siguiente punto **el destino final, a 250–950 px, sin esquinas intermedias**.
  - En persecución (670–780 s de caza por partida) no apareció ningún roce: todos ocurren merodeando.
* **Causa raíz:** el `NavigationAgent2D` del infectado da por alcanzado un punto de la ruta a **20 px** (`path_desired_distance` por defecto) y gira antes de tiempo, recortando la esquina. La malla sólo deja **2 px de holgura** (26 de encogido − 24 de cuerpo): el recorte mete el cuerpo contra el muro. Ya pegado a la esquina, ese punto queda a menos de 20 px, se lo vuelve a saltar y apunta directo al destino, a través de la pared, hasta que se desliza fuera de esos 20 px.
* **Variantes medidas sin tocar el código del juego** (la prueba cambia los parámetros en tiempo de ejecución; en todas, las 1326 rutas entre 52 puntos del mapa siguen existiendo):
  | Variante | Roces (5 semillas, merodeo) | > 0,5 s | Persecución |
  |---|---|---|---|
  | Actual (`path_desired_distance` 20) | 255 | 221 | 0 |
  | **`path_desired_distance` 8** | **2** (0,3 s, empujado por un compañero, sin tocar muro) | **0** | 0 |
  | `path_desired_distance` 4 | 0 | 0 | 0 |
  | Rutas por el centro de los bordes (`EDGECENTERED`) | 0 | 0 | 0 |
  | Malla con holgura 32 (sin tocar `path_desired_distance`) | 1 (2 semillas) | 1 de 5,7 s | — |
* **Decisión del desarrollador:** aprobada la variante de 8 px.
* **Reparación:** constante `DISTANCIA_PUNTO_RUTA = 8.0` en `infected.gd`, aplicada en `_ready()` a `_agent.path_desired_distance`, al lado de `target_desired_distance` (que sigue en 60 px: llegar al destino final no cambia). Se descartaron 4 px porque Adaptación recorre 4,7 px por fotograma y quedaría casi sin margen, y las rutas por el centro de los bordes porque cambian el aspecto de todos los recorridos y hacen andar un 6 % más.
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [test_roce_esquinas.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_roce_esquinas.gd) | [test_roce_esquinas.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_roce_esquinas.tscn)
* **Verificación** (`Tests/test_roce_esquinas.tscn`, que queda como guardia permanente: 3 fases × 5 semillas × 90 s):
  - **Antes: 255 roces, 221 de más de 0,5 s, el más largo de 55,6 s.**
  - **Después: 2 roces de 0,30 y 0,33 s** (un Alteración empujado por un compañero, sin tocar muro), **ninguno de más de 0,5 s**. PASS.
  - Regresión: salud 31/31, nombres 7/7, integración RT-06 29/29, RT-09 14/14, RT-04 16/16 (semillas 20261202, 1, 5 y 7), arranque de navegación 13/13, RT-16 29/29, RT-02 4/4, Alteración investiga 12/12 (semillas 20261206, 3 y 7), RT-10 10/10.
  - **Pendiente:** que el desarrollador lo vea en el teléfono, en el pasillo norte y en las esquinas del bloque interior.

## 2026-12-08

### Auditoría profunda del Red Team (FROST-RT-18 a RT-55): resuelta en el commit «parte 3»
* **Origen:** revisión del lote 2 por nueve agentes del Red Team: [auditoria_profunda_2026-12-08.md](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/docs/red-team/auditoria_profunda_2026-12-08.md). 38 hallazgos: 4 MEDIO, 32 BAJO, 2 INFORMATIVO; ninguno crítico ni alto. 14 afectaban ya al juego y 24 eran riesgos futuros. Nota de entrega para el Red Team: [entrega_fix_2026-12-08.md](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/docs/red-team/entrega_fix_2026-12-08.md).
* **Método:** cada hallazgo se reprodujo primero con una prueba que fallaba contra el código anterior, luego se arregló y se pasó la regresión completa. Tres pruebas nuevas: [test_combate_grupo.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_combate_grupo.gd) (17), [test_perfiles_y_marcadores.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_perfiles_y_marcadores.gd) (28) y [test_ciclo_de_vida.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_ciclo_de_vida.gd) (8).
* **Decisiones del desarrollador (2026-12-08):**
  1. **RT-18:** manda el tiempo de espera entre golpes; el primer contacto sigue golpeando al instante.
  2. **RT-25:** la Búsqueda ronda el sitio donde te perdió, a lo que alcanza su vista (`vision_radius`).
  3. **RT-22:** arreglo mínimo (el Player siempre en el mismo sitio del árbol); el orden por altura (`y_sort`), con el arte.
  4. **RT-33:** el techo «sólo Rutina» (`max_estado` 0) se respeta: sirve para infectados decorativos o dormidos.
  5. **RT-54 / RT-27:** se mantiene la ráfaga al acabar la protección; se añade la prueba de varias vidas y un **parpadeo provisional** mientras dura la protección.
  6. **RT-43:** un único reloj de protección, en `HealthComponent`.
  7. Se borran `test_rt06_respawn_names.gd` (RT-29), `Base_Placeholder.jpeg` y `stick_2_placeholder.jpeg` (RT-31).
  8. **RT-47:** se limpian las celdas fantasma del suelo y el horneado gana una guardia.
  9. **Conducta nueva — la caza termina al matar al Player:** los infectados que te perseguían o buscaban olvidan el sitio y pasan a su calma visible (como en RT-04 d). Hacía falta porque la búsqueda anclada (RT-25) dejaba a los que te mataron rondando el punto de reaparición: con 3 Adaptación y el Player quieto al reaparecer había **1 muerte en 5 s**; con el cambio, **0 en los 7 casos de RT-16**.
  10. Todo en **un solo commit**, «parte 3», a continuación de `28c5fb1` y `9da7ac6`.

#### Lote A · Combate en grupo
* **RT-18 (MEDIO) · entrar y salir del alcance saltaba la espera entre golpes.** `body_exited` ponía el temporizador a cero. Antes: **15 golpes en 3 s** (máximo correcto: 4), intervalo mínimo 0,183 s con espera de 1 s. Ahora el temporizador corre siempre (`_attack_timer` = «tiempo hasta poder volver a golpear»): **3 golpes**, separados por 1,000 s, el primero a 0,017 s de entrar.
* **RT-19 (MEDIO) · tres infectados se apilaban sobre el Player.** Antes: par más cercano a **1,8 px** de media, 100 % de fotogramas solapados. Ahora se paran a `DISTANCIA_CONTACTO` = 40 px del Player (menos que el alcance del golpe, 54 px, con aviso al arrancar si deja de serlo): ~65 px entre ellos y ~37 px del Player, y siguen golpeando (18 golpes). Persiguiendo a un Player que huye no se frenan.
* **RT-23 · temblor encima del Player.** Antes: **50 %** de inversiones de sentido; ahora **0 %**.
* **RT-24 · orden de los arreglos:** RT-18 se aplicó antes que RT-19, como pedía la auditoría.
* **RT-20 / RT-22 · tras morir, el Player nuevo tapaba a los infectados.** Se quitó el `y_sort` de `Game` en `main.tscn` y World coloca al Player siempre después de `InfectedSpawns` (`move_child`). Comprobado con captura en ventana real: en la vida 2, los tres Hostilidad se ven a 37 px del Player.
* **RT-54 / RT-27 · ráfaga al acabar la protección.** Se mantiene (decisión 5). Nueva prueba de tres vidas seguidas: **0 golpes mientras dura la protección y el primero a los 3,00 s** en cada vida. Parpadeo provisional en `player.gd` (`PARPADEO_PERIODO` 0,2 s, `PARPADEO_ALFA` 0,35).
* **RT-43 · dos relojes de protección.** Había uno en el Player y otro en `HealthComponent`, y un muerto podía quedar «protegido». Ahora el único reloj vive en `HealthComponent` (`grant_protection()`, `is_protected()`, `protection_remaining()`); el Player sólo lo consulta.
* **RT-44 · un oyente de `health_changed` que volvía a golpear duplicaba `died`.** Antes: **1023 emisiones** de `died` y los i-frames ignorados. Ahora el estado (salud, muerte, i-frames) queda fijado antes de emitir nada: 1 emisión.
* **RT-45 · `respawn_protection_seconds` sin validar.** Ahora se acota a [0, 10] s con aviso.

#### Lote B · IA y fichas de las fases
* **RT-32 + RT-14 · valores absurdos en un perfil.** Antes: espera 0 → 60 golpes por segundo; NaN, INF, decaimiento 0 y velocidades negativas pasaban tal cual; con daño 0 seguía «golpeando» y avisaba por la espera. Ahora `_aplicar_perfil()` sustituye cada valor fuera de rango por el del perfil de respaldo (`perfil_hostilidad.tres`) con un aviso, y con daño 0 no ataca (`_puede_golpear()`). `infected_profile.gd` gana `@export_range` en todos sus números.
* **RT-33 · el techo 0 no se respetaba.** Antes llegaba a Alerta y daba **2 golpes**; ahora nunca sale de Rutina y no golpea. Cambiar el perfil en caliente rebaja también el estado actual.
* **RT-41 / RT-42 · ajustes que rompen la calma o el sigilo.** Aviso al arrancar si con ese perfil la calma no se ve (Alerta desaparecería sin transición) o si `close_radius` deja de cubrir la distancia de llegada (sigilo a quemarropa). Ninguno de los tres perfiles reales avisa.
* **RT-46 · metadatos de fase de los marcadores.** Ahora se aceptan `profile`, `perfil` y `fase`, sin distinguir mayúsculas, tildes ni espacios; una errata avisa en vez de caer en silencio en el perfil por defecto.
* **RT-26 · marcadores dentro de un muro.** `Spawn1` tocaba el muro: pasa a (862, 64). World valida los marcadores de aparición, `PlayerSpawn` y los checkpoints contra los tiles y avisa.
* **RT-48 · holgura de la malla.** El aviso salta ahora por debajo de 2 px (antes, sólo con holgura negativa).
* **RT-25 · la Búsqueda se alejaba del sitio.** Ahora cada destino se elige en un anillo alrededor del sitio donde te perdió, de radio `vision_radius`, y se descartan los que la malla desplaza fuera. Medido con 4 semillas: ≥ 95 % del tiempo a menos de `vision_radius` + 32 px y nunca a más de `vision_radius` + 80 px.
* **RT-47 · 1693 celdas fantasma en el suelo.** Celdas de las fuentes 1 y 2 del TileSet, que no existen: no se dibujan, pero estiraban el mapa a 82×39 casillas (el real es 42×31) y daban errores al consultarlas. Se borraron por script de la línea `tile_map_data` de `Ground` en `world.tscn` (**2446 → 753 celdas**; las 753 reales, intactas byte a byte), y `_es_pisable()` exige que la fuente exista. La malla horneada es **idéntica** antes y después (mismo hash).

#### Lote C · Vida, escenas y checkpoints
* **RT-21 · el joystick se quedaba pulsado al pausar, ocultarlo o cambiar de escena.** Antes: **6 FAIL** (vector 0,98 tras pausar; el Player de la escena nueva caminaba solo 88 px en 30 fotogramas). Ahora se suelta también con `NOTIFICATION_PAUSED`, `NOTIFICATION_EXIT_TREE` y al ocultarse, e ignora toques mientras no se ve.
* **RT-34 · tras recargar la escena, el primer merodeo iba a un punto de la malla vieja.** Antes: **17 FAIL** en las cargas 2 y 3 (destinos a 58 px fuera de la malla y hasta 1235 px de distancia). World pasa a cada infectado la región de su mundo (`usar_region_de_navegacion()`), y el infectado espera a que el dueño del punto sea esa región.
* **RT-40 · sin malla, el infectado esperaba en silencio para siempre.** Ahora avisa una vez, a los 2 s, diciendo por qué.
* **RT-35 · ventanas en las que el Player no reaparecía** (si el mundo salía y volvía al árbol, o si moría al nacer). Antes: 2 FAIL. Ahora reaparece al volver al árbol, y morir al nacer vuelve a intentarlo hasta 3 veces y luego da un error claro en vez de seguir sin fin.
* **RT-36 · un checkpoint activado en el `_ready` de otro nodo se perdía.** `_ready` de World sólo pone `PlayerSpawn` si no hay checkpoint; `activar_checkpoint()` acepta cualquier valor y rechaza instancias liberadas.
* **RT-50 · World buscaba al Player muerto por nombre.** Ahora guarda una referencia (`_player_activo`): sólo queda el Player nuevo y el muerto se libera.

#### Lote D · Pruebas, repositorio y textos
* **RT-28 · comentarios que no decían la verdad.** Corregidos en `infected.gd` (golpe, cuerpos circulares, cuatro conductas, Rutina, Alerta tras 3-B, búsqueda anclada), `infected_profile.gd`, `health_component.gd`, `camera_controller.gd` (`set_target()` hoy no lo llama nadie), `virtual_jostick.gd` (el Player lee `InputManager`, no `get_vector()`), `player.gd` y `world.gd`. En este dev_log se anotaron las líneas 59, 500, 709 y la tarea del roadmap, que ya estaba hecha. **`AGENT.md` §3 y el GDD v2 §09 no se tocan sin autorización** (ver Próximos Pasos).
* **RT-29 · `test_rt06_respawn_names.gd` no ejecutaba `world.gd`:** borrada; su cobertura está en `test_rt06_integration` y `test_ciclo_de_vida`.
* **RT-30 · la prueba de RT-10 daba 2 FAIL falsos en headless y en 4:3.** La cabecera decía `--headless`, donde la ventana es de 64×64. Ahora indica ejecutarla con ventana, salta las comprobaciones de tamaño en headless con un aviso, y el criterio depende del aspecto: en 16:9 o más, alto 720; más cuadrada, ancho 1280.
* **RT-31 · repositorio.** `.gitignore` ignora `*.apk`, `*.aab`, `*.idsig`, `*.keystore` y `*.jks`; se versionan los `.uid` de las pruebas; se borran las dos imágenes sin uso (decisión 7) y entra la línea en blanco de `infected_profile.gd` del desarrollador (H-4).
* **RT-37 · la base del joystick cargaba su imagen desde la caché `.godot/imported`.** Ahora la enlaza como recurso externo por uid (`circulo_negro_base_placeholder.jpeg`). La prueba de RT-10 comprueba que la escena la declara como dependencia: falla con la escena anterior y pasa con la nueva.
* **RT-49 · la malla suponía las capas de tiles en el origen.** Si se movía una en el editor, los muros se movían y la malla no. Ahora los contornos se calculan en el espacio de la región a partir de la transformada de `Walls`, con aviso si `Ground` y `Walls` no están alineadas. Desplazando las capas 16 px, la malla se desplaza 16 px; con el mapa real sigue idéntica (mismo hash).

#### Lote E · Diferidos, con su disparador (en Próximos Pasos)
RT-38 (horneado síncrono), RT-39 (rendimiento con muchos infectados, junto a L-1), RT-51 (Google Play), RT-52 (repath al mismo destino), RT-53 (pantallas de 90/120 Hz) y RT-55 (estado de partida entre escenas). RT-08 sigue aplazado al Capítulo 1.

* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [infected_profile.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected_profile.gd) | [health_component.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/health_component.gd) | [player.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/player.gd) | [camera_controller.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/camera_controller.gd) | [world.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/world.gd) | [navigation_baker.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/World/navigation_baker.gd) | [virtual_jostick.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/UI/virtual_jostick.gd) | [main.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/main.tscn) | [world.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/World/world.tscn) | [virtual_jostick.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scenes/UI/virtual_jostick.tscn) | `.gitignore` | pruebas en `Tests/`.
* **Verificación (regresión completa, todo en verde):** salud 38/38, integración RT-06 29/29, RT-09 21/21, RT-04 16/16, arranque de navegación 40/40, RT-16 38/38, RT-02 4/4, Alteración investiga 12/12, combate en grupo 17/17, perfiles y marcadores 28/28, ciclo de vida 8/8, roce con esquinas PASS (el más largo, 0,32 s) y RT-10 11/11 con ventana real en 2400×1080, 1600×720, 1280×720 y 1024×768 (9/9 en headless, sin las de tamaño). Los únicos avisos y errores de la regresión son los que las pruebas provocan a propósito; el juego normal no da ninguno.
* **Pendiente:** verlo en el teléfono (tarea 5.5): combate en grupo, parpadeo al reaparecer, joystick al bajar la barra de notificaciones y la búsqueda alrededor del sitio.

---

### Decisiones de diseño y reconciliación de la documentación (Hito 009 cerrado → Hito 010)
* **Sistema:** Documentación / Diseño / Planificación
* **Origen:** revisión del agente DEV al cerrar el Hito 009 y los tres lotes del Red Team. El GDD v2, el roadmap, el blueprint, el dashboard y la bitácora seguían describiendo el estado de septiembre (190 líneas, nunca en un teléfono, combate «sin decidir»).
* **Decisiones del desarrollador (2026-12-08):**
  1. **Hay combate**, a corta y a larga distancia. No es un shooter 2D: el sigilo sigue siendo el pilar y el combate es un recurso. Cierra la decisión 4 del GDD v2 (§21), abierta desde mayo. Consecuencias anotadas: vida del infectado y reacción al golpe (paso 9 del blueprint), botones de atacar y apuntar, recalibrar las fases. Se diseña **después del Hito 011**, con el bucle de sigilo cerrado.
  2. **El InputManager leerá teclado** además del joystick, desde la tarea 10.1. Cierra la decisión 12 (vía PC) y la deuda de las acciones de teclado sin usar. Se mantiene la convención: ningún sistema lee el joystick ni el teclado directamente.
  3. **El siguiente hito es el 010, ruido y sigilo completo**, en cinco tareas (10.1 modos de movimiento, 10.2 ruido emitido, 10.3 oído, 10.4 botones, 10.5 indicador). Antes de 10.3 el desarrollador decide dos cosas de diseño: si el oído atraviesa muros (el DEV recomienda sí, sin rayo) y si el ruido sostenido puede encender Persecución sin verte (el DEV recomienda no: tope de agitación bajo 1,0). Antes de 10.4, si agacharse es interruptor o mantener pulsado (el DEV recomienda interruptor).
  4. **Autorizado tocar `AGENT.md` §3 y el GDD v2 §09** (pendiente de RT-28): la estructura de carpetas describe las que existen y la cámara sigue al Player por el grupo «player».
* **Qué se actualizó (todo con el estado medido el 2026-12-08: 34 commits, 2422 líneas de producción, 3074 de pruebas, 13 guiones, 262 comprobaciones, 55 hallazgos del Red Team):**
  - [gdd_v2_antesala_2032.html](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/docs/gdd/gdd_v2_antesala_2032.html) → **v2.1**: estado de las mecánicas (§4), tabla «lo que hay en código» de las tres fases (§5), árbol de escena real y convenciones 05–08 (§9), métricas, progreso en tres barras y el teléfono resuelto (§10), pantalla cerrada y botones del combate (§11), hoja de ruta hacia 010 y 011 (§19), riesgos (§20), decisiones 4, 11, 12 y 14 (§21), historial de revisiones (§22).
  - [roadmap_antesala_2032.html](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/docs/gdd/roadmap_antesala_2032.html) → **rev. 3**: cabecera y barras, lista de lo cerrado desde el 18 sep, Bloque 5 cerrado (5.5 pendiente de medir), nueva sección **04 — Hito 010** con las cinco tareas y su verificación, 012 = combate, decisiones con las tres abiertas del 010, tabla 06 con los valores en código por fase y filas nuevas (contacto 40 px, daño por fase, protección 3 s, pruebas), riesgos y candado.
  - [blueprint_infectados.html](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/docs/gdd/blueprint_infectados.html): pasos 4 a 7 marcados como hechos con lo verificado, paso 8 = oído (dónde encaja: `_oir()` junto a `_percibir()`, dos columnas nuevas en `InfectedProfile`), paso 9 = vida del infectado tras el 011, decisiones 9 y 10 abiertas con recomendación.
  - [antesala_dev_dashboard.html](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/docs/gdd/antesala_dev_dashboard.html) → **v1.1**: Steam → Google Play (el GDD v2 ya lo decía), estado al 8 dic en la Fase 1, velocidades del prompt a 180/320/90.
  - [bitacora.md](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/docs/bitacora.md) → **2.1**: tres barras en lugar de ≈40 %, estado por sistemas real, Hito 009 cerrado y Hito 010 como objetivo actual, registro con fechas y commits.
  - [AGENT.md](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/AGENT.md) §3: carpetas reales (`docs/gdd`, `docs/red-team`, `juego-zombies-2d/{Assets,Resources,Scenes,Scripts,Tests}`); fuera `assets/` y `src/` de la raíz, que nunca existieron. Ninguna regla cambia.
* **No se tocó:** `antesala_zombies_2032_gdd_definitivo.html` (GDD v1), que sigue siendo el documento fundacional del universo y manda sobre identidad y lore.
* **Verificación:** los cinco HTML pasan un comprobador de etiquetas balanceadas; cada sustitución exigió que el texto original apareciera exactamente una vez (48 en el GDD, 27 en el roadmap, 16 en el blueprint, 21 en el dashboard).
* **Regla nueva (GDD v2 §22):** cuando un hito se cierra, estos documentos se actualizan en el mismo commit que el `dev_log.md`, para que no vuelvan a quedarse tres meses atrás.

---

### Hito 010 · Tarea 10.1 (modos de movimiento: agachado, caminar y correr)
* **Sistema:** Player / InputManager / Entrada
* **Decisión:**
  1. **Tres modos de marcha en el Player:** `enum MoveMode { CROUCH, WALK, RUN }`, a 90, 180 y 320 px/s (GDD v2 §4). Las tres velocidades se exportan en `player.gd` (`crouch_speed`, `speed`, `run_speed`) y sólo `_velocidad_de()` las relaciona con el modo. `speed` conserva su nombre y es la de caminar, igual que en el infectado `speed` convive con `alert_speed` y `wander_speed`: renombrarla no aportaba nada y es un nombre público.
  2. **El InputManager entrega intenciones; el Player decide el modo.** `is_run_requested()` e `is_crouch_requested()` combinan teclado y táctil, y `_resolver_modo()` del Player las convierte en un modo en cada paso de física. Lo que algún día impida un modo (aguante, un conducto donde no se cabe de pie) se escribirá ahí, porque es el Player quien sabe si puede.
  3. **Prioridad: correr > agacharse > caminar.** Correr es la huida: quien lo pide lo pide en peligro, y un botón de huir que no responde es lo peor que puede pasar en un juego de sigilo. Además, si agacharse acaba siendo un interruptor en el táctil (recomendación para la 10.4), es la única prioridad que deja huir sin quitarlo antes. Al soltar correr con agacharse todavía pedido, vuelve a agacharse.
  4. **Teclado** (decisión del 2026-12-08): acciones nuevas `run` (Shift) y `crouch` (Ctrl) en `project.godot`, escritas con el mismo formato que las `move_*`, que ya existían y nadie leía. `get_move_direction()` suma joystick y teclado y limita la suma a longitud 1: sigue siendo analógica (medio joystick, media velocidad) y dos fuentes a la vez no dan más velocidad que una.
  5. **Táctil preparado, sin botones:** `set_run_intent()` y `set_crouch_intent()` son la puerta de los botones de la 10.4, como `set_joystick_vector()` lo es del joystick. Admiten tanto un botón que se mantiene como un interruptor: el botón decide y aquí sólo llega el estado. Quien empuja un estado lo suelta al perder el foco (RT-09, RT-21).
  6. **El modo se conserva quieto:** agachado y quieto sigue en `CROUCH`. Cuánto ruido hace quien no se mueve lo decide la 10.2. Y el Player reaparecido obedece la intención que siga pulsada, igual que el joystick tras la decisión de RT-09.
  7. **Aviso al arrancar** si las velocidades dejan de cumplir 0 < agachado < caminar < correr (convención 7): desordenadas no rompen nada, pero los modos pierden su sentido.
* **Archivos:** [player.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/player.gd) | [input_manager.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Core/input_manager.gd) | [project.godot](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/project.godot) | [test_modos_movimiento.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_modos_movimiento.gd) | [test_modos_movimiento.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_modos_movimiento.tscn) (y su `.uid`, generado con `--import`, que no tocó nada más).
* **Verificación:**
  - Prueba nueva `Tests/test_modos_movimiento.tscn`, sobre `main.tscn` real y con los infectados retirados para medir sólo la marcha. **Antes del cambio: 6 PASS, 26 FAIL** (los seis que ya pasaban son el joystick analógico, quedarse quieto y reaparecer). **Después: 38/38**, sin errores ni avisos.
  - Velocidades medidas por desplazamiento real durante 0,2 s: **90,0 · 180,0 · 320,0 px/s** exactos; diagonal con teclado, 180,0; medio joystick, 90,0 caminando y 160,0 corriendo; joystick y teclado a la vez hacia el mismo lado, 180,0 (no 360); Player reaparecido con «run» pulsado, 320,0.
  - Teclas de verdad por el InputMap (`Input.parse_input_event`): **Ctrl + D se agacha** (el modificador no impide mover: la acción sin modificadores acepta la tecla con Ctrl apoyado) y **Shift + → corre**.
  - Aviso de velocidades, con una escena temporal ya borrada: no salta con los valores por defecto; salta con agachado a 200 y con NaN.
  - **Regresión completa, idéntica a la línea de base medida antes del cambio:** salud 38/38, Alteración investiga 12/12, ciclo de vida 8/8, combate en grupo 17/17, arranque de navegación 40/40, perfiles y marcadores 28/28, RT-02 4/4, RT-04 16/16, RT-06 29/29, RT-09 21/21, RT-10 9/9 (sin ventana), RT-16 38/38 y roce con esquinas PASS (el más largo, 0,32 s). Los mismos avisos y errores provocados a propósito, ninguno nuevo.
  - **Arranque del juego:** 600 fotogramas de `main.tscn` sin ventana, sin un solo error ni aviso.
* **Hallazgo del montaje de la prueba:** el mapa de pruebas no tiene ningún círculo de suelo libre de 140 px. Con ese radio la primera versión medía en (0, 0), dentro de un muro, y fallaba por otra razón. Ahora usa 100 px (el mismo que `test_combate_grupo`) y comprueba que lo encontró.
* **No verificado:** que el motor suelte Shift o Ctrl si la ventana pierde el foco con la tecla pulsada. Godot lo hace al desactivarse la ventana en escritorio, pero sin ventana no se puede provocar. Probarlo jugando con Alt+Tab.
* **Pendiente:**
  - Jugarlo en PC con teclado. En el teléfono no hay forma de correr ni agacharse hasta los botones de la 10.4.
  - **Correr con el joystick a medias (decisión para la 10.4):** la velocidad sigue siendo analógica, así que corriendo con el joystick al 70 % se va a 224 px/s, casi lo mismo que un Hostilidad (220). Valorar si con el botón de correr pulsado se debe ir siempre a 320.
  - **Ruido por modo o por velocidad (decisión para la 10.2):** medio joystick sin agacharse va a 90 px/s, la velocidad de agachado, pero en modo caminar.
  - **Agacharse hoy sólo cambia la velocidad:** la vista del infectado te detecta igual mientras te mueves. El ruido 0 llega con la 10.2 y la 10.3. El GDD dice que Alteración sólo ve «movimiento amplio» y Adaptación «registra movimiento leve»: si agacharse debe además esquivar la vista de alguna fase es otra decisión de diseño.
  - Sin señal visual del modo: llegará con el arte y con el indicador de la 10.5.
  - **Exportación web:** Ctrl + W cierra la pestaña del navegador. Si algún día se publica en itch.io para navegador, agacharse necesita otra tecla.

---

## 2026-12-09

### Hito 010 · Tarea 10.2 (ruido emitido por el Player)
* **Sistema:** Player
* **Decisión:**
  1. **El Player dice cuánto ruido hace** con `noise_level()`, igual que dice su silueta (`media_silueta()`) o si está protegido (`is_protected()`): el infectado lo preguntará en la 10.3 y el Player no sabe quién escucha.
  2. **Ruido por modo, no por velocidad** (decisión del desarrollador, 2026-12-09): agachado 0, caminar 1 y correr 3 (GDD v2 §4), exportados en `player.gd` junto a las velocidades (`crouch_noise`, `walk_noise`, `run_noise`) y relacionados con el modo sólo en `_ruido_de()`. Con medio joystick se camina a 90 px/s, la velocidad de agachado, y suena a caminar: agacharse es la acción de sigilo que el jugador elige y ve, mientras que la inclinación del pulgar no se ve ni se controla bien en un teléfono. Si el ruido dependiera de la velocidad, agacharse sobraría con joystick.
  3. **Quieto no hace ruido**, en ningún modo. `is_moving()` mide la velocidad que le queda al Player después de `move_and_slide()`, con el mismo umbral que usa hoy la vista del infectado (`MOVIMIENTO_MINIMO_CUADRADO`, 0,001 px²/s²). Empujar un muro de frente es estar quieto, y deslizarse por él es moverse: lo que el ojo ve moverse es lo que el oído oye.
  4. **Escala en `float`**, la misma con la que cada fase comparará su umbral de oído (3 · 1 · 1). Deja sitio a valores intermedios sin cambiar la interfaz.
  5. **Aviso al arrancar** si los ruidos dejan de cumplir 0 ≤ agachado < caminar < correr. Va junto al de velocidades, ahora los dos en `_comprobar_ajustes_de_marcha()`.
  6. **Sin señal por ahora:** nadie necesita enterarse de un cambio de ruido. El indicador de la 10.5 la añadirá si le hace falta.
* **Archivos:** [player.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Player/player.gd) | [test_modos_movimiento.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_modos_movimiento.gd)
* **Verificación:**
  - `Tests/test_modos_movimiento.tscn` ampliada en vez de duplicar su montaje: cada caso de marcha comprueba también el ruido, y hay casos nuevos de quieto en cada modo, contra un muro de frente y deslizándose, con medio joystick y al morir. **Antes del cambio: 45 PASS, 27 FAIL**; fallan sólo las 27 de ruido y las de la 10.1 siguen en verde. **Después: 72/72**, sin errores ni avisos.
  - Medido: en marcha 0,0 · 1,0 · 3,0 según el modo, también con teclas de verdad, por táctil y tras reaparecer; quieto, 0,0 en los tres modos; contra un muro de frente avanza 0,00 px en 10 pasos y su ruido es 0,0; en diagonal contra el muro se desliza 12,73 px en 6 pasos y suena a caminar; con medio joystick, 1,0 caminando y 3,0 corriendo; justo al morir pasa de 3,0 a 0,0.
  - Avisos, con una escena temporal ya borrada: ninguno con los valores por defecto. Salta el de velocidades con agachado a 200, y el de ruidos con agachado a 2, con un ruido negativo, con correr igual que caminar y con NaN.
  - **Regresión en dos copias.** En la copia de trabajo, con las dos pruebas sin commitear del desarrollador (cuarto marcador `Spawn4` y `mostrar_vision = true`), todo sale igual que la línea de base medida esta mañana antes del cambio. En una copia limpia sin esas dos pruebas, todo sale igual que la regresión del 2026-12-08: salud 38/38, Alteración investiga 12/12, ciclo de vida 8/8, combate en grupo 17/17, arranque de navegación 40/40, perfiles y marcadores 28/28, RT-02 4/4, RT-04 16/16, RT-06 29/29, RT-09 21/21, RT-10 9/9 sin ventana, RT-16 38/38 y roce con esquinas PASS (el más largo, 0,32 s). En las dos, lo único que cambia es esta prueba, de 38 a 72.
  - **Arranque del juego:** 600 fotogramas de `main.tscn` sin ventana en las dos copias, sin un solo error ni aviso.
* **Hallazgo para el FIX:** `test_rt16_respawn` supone exactamente tres infectados. Con el cuarto marcador de prueba del desarrollador, el reparto de perfiles y posiciones de `_montar()` se sale de sus listas, el montaje se corta y la prueba pasa de 38 comprobaciones a 7 con 18 errores de script, y aun así termina en verde. Debería aceptar cualquier número de infectados, y un error de script debería contar como fallo.
* **Pendiente:**
  - **10.3:** la vista del infectado debe preguntar `is_moving()` en vez de leer la `velocity` del Player, para que el umbral de movimiento viva sólo en el Player.
  - Ruidos puntuales (lanzar objetos en la v1.1, puertas): `noise_level()` es el ruido continuo de la marcha. Lo puntual necesitará otro mecanismo cuando llegue.
  - Hoy nadie oye: el efecto se verá jugando cuando exista la 10.3.

---

## 2026-12-11

### Hito 010 · Tarea 10.3 (oído del infectado y medidor de sospecha)
* **Sistema:** Infectados / Perfiles de fase
* **Decisiones del desarrollador (2026-12-11):**
  1. **El oído atraviesa muros.** Sólo cuenta la distancia, sin rayo.
  2. **Hasta dónde llega un ruido:** el radio de escucha del GDD es el de caminar (64 · 96 · 160 px) y un ruido de nivel N llega N veces más lejos, así que correr se oye al triple (192 · 288 · 480 px). Con un radio fijo, correr no atraería a nadie más que caminar, y esa es la tensión que pide el GDD.
  3. **Oírte sí puede llevar a la persecución**, con un **medidor de sospecha** (idea del desarrollador). La vista y el oído llenan el mismo medidor, la agitación de siempre: la vista de golpe (RT-03 no cambia) y el oído poco a poco. Lleno, te persigue aunque no te haya visto. Vale para Hostilidad y Adaptación, que lo llena antes; Alteración nunca persigue (GDD).
  4. **Agacharse no es un botón de desaparecer.** A quemarropa (`close_radius`) te oye moverte aunque vayas agachado, igual que ya te ve aunque estés quieto. La persecución sigue mientras te vea **o te oiga**; si deja de hacer las dos cosas te busca donde te notó por última vez, con el medidor bajando despacio, y si vuelve a oírte va otra vez a por ti.
  5. Se descartó que siguiera persiguiendo unos segundos sin verte ni oírte: habría cambiado también cómo te pierde de vista hoy y haría escapar más difícil de lo que plantea el GDD.
* **Implementación:**
  - `InfectedProfile`, grupo «Oído»: `hearing_radius`, `noise_threshold` y `agitacion_por_ruido` (cuánto sube la sospecha por segundo y por unidad de ruido). Alteración 64 · 3 · 0,2; Hostilidad 96 · 1 · 0,16; Adaptación 160 · 1 · 0,2. Se validan al aplicarse como los demás campos (RT-32).
  - `infected.gd`: `_oir()` junto a `_percibir()`. Al Player se le busca una vez por fotograma (`_jugador()`) y se le pasa a los dos sentidos; primero mira y, si no te ve, escucha. Oírte copia el sitio del ruido en la memoria y sube la agitación: de golpe hasta `AGITACION_AL_OIR` (0,3: se le ve girarse e ir a mirar, sin saltar de Rutina a Alerta y vuelta) y desde ahí a `agitacion_por_ruido` × ruido por segundo, contra el decaimiento de siempre. A quemarropa, moverse suena como caminar (`RUIDO_A_QUEMARROPA`).
  - `_evaluar_transiciones(visto, oido)`: sólo cambia la regla de Persecución, que ahora termina cuando ni te ve ni te oye. Lo demás ya estaba: con sospecha pasa a Alerta e investiga, y con el medidor lleno, a Persecución.
  - La vista pregunta `is_moving()` al Player en vez de leerle la velocidad: el umbral de movimiento vive sólo en el Player (pendiente de la 10.2).
* **Archivos:** [infected.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected.gd) | [infected_profile.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Scripts/Infected/infected_profile.gd) | los tres `perfil_*.tres` | [test_oido.gd](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_oido.gd) | [test_oido.tscn](file:///c:/Users/HERICK/Desktop/PROJECT-FROST/juego-zombies-2d/Tests/test_oido.tscn) (y su `.uid`, generado con `--import`, que no tocó nada más).
* **Verificación:**
  - `Tests/test_oido.tscn`, nueva, sobre `main.tscn` real. Para medir el oído sin la vista, el infectado se queda «de oreja»: clavado, sin girar la cabeza y de espaldas al Player. **Antes del cambio: 16 PASS, 28 FAIL**; pasaban sólo los casos negativos, ciertos porque nadie oía, y dos verificaciones del roadmap que ya se cumplían. **Después: 46/46.**
  - Alcance: cada fase con cada ruido al 85 % y al 115 % de su alcance; lo oye dentro y no fuera. Alteración no oye caminar, y agachado no se oye fuera del alcance a quemarropa.
  - A través de un muro: lo oye correr a 180 px con el muro en medio y sin verlo (sospecha 0,42 tras 0,3 s), y recuerda el sitio del ruido.
  - Medidor, de la primera vez que te oye a la persecución: **Hostilidad 8,72 s caminando y 1,73 s corriendo; Adaptación 4,10 s y 1,22 s**, al fotograma con lo que da su perfil. Alteración, 6 s oyéndote correr: Alerta con el medidor lleno y nunca Persecución.
  - Persecución de oído: sigue mientras te oye; agachado a 173 px pasa a buscarte con la memoria a 5,3 px de donde te oyó; caminando a 77 px vuelve a perseguirte en 0,12 s.
  - Quieto, o protegido al reaparecer: no te oye.
  - **Verificación del roadmap:** corriendo 0,5 s al otro lado de un muro lo pone en Alerta (sospecha 0,50) sin verte, y viene: su ruta al sitio baja de 186 a 38 px en 2 s y, al llegar, te encuentra. Agachado a 70 px de un Alteración durante 3 s, nada. Huyendo a 320 px/s de un Hostilidad que te persigue, la distancia pasa de 100 a 172 px en 0,7 s.
  - **Regresión en dos copias.** En una copia limpia, sin las pruebas del desarrollador, las 14 pruebas anteriores salen idénticas a la regresión del 2026-12-09: salud 38/38, Alteración investiga 12/12, ciclo de vida 8/8, combate en grupo 17/17, arranque de navegación 40/40, perfiles y marcadores 28/28, RT-02 4/4, RT-04 16/16, RT-06 29/29, RT-09 21/21, RT-10 9/9 sin ventana, RT-16 38/38, roce con esquinas PASS (el más largo, 0,32 s) y modos de movimiento y ruido 72/72. En la copia de trabajo, con `Spawn4` y el cono encendido, salen las mismas comprobaciones en verde que el 2026-12-09. `test_rt16_respawn` sigue rota por el cuarto infectado (7 PASS, 18 errores) y da 21 avisos en vez de 25: faltan 3 «sin malla» de infectados de los mundos que esa prueba deja montados al romperse. Comprobado ejecutándola en una copia sin la 10.3, que vuelve a dar 25.
  - Arranque del juego: 600 fotogramas de `main.tscn` sin ventana en las dos copias, sin un solo error ni aviso.
* **Hallazgo del montaje de la prueba:** la primera versión de `_ruido_en()` dejaba un paso con el Player donde y como lo dejó el caso anterior, y los casos de «fuera de alcance» oían ese ruido viejo: 10 FAIL que no eran del código. Ahora cada medida empieza con todo colocado y un paso en silencio.
* **Pendiente:**
  - **La sospecha tiene que leerse.** Hoy la enseña la conducta: se gira, va a mirar y luego corre. Una señal sobre la cabeza llegará con el arte.
  - Afinar jugando los tiempos de sospecha y los radios (tarea 5.5): son puntos de partida.
  - **Para el Red Team:** con el infectado quieto y el Player justo en el borde de su alcance, Persecución y Búsqueda podrían alternarse de un fotograma a otro. Jugando no debería darse, porque el perseguidor se acerca y la distancia cambia; conviene vigilarlo.
  - RT-05 (resto) sigue latente, pero el oído no lo provoca: cada vez que oye escribe un sitio nuevo en la memoria.

### Dibujo de depuración del oído (encendido por defecto mientras se afina)
* **Decisión del desarrollador (2026-12-11):** dibujar los rangos de oído de los infectados para afinarlos jugando, encendido por defecto por ahora.
* **Implementación:** `@export var mostrar_oido = true` en `infected.gd`. `_draw()` se divide en `_dibujar_oido()`, debajo, y `_dibujar_vision()`, el cono de siempre, encima. Tres círculos azules: a quemarropa (`close_radius`), caminando (`hearing_radius` × ruido de caminar, trazo más grueso) y corriendo (× ruido de correr, más tenue). Sólo se dibujan los ruidos que llegan a su umbral, así que Alteración sólo tiene el de correr. Los ruidos de caminar y correr se los pregunta al Player para no copiar sus números; sin Player a la vista, la escala del GDD (1 y 3). No depende de la mirada: se dibuja al aplicar el perfil y no en cada fotograma, así que encendido solo no añade trabajo por fotograma.
* **Verificación:** fotogramas reales renderizados con el grabador de Godot (`--write-movie`), en la copia de trabajo (cono y oído) y en una copia limpia (sólo oído): los círculos se ven. Con el primer azul, claro y transparente, apenas se leían sobre el suelo gris; se pasó a un azul saturado (alfa 0,8 y 0,5) con trazo de 2 px para caminar. Regresión completa en las dos copias con el dibujo encendido: idéntica a la de la 10.3 sin él, con RT-16 38/38 en la copia limpia y el oído 46/46 en las dos.
* **Pendiente:** apagarlo antes de medir el rendimiento en el teléfono (tarea 5.5) y antes de publicar, y retirarlo cuando el oído esté afinado.

---

## Convenciones de Arquitectura

1. **Estructura de Carpetas:**
   * Todos los scripts de jugabilidad se guardan en subcarpetas temáticas de `Scripts/` (e.g., `Scripts/Player/`, `Scripts/UI/`).
   * Todas las escenas empaquetadas se guardan en subcarpetas temáticas de `Scenes/` (e.g., `Scenes/Player/`, `Scenes/UI/`).

2. **Control de Cámara:**
   * Las cámaras de seguimiento dinámico deben ser hermanas del objetivo (nunca hijas) para evitar bucles de transformaciones.
   * Usar siempre el suavizado nativo del motor (`position_smoothing`) en lugar de interpolaciones por código que entren en conflicto con el motor.

3. **Suelo y navegación:**
   * La capa `Ground` define el espacio caminable, no sólo el aspecto. No se pinta suelo bajo un muro sólido y opaco.
   * Colisión y navegación son sistemas independientes en Godot: nada garantiza que coincidan salvo que el mapa se dibuje de forma que coincidan.
   * **La malla de navegación se hornea en ejecución a partir de los tiles, encogida el radio del cuerpo más un margen.** El polígono por tile del TileSet queda apagado: llega hasta el filo del muro, y ahí no cabe un cuerpo. Se conserva pero no se usa, así que editarlo no tiene ningún efecto.
   * **La holgura debe cubrir el semieje MAYOR del cuerpo, no su radio.** El horneado supone un agente circular, así que una cápsula alta en un juego cenital pide su media altura. Por eso los cuerpos que navegan son círculos: en vista desde arriba la forma de colisión es la huella en el suelo, no la silueta del sprite.
   * **Antes de la primera consulta de ruta hay que esperar a que el mapa esté sincronizado _y_ tenga la malla dentro**: `NavigationServer2D.map_get_iteration_id() != 0` y, además, `map_get_closest_point_owner()` con un RID válido. En Godot 4.6 la malla entra de forma asíncrona y la primera iteración puede llegar vacía; con ella `map_get_closest_point()` devuelve (0, 0) (2026-12-03). Nunca contando fotogramas: el número cambia según el contexto y el dispositivo.
   * **El dueño del punto tiene que ser la región del propio mundo**, no cualquiera: al recargar la escena el mapa conserva un instante la región de la carga anterior (RT-34, 2026-12-08). World se la pasa a cada infectado con `usar_region_de_navegacion()`; sin malla, el infectado avisa a los 2 s en vez de esperar en silencio (RT-40).
   * El recálculo de ruta va **por temporizador y con desfase propio por entidad**, nunca cada fotograma.
   * **La navegación se valida con un agente que tenga el mismo cuerpo que va a recorrerla.** Un punto sin cuerpo pasa por sitios que no existen, y una ruta correcta no es lo mismo que una ruta recorrible.

4. **Capas de colisión:**
   * Capa 1 Mundo · capa 2 Player · capa 3 Infectados. Se declaran con nombre en `project.godot`.
   * Player e infectados enmascaran **sólo la capa 1**: chocan con el mundo, se atraviesan entre sí. El daño se resolverá por zona de detección, no por empujón físico.
   * La separación entre entidades se hace con repulsión propia, no con la evitación del `NavigationAgent2D`.
   * **El radio de llegada debe ser mayor que el de separación**, o la repulsión saca a la entidad de «he llegado» y aparece un rebote permanente.

5. **Instanciación del Player:**
   * El Player nunca se coloca a mano en una escena de mundo. Cada mundo lo instancia desde `player.tscn` en su `_ready()` y lo posiciona sobre su `Marker2D` `PlayerSpawn`.
   * En `main.tscn`, `World` debe permanecer **antes** de `CameraController` en el árbol. Los nodos nuevos que se agreguen al final no rompen esta regla.

6. **Referencias entre entidades y percepción:**
   * Una entidad se localiza **por grupo**, nunca por `NodePath` escrito a mano ni por referencia guardada. `is_instance_valid()` devuelve `true` para un nodo sacado del árbol pero no liberado, y con él se lee una posición obsoleta; el grupo deja de contenerlo de inmediato.
   * La memoria de una posición se guarda **copiando el `Vector2`**, nunca apuntando al nodo. Una referencia sigue moviéndose; una copia es lo que se recuerda.
   * Un mismo dato no se duplica en dos campos que puedan divergir. Si la memoria es también el destino, es un solo campo.
   * **Un único punto de cada script sabe que otra entidad existe.** Cuando cambie la forma de percibirla, se toca ahí y en ningún otro sitio.
   * **Lo que el Player es y hace lo dice el Player.** Su silueta, si está protegido, si se mueve y cuánto ruido hace se le preguntan (`media_silueta()`, `is_protected()`, `is_moving()`, `noise_level()`) en vez de leerle el estado por dentro: así cada criterio vive en un solo sitio (2026-12-09, tarea 10.2). Desde la 10.3 la vista también pregunta `is_moving()`.
   * **Un solo medidor de sospecha para todos los sentidos**: la agitación. La vista lo llena de golpe y el oído poco a poco; las transiciones sólo miran el medidor y si te ve o te oye ahora mismo. Al Player se le busca una vez por fotograma y se le pasa a cada sentido (2026-12-11, tarea 10.3).
   * Los cambios de estado **no adelantan trabajo caro**. Un estado que oscila en el borde de su condición lo dispararía cada fotograma; el temporizador es la única autoridad sobre cuándo se recalcula una ruta.

7. **Fallos silenciosos:**
   * **Un número que puede desincronizarse de otro que vive en otro archivo lleva un aviso al arrancar.** Hoy son: la holgura de la malla contra el radio real del cuerpo (avisa por debajo de 2 px, RT-48), `vision_mask` contra cero, `DISTANCIA_CONTACTO` contra el alcance del golpe (RT-19), y la coherencia de cada perfil: calma visible (RT-41), sigilo a quemarropa (RT-42) y velocidad frente a `DISTANCIA_PUNTO_RUTA`. Los valores fuera de rango de un perfil se sustituyen con aviso (RT-32), y los marcadores de aparición y los checkpoints se validan contra los tiles (RT-26).
   * **Un ajuste de depuración que apaga un sistema entero tiene que gritar por consola** mientras esté puesto. Estos fallos no rompen nada: producen un juego que funciona y se siente mal, y eso no lo detecta ninguna prueba automática.
   * **Con Godot abierto, un `.gd` editado desde fuera puede revertirse sin avisar** cuando el editor vuelca su buffer encima.
   * **Antes de commitear se lee el diff completo, no la lista de archivos.** Un valor de prueba —`search_duration` a 10000— se coló así en el commit del 16 de septiembre. Los ajustes temporales viven en los mismos archivos que el trabajo bueno, y preparar el commit archivo por archivo no los distingue.

8. **Verificación:**
   * Se verifica con guiones headless **contra el mundo real cargado como escena**, nunca contra un arnés que lo instancie dentro de otra cosa: medir así dio 16 fotogramas de sincronización cuando en el juego real son 3.
   * **Las pruebas se versionan en `Tests/`** (decisión del desarrollador, dic 2026; revierte la retirada del 18 sep). Sólo contiene código de prueba, nada que el juego necesite, y `export_presets.cfg` la excluye del paquete con `exclude_filter="Tests/*"`. Cada resultado se sigue anotando aquí con su valor medido y nunca con un «funciona»: el número en este documento es la autoridad; el guion es la forma de volver a obtenerlo.
   * **Una prueba que toque al Player, al joystick o a cualquier autoload se ejecuta como escena** (`godot --headless res://Tests/<x>.tscn`), nunca con `-s`: en ese modo los autoloads no existen y `player.gd` no compila (`Identifier not found: InputManager`). No se añade `class_name InputManager` para esquivarlo: chocaría con el nombre del autoload.
   * **Se valida la pregunta correcta.** «¿La ruta es correcta?» y «¿el cuerpo puede recorrerla?» son distintas, y medir sólo la primera dejó un fallo escondido durante semanas.
   * Una prueba tiene que **poder fallar**, y **no puede depender del estado que le dejó la anterior**. Las dos trampas ya han mordido: una recorría una lista vacía, y otra daba verde porque el infectado venía en el estado adecuado por casualidad.
   * **Una prueba de pausa monta la escena en `PROCESS_MODE_PAUSABLE` explícito y la raíz de la prueba en `ALWAYS`**: si la escena heredase `ALWAYS`, la pausa no le afectaría y la prueba daría verde con el fallo presente (REF-01, auditoría del 2026-12-08). Y una prueba que coloca entidades a mano lo hace en suelo abierto comprobado (círculo completo navegable): un punto dentro de un muro falsea el escenario.
   * El código de producción **no conserva andamiaje de depuración**. Lo que haga falta para mirar se añade mientras se mide y se retira después. **Excepciones vigentes:** el dibujo del cono de visión de `infected.gd`, hasta que el sprite del infectado muestre su dirección (decisión del 2026-12-06), y el dibujo del oído (`mostrar_oido`), encendido por defecto desde el 2026-12-11 mientras se afina el oído; hay que apagarlo antes de la tarea 5.5 y antes de publicar.

9. **Entrada:**
   * El `InputManager` es el único que lee el teclado y el único al que el joystick y los botones táctiles entregan su estado. La jugabilidad le pide **intenciones** (dirección, «quiere correr», «quiere agacharse»), nunca teclas ni acciones (2026-12-08, tarea 10.1).
   * Las fuentes se combinan, no se eligen: la dirección es la suma limitada a longitud 1, para que dos fuentes a la vez no den más velocidad, y cada intención es la O de sus fuentes.
   * Qué modo resulta de las intenciones lo decide el Player en `_resolver_modo()`, porque es quien sabrá si puede correr o agacharse. Prioridad: correr > agacharse > caminar.
   * Cada control táctil que empuja un estado lo suelta él mismo al perder el foco, pausar u ocultarse (RT-09, RT-21). Vale para los botones de la 10.4.

---

## Próximos Pasos

- [ ] Implementar Screen Shake dinámico al recibir daño o disparar.
- [ ] **Aplazado hasta el mapa del Capítulo 1:** configurar los límites de cámara con `set_map_limits()` a partir del `get_used_rect()` del TileMap. Con la habitación provisional actual (1344 × 768 px contra un viewport de 1280 × 720) cualquier límite dejaría la cámara casi estática. Mientras tanto, el fondo `#070d14` cubre el problema visual.
- [x] Desarrollar sistema de Joystick Virtual para Android (Completado: Etapas 1, 2 y 3).
- [x] Spawn dinámico del Player desde `World` mediante `PlayerSpawn` (Marker2D).
- [x] Capa de navegación en el TileSet, validada con un agente de prueba (Hito 009, paso 0).
- [x] **Bloque 1 completo:** escena del infectado, contenedor de spawns, navegación hasta un punto y capas de colisión (tareas 1.1 a 1.4).
- [x] **Bloque 2 completo:** máquina de estados plana, detección por distancia pura y memoria de última posición conocida (tareas 2.1 a 2.4). Ya persiguen.
- [x] **Bloque 1.5 completo:** malla de navegación horneada en ejecución con holgura de agente, y cuerpo circular. Los infectados dejan de atascarse en las esquinas. No estaba en el roadmap: salió de probar 3.0.
- [x] **3.0 completo:** geometría interior en el mapa —bloque macizo, pasillo norte y alcoba— para poder verificar el Bloque 3 jugando.
- [x] **3.1a completo:** línea de visión con un rayo contra la capa Mundo. Un muro ya te salva, y Búsqueda pasa a ser alcanzable jugando por primera vez.
- [x] **3.1b completo:** los dos rayos laterales, construidos y verificados, con `silueta_factor` en 0 hasta que llegue 3.3.
- [x] **El Player pasa a círculo de radio 26.** Su silueta deja de depender de por dónde se le mire, y el pasillo norte pasa de 8 px de margen a 44.
- [x] **3.2 completa:** la mirada con giro limitado y el cono de 120° con su alcance corto de 64 px. Rodearlo por detrás ya te salva.
- [x] **El proyecto queda limpio:** `Tests/` retirada y el andamiaje de depuración fuera del código. `juego-zombies-2d/` son `Assets`, `Scenes`, `Scripts` y `project.godot`. *(Superado: desde dic 2026 `Tests/` se versiona, y el dibujo del cono se conserva por decisión del 2026-12-06.)*
- [x] **3.3 completo — detección por movimiento:** quedarse quieto pasa a ser una defensa. Se subió `silueta_factor` a 1.0, por lo que asomarse a medias te expone. El sigilo básico está operativo.
- [x] **3.4 completo — el medidor de agitación** y la cuarta conducta, Alerta. Soluciona la oscilación en el borde del cono y establece el motor de las transiciones.
- [ ] **Al reescribir una verificación, recordar que puede haber envejecido.** Encender el cono invalidó cuatro comprobaciones correctas del día anterior: los supuestos de una prueba caducan cuando cambia el diseño.
- [x] **Versionar el roadmap y el blueprint en `docs/`.** *(Hecho: están en `docs/gdd/` —`roadmap_antesala_2032.html`, `blueprint_infectados.html`— desde el commit `77d158c` (2026-10-21, tareas 3.4–4.3); lo detectó la auditoría del 2026-12-08, RT-28.)* El código los cita como autoridad —«paso 3 del blueprint», «Bloque 2 del roadmap»— pero sólo existen publicados, no en el repositorio: no hay forma de saber qué decían cuando se escribió cada commit.
- [x] **Ejecutado en un teléfono** (antes: «Nunca ejecutado en un teléfono», el mayor riesgo abierto del proyecto). El juego ya está instalado en el teléfono del desarrollador (2026-12-06), con `export_presets.cfg` y el escalado `canvas_items` + `expand` (RT-10).
- [x] **Completado (4.3):** `CameraController` resuelve su objetivo de forma dinámica y protegida con `is_instance_valid()`, búsqueda por grupo `player` y método `set_target()`. Soporta destrucción y reaparición continua sin errores de instancia liberada.
- [x] **5.1 completo — perfiles de fase en Resource:** clase `InfectedProfile`, recursos `.tres` para Alteración, Hostilidad y Adaptación, e integración desacoplada en `infected.gd` y `infected.tscn`. Parámetros de combate (`damage_amount`, `attack_cooldown`) incluidos en los perfiles.
- [x] **5.2 completo — techos de conducta:** control de escalada de estados por fase. Alteración topa en Alerta (no persigue ni busca); Hostilidad y Adaptación conservan el ciclo completo de 4 estados.
- [x] **5.3 completo — asignación de perfiles al nacer:** inyección de recursos `InfectedProfile` desde `world.gd` a cada instancia de infectado vía `set_profile()`, resolución por metadatos en marcadores de spawn y coexistencia simultánea de fases en el mapa.
- [x] **5.4 completo — tabla de aparición por capítulo:** clases `SpawnTable` y `SpawnTableEntry`, recurso `tabla_default.tres` con selección ponderada por pesos, integración en `world.gd` con soporte de overrides y fallback defensivo.
- [x] **Informe Red Team del 2026-12-02 resuelto** (commits «Red Team batch» parte 1 y parte 2): RT-01, 02, 04, 05, 06, 09, 10, 12, 13, 14, 15, 16 y 17, FIX-NAV-01 y el roce con esquinas. RT-03 y RT-07 son decisiones de diseño; RT-11 era falso. Sólo queda abierto RT-08 (futuro). Cada uno tiene su prueba en `Tests/`.
- [x] **Reaparición preparada para checkpoints:** `_punto_de_reaparicion()` y `activar_checkpoint()` en `world.gd`, y `Player.proteger()` reutilizable.
- [x] **Revisión del Red Team del lote 2:** hecha en la auditoría profunda del 2026-12-08 (`docs/red-team/auditoria_profunda_2026-12-08.md`): 38 hallazgos, ninguno crítico ni alto. Resueltos en el commit «parte 3» salvo los diferidos (ver abajo).
- [ ] **Tarea 5.5 — probar y medir en el teléfono:** escalado y joystick (también al bajar la barra de notificaciones), esquinas del pasillo norte y del bloque interior, rendición y calma de los infectados, reaparición sin bucle (y que se vea el parpadeo), combate en grupo (que se vean los tres y que la cadencia de golpes sea la de la ficha), FPS en pantallas de 90/120 Hz (RT-53) y que el APK no lleve `Tests/`.
- [ ] **Rendimiento con muchos infectados (L-1, RT-39):** cada infectado consulta dos grupos por fotograma y la separación crece con el cuadrado de cuántos hay (en PC: 1,3–1,9 ms con 20, 13 ms con 80). Medir en el teléfono con ~20 infectados contra 16,6 ms por fotograma, **con `mostrar_vision` y `mostrar_oido` apagados** (el cono duplica el coste) y anotando si la build es debug o release, antes de optimizar nada.
- [ ] **Señal visual definitiva de la protección al reaparecer:** desde el 2026-12-08 hay un parpadeo provisional (`Player.PARPADEO_*`); sustituirlo por el efecto definitivo cuando llegue el arte.
- [ ] **Retirar el dibujo del cono** (`mostrar_vision`, `_draw()`) cuando el sprite del infectado muestre hacia dónde mira.
- [ ] **Apagar `mostrar_oido`**, encendido por defecto desde el 2026-12-11, antes de medir en el teléfono y antes de publicar; retirarlo cuando el oído esté afinado.
- [ ] **Checkpoints del Capítulo 1:** cada uno llama a `World.activar_checkpoint()`. El criterio para elegir dónde reaparecer, si hace falta uno más listo, se escribe sólo en `_punto_de_reaparicion()`.
- [ ] **RT-08 — rodeos al merodear:** con el mapa del Capítulo 1, descartar destinos cuya ruta sea mucho más larga que la distancia en línea recta.
- [ ] **RT-05, resto (pendiente de decisión):** la auditoría lo da por parcial: al bajar de Alerta a Rutina porque se agotó la agitación, el infectado no borra `_tiene_memoria`; si la agitación vuelve a subir, regresa al sitio viejo. Hoy no se puede provocar con los sentidos actuales (sólo forzándolo). Arreglo propuesto: olvidar el sitio al entrar en Rutina.
- [x] **RT-28, autorizado el 2026-12-08:** `AGENT.md` §3 describe ya las carpetas que existen, y el GDD v2 §09 dice que la cámara sigue al Player por el grupo «player».
- [ ] **Hito 010 — Ruido y sigilo completo** (acordado el 2026-12-08): ~~10.1 modos de movimiento (90 / 180 / 320 px/s) y teclado en el InputManager~~ **hecha el 2026-12-08** · ~~10.2 ruido emitido por el Player (0 / 1 / 3)~~ **hecha el 2026-12-09** · ~~10.3 oído del infectado y medidor de sospecha~~ **hecha el 2026-12-11** · 10.4 botones táctiles de correr y agacharse · 10.5 indicador de ruido. **Antes de 10.4:** agacharse, ¿interruptor o mantener?
- [x] **10.3 · la vista pregunta `is_moving()`** (hecho el 2026-12-11): hoy la vista del infectado lee la `velocity` del Player con el mismo umbral que `Player.is_moving()`. Al escribir `_oir()`, que `_percibir()` pregunte al Player, para que ojo y oído compartan un solo criterio de movimiento.
- [ ] **Para el FIX · `test_rt16_respawn` con más de tres infectados:** con un cuarto marcador pasa de 38 comprobaciones a 7 con 18 errores de script y termina en verde (2026-12-09). Que reparta perfiles y posiciones para cualquier número de infectados, y que un error de script cuente como fallo.
- [ ] **Señal visual de la sospecha del infectado** (por ejemplo, un icono sobre la cabeza): con el arte. Hoy sólo la enseña su conducta.
- [ ] **Combate a corta y larga distancia** (decidido el 2026-12-08; no es un shooter): se diseña después del Hito 011. Pide vida del infectado y reacción al golpe (paso 9 del blueprint), botones de atacar y apuntar, y recalibrar las fases.
- [ ] **Diferidos de la auditoría (lote E), con su disparador:**
  - **RT-38 · horneado síncrono:** 4 ms hoy; segundos con mapas de 150–256 celdas densas. Medir en el teléfono con el mapa del Capítulo 1; si pasa de ~1 s, horneado asíncrono (el arranque ya lo tolera), prehorneado en el editor o una región por sector. *No* fusionar obstrucciones (refutado: no ayuda).
  - **RT-52 · repath al mismo destino:** el 93–94 % de los repaths en Rutina piden la misma ruta. Sólo si L-1 lo pide; saltarse el repath únicamente con destino EXACTAMENTE igual (un umbral > 0 rompería `_llego_a`).
  - **RT-53 · 90/120 Hz:** si en el teléfono pasa de 60 FPS con tirones, `max_fps = 60` (no toca el barrido de RT-07) o interpolación de física.
  - **RT-51 · Google Play:** antes de publicar, identificador definitivo (sustituye a `com.example.$genname` y no se puede cambiar después), build gradle con AAB, `target_sdk` vigente, llave de release fuera del repositorio, nombre e iconos.
  - **RT-55 · estado de partida entre escenas:** con el flujo del Capítulo 1, un autoload ligero de partida (checkpoint por id) y un cargador de zonas que reinicie los estados globales.
