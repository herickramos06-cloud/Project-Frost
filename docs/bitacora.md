# **❄️ PROJECT FROST**

# **Bitácora Oficial de Desarrollo**

**Proyecto:** PROJECT FROST *(Antesala Zombies 2032\)*

**Engine:** Godot Engine 4.6.2

**Lenguaje:** GDScript

**Plataforma:** Android (instalado en el teléfono del desarrollador desde el 6 dic 2026)

**Repositorio:** Git \+ GitHub

**Estado:** 🟢 Desarrollo Activo

**Versión de la bitácora:** 2.1 · 8 dic 2026

---

# **📊 Estado General**

Tres medidas en lugar de una, las mismas que usa el GDD v2 (§10):

| Medida | Progreso | Qué incluye |
| ----- | ----- | ----- |
| Fundación | ████████████████████ 100% | Git, arquitectura, movimiento, cámara, InputManager, joystick, TileMap, colisiones, spawn, navegación, export a Android, pruebas versionadas |
| Bucle jugable | █████████░░░░░░░░░░░ ≈45% | IA de infectados completa (tres fases), vida y daño, sigilo por vista. Faltan ruido y correr (010), evidencia y salida (011), combate (decidido el 8 dic) |
| Contenido entregable | ░░░░░░░░░░░░░░░░░░░░ ≈0% | Medido contra 5 capítulos, 5 zonas, 3 finales, audio, UI y guardado |

## **Estado por sistemas**

| Sistema | Estado |
| ----- | ----- |
| Infraestructura | ✅ |
| Git/GitHub | ✅ |
| Arquitectura | ✅ |
| Documentación | ✅ (reconciliada el 8 dic 2026) |
| Movimiento | ✅ caminar, correr y agacharse (10.1) y su ruido (10.2) |
| Cámara | ✅ |
| InputManager | ✅ joystick y teclado (10.1) |
| Joystick Android | ✅ |
| Mundo Base | ✅ |
| Navegación | ✅ |
| IA de infectados | ✅ Hito 009 |
| Vida y daño | ✅ |
| Pruebas headless | ✅ 15 guiones · 380 comprobaciones |
| Export Android | ✅ instalado · ⬜ medición 5.5 |
| Ruido y oído | ✅ ruido (10.2) y oído con medidor de sospecha (10.3) |
| Evidencia y escape | ⬜ Hito 011 |
| Combate | ⬜ decidido · después del 011 |
| Sistemas (inventario, guardado, HUD) | ⬜ |
| Pulido | ⬜ |

---

# **🏆 Hitos Históricos**

## **✅ Hito 001**

Infraestructura profesional creada

* Git  
* GitHub  
* README  
* AGENTS  
* GDD

---

## **✅ Hito 002**

Primer movimiento jugable

* CharacterBody2D  
* Movimiento 8 direcciones

---

## **✅ Hito 003**

Sistema de cámara

* Camera2D  
* Seguimiento  
* Corrección de bugs

---

## **✅ Hito 004**

Arquitectura profesional

* Carpetas  
* Scripts  
* Escenas  
* Refactorización

---

## **✅ Hito 005**

Joystick Android

* Touch  
* Drag  
* DeadZone  
* Radio máximo  
* Vector2  
* InputManager

---

## **✅ Hito 006**

Refactorización completa

* Recursos limpiados  
* Referencias reparadas  
* Arquitectura preparada para crecer

---

## **✅ Hito 007**

Primer mundo construido

* TileMap  
* TileSet  
* Piso  
* Paredes

---

## **✅ Hito 008**

Primer cuarto completamente funcional

* Colisiones  
* Habitación cerrada  
* Navegación real  
* Mundo físicamente sólido

---

## **✅ Hito 009 — El sistema de infectados existe**

Cerrado el 13 nov 2026, endurecido en diciembre por tres lotes del Red Team.

* Cuerpo que navega una malla horneada en ejecución con holgura (Bloques 1 y 1.5)  
* Máquina de estados: Rutina, Alerta, Persecución, Búsqueda (Bloque 2)  
* Percepción: línea de visión, cono, alcance corto, detección por movimiento (Bloque 3)  
* Medidor de agitación como motor de las transiciones  
* Vida del Player, daño por zona con espera, muerte y reaparición protegida (Bloque 4)  
* Tres fases como datos: Alteración, Hostilidad, Adaptación, con techo de conducta y tabla de aparición (Bloque 5)  
* 55 hallazgos del Red Team revisados (RT-01 a RT-55), ninguno crítico abierto  
* Instalado en un teléfono Android el 6 dic 2026

---

## **⬜ Hito 010 — Ruido y sigilo completo** *(siguiente)*

* ✅ 10.1 Modos de movimiento: agachado 90, caminar 180, correr 320 px/s; el InputManager lee también teclado (8 dic 2026)  
* ✅ 10.2 Ruido emitido por el Player (0 / 1 / 3), por modo y sólo en marcha (9 dic 2026)  
* ✅ 10.3 Oído del infectado: atraviesa muros y llena el mismo medidor de sospecha que la vista (11 dic 2026)  
* ⬜ 10.4 Botones táctiles de correr y agacharse  
* ⬜ 10.5 Indicador de ruido mínimo

---

# **📌 FASE 0 — Fundación ✅**

### **Identidad**

* ✅ Nombre definitivo  
* ✅ Universo  
* ✅ GDD (v2.1 · 8 dic 2026)  
* ✅ Android  
* ✅ Roadmap

### **Infraestructura**

* ✅ Git  
* ✅ GitHub  
* ✅ Organización profesional  
* ✅ Convenciones Git

### **IA**

* ✅ Cursor  
* ✅ Flujo IA (DEV → RED-TEAM → FIX; el desarrollador decide)  
* ✅ AGENTS.md  
* ✅ Arquitectura de Prompts

### **Documentación**

* ✅ README  
* ✅ Bitácora  
* ✅ GDD  
* ✅ AGENTS  
* ✅ dev_log.md con cada número medido  
* ✅ Informes del Red Team y entregas del Fix en `docs/red-team/`

---

# **📌 FASE 1 — Núcleo Jugable ✅**

## **Movimiento**

Estado

✅ COMPLETADO: caminar, correr y agacharse (10.1)

Incluye

* Movimiento 8 direcciones  
* CharacterBody2D  
* move\_and\_slide()  
* Velocidad fijada en 180 px/s (9 sep 2026)  
* Tres modos: agachado 90, caminar 180, correr 320 px/s; si se piden a la vez, gana correr (10.1)  
* Teclado además del joystick: WASD o flechas, Shift corre, Ctrl agacha (10.1)  
* Ruido por modo en marcha: agachado 0, caminar 1, correr 3; quieto, 0 (10.2)  
* Cuerpo circular de radio 26 (18 sep 2026)

---

## **Cámara**

Estado

✅ COMPLETADO

Incluye

* Camera2D hermana del Player  
* Suavizado nativo  
* Objetivo por grupo «player»: sobrevive a la muerte y la reaparición (4.3)

---

## **Arquitectura**

Estado

✅ COMPLETADO

Scenes/

Player/  
World/  
UI/  
Infected/  
main.tscn

Scripts/

Core/  
Player/  
World/  
UI/  
Infected/

Resources/

Infected/ (tres perfiles de fase)  
World/ (tabla de aparición)

Tests/

14 guiones headless, fuera del paquete Android  
---

# **📌 FASE 2 — Controles Android ✅**

Estado

✅ FINALIZADA

Incluye

* VirtualJoystick  
* Touch  
* Drag  
* Radio máximo  
* Dead Zone  
* Vector2  
* InputManager  
* Teclado en PC, por el mismo InputManager (10.1)  
* Integración Player  
* Suelta automática al perder el foco, pausar u ocultarse (RT-09, RT-21)  
* Escalado `canvas_items` + `expand` (RT-10)  
* Preparado para multitouch

---

# **📌 FASE 3 — Mundo ✅ (base) · 🟢 (contenido)**

## **Estado**

✅ MUNDO BASE TERMINADO · el Capítulo 1 llega con el contenido

---

### **Terreno**

* ✅ TileMap  
* ✅ TileSet  
* ✅ Piso principal (753 celdas pisables, las 1693 fantasma borradas el 8 dic)

---

### **Arquitectura**

* ✅ Paredes  
* ✅ Geometría interior: bloque macizo, pasillo norte y alcoba (3.0)  
* ✅ Organización del escenario

---

### **Física y navegación**

* ✅ Colisiones  
* ✅ Primer cuarto cerrado  
* ✅ Malla de navegación horneada en ejecución con holgura del cuerpo

---

### **Limpieza**

* ✅ Eliminación de escenas antiguas  
* ✅ Recursos innecesarios  
* ✅ Player definitivo

---

### **Pendiente**

* ✅ Spawn  
* ⬜ Objetos interactivos (Hito 011)  
* ⬜ Puertas  
* ⬜ Iluminación  
* ⬜ Mapa del Capítulo 1

---

# **📌 FASE 4 — Gameplay 🟢**

Hecho

* ✅ Primer infectado  
* ✅ IA: Rutina, Alerta, Persecución, Búsqueda  
* ✅ Detección: línea de visión, cono, movimiento y sigilo  
* ✅ Medidor de agitación  
* ✅ Ataque por área con espera entre golpes  
* ✅ Sistema de vida (HealthComponent)  
* ✅ Muerte y reaparición con 3 s de protección  
* ✅ Tres fases de infectado como datos  
* ✅ Tabla de aparición ponderada por capítulo  
* ✅ Tres lotes del Red Team resueltos

Pendiente

* ✅ Correr y agacharse (10.1) y el ruido que generan (10.2)  
* ✅ Oído del infectado y medidor de sospecha compartido con la vista (10.3)  
* ⬜ Evidencia recogible y zona de escape (Hito 011)  
* ⬜ Combate a corta y larga distancia (decidido el 8 dic 2026; no es un shooter; se diseña tras el 011)

---

# **📌 FASE 5 — Sistemas**

Pendiente

* Inventario  
* Loot  
* Guardado y checkpoints (`World.activar_checkpoint()` ya existe)  
* HUD (indicador de ruido, vida, evidencia)  
* Interacción

---

# **📌 FASE 6 — Pulido**

Pendiente

* Música  
* Sonidos  
* Partículas  
* Animaciones (sprite del infectado con dirección: retira el dibujo del cono)  
* Optimización Android (medir con 20 infectados, tarea 5.5)

---

# **📅 Registro de Desarrollo**

| Fecha | Log |
| ----- | ----- |
| ✅ Inicio | Creación del proyecto |
| ✅ | GDD terminado |
| ✅ | Arquitectura profesional |
| ✅ | Movimiento |
| ✅ | Cámara |
| ✅ | Joystick Android |
| ✅ | Refactorización completa |
| ✅ | InputManager |
| ✅ | TileMap |
| ✅ | Mundo base |
| ✅ | Paredes |
| ✅ | Colisiones |
| ✅ | Primer cuarto funcional |
| ✅ 3 sep | Spawn dinámico del Player |
| ✅ 7 sep | GDD v2 |
| ✅ 9 sep | Navegación y velocidad del Player fijada en 180 px/s |
| ✅ 13–14 sep | Bloques 1 y 2: el infectado navega y persigue |
| ✅ 16–18 sep | Bloque 1.5 (malla con holgura), línea de visión, cono |
| ✅ 21 sep | Detección por movimiento, medidor de agitación y conducta Alerta |
| ✅ 21 sep | Tarea 4.1: Daño del infectado y HealthComponent |
| ✅ 21 sep | Tarea 4.3: Objetivo dinámico de cámara |
| ✅ | Tarea 4.2: Muerte y reaparición |
| ✅ 4 nov | 5.1 y 5.2: perfiles de fase y techo de conducta |
| ✅ 11 nov | 5.3: perfil inyectado al nacer |
| ✅ 13 nov | 5.4: tabla de aparición · **Hito 009 cerrado** |
| ✅ 2 dic | Informe Red Team (RT-01 a RT-17) y lote 1 del Fix |
| ✅ 6 dic | Lote 2 del Fix · APK instalado en el teléfono |
| ✅ 8 dic | Auditoría profunda (RT-18 a RT-55) y lote 3 del Fix |
| ✅ 8 dic | Decisiones: hay combate (corto y largo alcance), teclado en el InputManager, siguiente hito el 010. Documentación reconciliada |
| ✅ 8 dic | Tarea 10.1: agachado, caminar y correr; teclado en el InputManager |
| ✅ 9 dic | Tarea 10.2: el Player dice cuánto ruido hace, por modo y sólo en marcha |
| ✅ 11 dic | Tarea 10.3: el infectado oye a través de los muros; oírte llena la sospecha y, llena, te persigue |

---

# **💡 Lecciones Aprendidas**

* La arquitectura acelera el desarrollo.  
* La IA es un asistente, no el arquitecto.  
* Documentar reduce el mantenimiento.  
* Refactorizar temprano ahorra semanas.  
* Construir sistemas antes que contenido.  
* No todos los bugs están en el código.  
* Evitar la sobreingeniería.  
* La simplicidad suele producir sistemas más robustos.  
* Muchos conceptos del desarrollo de videojuegos tienen equivalentes en el mundo físico.  
* Una prueba tiene que poder fallar: se reproduce el fallo antes de arreglarlo.  
* Los peores fallos no rompen nada: producen un juego que funciona y se siente mal. Por eso existe el Red Team.  
* Se verifica contra el mundo real cargado como escena, y el número medido va al dev_log.  
* Un ajuste de prueba que se queda puesto llega a GitHub: el diff se lee entero antes de commitear.

---

# **🎯 Objetivo Actual**

## **Hito 010 — Ruido y sigilo completo**

### **Completado antes**

* ✅ Hito 009: el sistema de infectados existe  
* ✅ Red Team: 55 hallazgos revisados, ninguno crítico abierto  
* ✅ Instalado en el teléfono

### **Tareas**

* ✅ 10.1 Modos de movimiento (agachado 90 · caminar 180 · correr 320 px/s) y teclado en el InputManager  
* ✅ 10.2 Ruido emitido por el Player  
* ✅ 10.3 Oído del infectado y medidor de sospecha  
* ⬜ 10.4 Botones táctiles de correr y agacharse  
* ⬜ 10.5 Indicador de ruido

### **En paralelo, del desarrollador**

* ⬜ Tarea 5.5: medir en el teléfono (joystick, esquinas, combate en grupo, fotograma con 20 infectados)

---

# **📦 Commits Importantes**

| Estado | Descripción |
| ----- | ----- |
| ✅ | Fundación del proyecto |
| ✅ | Movimiento del jugador |
| ✅ | Cámara funcional |
| ✅ | Arquitectura profesional |
| ✅ | Joystick Android |
| ✅ | Refactorización completa |
| ✅ | InputManager |
| ✅ | Construcción del mundo |
| ✅ | Colisiones y primer cuarto funcional |
| ✅ | Infectado: cuerpo, navegación, percepción y máquina de estados |
| ✅ | Agitación, ataque por proximidad y cámara dinámica (`77d158c`) |
| ✅ | Muerte y reaparición (`515b7c2`) |
| ✅ | Perfiles de fase, techo de conducta e inyección al nacer (`54ca834`, `1f663d2`) |
| ✅ | Tabla de aparición ponderada (`5f489dc`) |
| ✅ | Red Team batch parte 1, 2 y 3 (`28c5fb1`, `9da7ac6`, `14edc76`) |
