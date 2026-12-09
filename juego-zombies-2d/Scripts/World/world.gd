extends Node2D
## Punto de entrada del mundo: crea el Player y los infectados sobre sus marcadores.
## World entry point: creates the Player and the infected on their markers.

# El mundo es el dueño de lo que vive en él: instancia las criaturas en tiempo..
# The world owns whatever lives in it: it instantiates creatures at runtime..

# ..de ejecución en vez de tenerlas colocadas a mano en la escena.
# ..instead of having them placed by hand in the scene.
const PLAYER_SCENE: PackedScene = preload("res://Scenes/Player/player.tscn")
const INFECTED_SCENE: PackedScene = preload("res://Scenes/Infected/infected.tscn")

## Nombre canónico que siempre llevará el nodo del jugador activo. Lo usan el
## NodePath de respaldo de CameraController en main.tscn y las pruebas. World ya
## no lo necesita para encontrar al Player muerto: guarda una referencia (RT-50).
const PLAYER_NODE_NAME: StringName = &"Player"

## Holgura mínima, en píxeles, entre el cuerpo de un infectado y los muros una
## vez encogida la malla. Con 0 vuelve el roce con esquinas (medido: un cuerpo de
## 26 px con la malla de 26 da roces de 1,5 s, RT-48). Hoy: 26 − 24 = 2.
const HOLGURA_MINIMA: float = 2.0

## Grupo de los infectados (lo declara infected.gd en su GROUP).
const INFECTED_GROUP: StringName = &"infected"

## Cuántas veces seguidas puede morir el Player en el mismo instante de aparecer
## antes de dejar de reaparecer (RT-35): un punto de reaparición que mata al
## nacer crearía un Player por fotograma sin fin.
const MAX_MUERTES_AL_NACER: int = 3

## Tope de la protección al reaparecer, en segundos. El mismo que el inspector.
const PROTECCION_MAXIMA: float = 10.0

@export_group("Perfiles de Infectados")
## Perfil de fase Alteración (fase temprana, desorientado).
@export var perfil_alteracion: InfectedProfile = preload("res://Resources/Infected/perfil_alteracion.tres")
## Perfil de fase Hostilidad (fase estándar de referencia).
@export var perfil_hostilidad: InfectedProfile = preload("res://Resources/Infected/perfil_hostilidad.tres")
## Perfil de fase Adaptación (cazador persistente).
@export var perfil_adaptacion: InfectedProfile = preload("res://Resources/Infected/perfil_adaptacion.tres")

@export_group("Generación y Probabilidades")
## Tabla de aparición de infectados por probabilidades ponderadas para este nivel/capítulo.
@export var spawn_table: SpawnTable = preload("res://Resources/World/tabla_default.tres")

@export_group("Reaparición")
## Segundos que el Player reaparecido no recibe daño y los infectados no lo ven.
## Rompe el bucle de muerte al reaparecer (RT-16): mientras dura, los que te
## mataron se dispersan buscándote. 3 s según lo medido (con 2 s aún moría a los
## 8 s huyendo de una de cada fase). 0 la desactiva.
## @export_range sólo limita el inspector: el setter valida también lo que
## llegue por código (RT-45). NaN, INF o negativos se rechazan con un aviso; por
## encima del máximo se recorta, también con aviso.
@export_range(0.0, 10.0, 0.5) var respawn_protection_seconds: float = 3.0:
	set(value):
		if not is_finite(value) or value < 0.0:
			push_warning(
				"World: respawn_protection_seconds inválido (%s); se mantiene %.1f."
				% [str(value), respawn_protection_seconds]
			)
			return
		if value > PROTECCION_MAXIMA:
			push_warning(
				"World: respawn_protection_seconds = %.1f pasa del máximo; se recorta a %.1f."
				% [value, PROTECCION_MAXIMA]
			)
			value = PROTECCION_MAXIMA
		respawn_protection_seconds = value

# Marcador que define dónde aparece el Player al iniciar el mundo.
# Marker that defines where the Player appears when the world starts.
@onready var _player_spawn: Marker2D = $PlayerSpawn

# Contenedor de marcadores: un infectado por cada hijo.
# Marker container: one infected per child.
@onready var _infected_spawns: Node2D = $InfectedSpawns

# Sin este nodo el mundo carga, pero los infectados no tienen malla: no se
# mueven ni perciben (RT-40). Se avisa en _ready.
@onready var _navigation: NavigationRegion2D = get_node_or_null("Navigation") as NavigationRegion2D

## Guardia contra respawns duplicados. Se activa al recibir la señal de muerte
## y se desactiva al completar el spawn. Impide que varias señales de muerte
## (o una sola emitida en un frame inoportuno) apilen instancias.
var _respawn_pending: bool = false

## Dónde reaparece el Player al morir. Hoy siempre es PlayerSpawn; los
## checkpoints de los capítulos lo cambiarán con activar_checkpoint().
var _checkpoint_activo: Marker2D

## El Player vivo de este mundo. World lo retira por esta referencia, no por su
## nombre: si el muerto cambiara de nombre, se quedaba tirado en el mapa (RT-50).
var _player_activo: Node2D

## Si se está dentro del add_child del Player, y cuántas veces seguidas ha muerto
## en ese mismo instante (RT-35).
var _creando_player: bool = false
var _muertes_al_nacer: int = 0

## Si ya hay una reaparición esperando a que World vuelva al árbol (RT-35).
var _reaparicion_al_volver: bool = false


func _ready() -> void:
	# Un checkpoint que se registra en su propio _ready (corre antes que éste)
	# ya ha fijado el suyo: no se pisa (RT-36).
	if _checkpoint_activo == null:
		_checkpoint_activo = _player_spawn
	if _navigation == null:
		push_warning("World: no hay nodo 'Navigation'. Sin malla, los infectados no podrán moverse ni percibir.")
	var player: Node2D = _spawn_player(false)
	if player != null and _player_spawn != null:
		_comprobar_marcador(_player_spawn, _radio_ocupado(player))
	_comprobar_holgura(_spawn_infected())


## Fija el punto donde reaparecerá el Player la próxima vez que muera. Es la
## puerta para los checkpoints: el día que existan, cada uno llama aquí cuando
## el jugador lo alcanza, y morir deja de devolverlo al principio de la etapa.
##
## Recibe un Variant y no un Marker2D a propósito: con el parámetro tipado (y
## también con Object), pasar un marcador ya liberado reventaba en el llamador,
## antes de llegar a la guarda (RT-36). Así se rechaza aquí con un aviso.
func activar_checkpoint(punto: Variant) -> void:
	if not is_instance_valid(punto) or not (punto is Marker2D) or not (punto as Marker2D).is_inside_tree():
		push_warning("World: activar_checkpoint() recibió un punto inválido (liberado, fuera del mapa o que no es un Marker2D); se mantiene el anterior.")
		return
	_checkpoint_activo = punto
	if is_instance_valid(_player_activo):
		_comprobar_marcador(punto as Marker2D, _radio_ocupado(_player_activo))


## Único sitio que decide dónde aparece el Player. Hoy devuelve el checkpoint
## activo. Un criterio más listo (p. ej. el checkpoint desbloqueado más alejado
## de los infectados) se escribe aquí y en ningún otro sitio.
func _punto_de_reaparicion() -> Marker2D:
	if is_instance_valid(_checkpoint_activo) and _checkpoint_activo.is_inside_tree():
		return _checkpoint_activo
	# El checkpoint activo desapareció del mapa: se vuelve a PlayerSpawn, pero
	# avisando (RT-36); antes volvía al principio de la etapa en silencio.
	if is_instance_valid(_player_spawn) and _checkpoint_activo != _player_spawn:
		push_warning("World: el checkpoint activo ya no existe o no está en el mapa; se reaparece en PlayerSpawn.")
		_checkpoint_activo = _player_spawn
	return _player_spawn


## Crea el Player sobre el punto de reaparición. `proteger` es false al empezar
## el mundo y true al reaparecer tras morir.
func _spawn_player(proteger: bool) -> Node2D:
	if not is_inside_tree():
		# RT-35: World está fuera del árbol (un menú, una transición) justo
		# cuando toca reaparecer. Antes se perdía la reaparición y el Player
		# quedaba muerto para siempre; ahora se reaparece al volver.
		if not _reaparicion_al_volver:
			_reaparicion_al_volver = true
			tree_entered.connect(_al_volver_al_arbol.bind(proteger), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		return null

	var punto: Marker2D = _punto_de_reaparicion()
	if punto == null:
		push_error("World: falta el nodo 'PlayerSpawn'; no se creó el Player.")
		_respawn_pending = false
		return null

	# --- RT-06: eliminar cualquier jugador residual antes de instanciar ---
	# queue_free() no retira el nodo del árbol de inmediato; si esta función
	# se ejecutó como call_deferred, el nodo viejo puede seguir en el árbol
	# con el nombre "Player". Lo liberamos de forma síncrona para que el
	# nuevo nodo herede el nombre canónico sin colisión.
	var viejo: Node = _player_activo
	if is_instance_valid(viejo) and viejo.get_parent() == self:
		if viejo.has_signal(&"player_died") and viejo.player_died.is_connected(_on_player_died):
			viejo.player_died.disconnect(_on_player_died)
		viejo.queue_free()
		# remove_child() lo saca del árbol AHORA, liberando el nombre.
		# queue_free() se encargará de destruir la memoria al final del frame.
		remove_child(viejo)

	var player := PLAYER_SCENE.instantiate() as Node2D
	# Forzar el nombre canónico ANTES de add_child para que Godot no
	# lo renombre a "Player2" si quedasen restos.
	player.name = PLAYER_NODE_NAME
	player.player_died.connect(_on_player_died)
	_player_activo = player

	# --- RT-35: la guardia se baja ANTES de add_child ---
	# Si el Player muriera dentro de su propio add_child (una trampa en el punto
	# de aparición, salud inicial 0), la guardia aún subida descartaba esa
	# muerte y nunca volvía a reaparecer.
	_respawn_pending = false
	_creando_player = true
	add_child(player)
	_creando_player = false
	if player.get_node("HealthComponent").is_dead():
		# Murió al nacer: _on_player_died ya programó la siguiente reaparición
		# (o la cortó, si van demasiadas seguidas).
		return player
	_muertes_al_nacer = 0

	# --- RT-22: el Player se dibuja siempre en el mismo sitio del orden ---
	# Sin orden por altura, World dibuja a sus hijos en el orden del árbol. El
	# Player va justo después de InfectedSpawns, antes que los infectados: se
	# dibuja debajo de ellos, también al reaparecer (antes se añadía al final y
	# los tapaba). El orden por altura (y_sort) queda para cuando llegue el arte.
	if _infected_spawns != null:
		move_child(player, _infected_spawns.get_index() + 1)

	# Se posiciona DESPUÉS de add_child y con global_position (no position)..
	# Positioned AFTER add_child and with global_position (not position)..
	
	# ..para que el spawn sea correcto aunque World o PlayerSpawn tengan su propia transformación.
	# ..so the spawn is correct even if World or PlayerSpawn carry their own transform.
	player.global_position = punto.global_position

	# --- RT-16: sin protección reaparece dentro del alcance de quien lo mató ---
	if proteger and respawn_protection_seconds > 0.0:
		player.proteger(respawn_protection_seconds)

	return player


## World vuelve al árbol con una reaparición pendiente (ver _spawn_player).
func _al_volver_al_arbol(proteger: bool) -> void:
	_reaparicion_al_volver = false
	_spawn_player(proteger)


## Gestiona la muerte del Player: retira y destruye la instancia muerta de forma
## segura y crea un nuevo Player, protegido, sobre el punto de reaparición en el
## siguiente frame.
func _on_player_died() -> void:
	# --- RT-06: guardia contra respawns duplicados ---
	if _respawn_pending:
		return
	# RT-35: murió en el mismo instante de aparecer. Unas pocas veces se
	# reintenta; si sigue, se corta con un error en vez de crear un Player por
	# fotograma sin fin.
	if _creando_player:
		_muertes_al_nacer += 1
		if _muertes_al_nacer >= MAX_MUERTES_AL_NACER:
			push_error(
				"World: el Player ha muerto %d veces seguidas al aparecer en '%s'; se deja de reaparecer. Revisa el punto de reaparición."
				% [_muertes_al_nacer, _punto_de_reaparicion().name]
			)
			return
	_respawn_pending = true

	# Los que lo cazaban dan la caza por terminada y se calman, en vez de rondar
	# el sitio donde murió, que suele ser el punto de reaparición (decisión del
	# desarrollador, 2026-12-08: con la búsqueda anclada de RT-25 volvía a matarlo
	# al acabar la protección si se quedaba quieto).
	get_tree().call_group(INFECTED_GROUP, &"dar_caza_por_terminada")

	_spawn_player.call_deferred(true)


func _spawn_infected() -> Array[Node2D]:
	var creados: Array[Node2D] = []

	if _infected_spawns == null:
		push_error("World: falta el nodo 'InfectedSpawns'; no se creó ningún infectado.")
		return creados

	# Un infectado por cada marcador del contenedor. Añadir uno al nivel es..
	# One infected per marker in the container. Adding one to the level means..
	
	# ..duplicar un Marker2D en el editor: no hace falta tocar este código.
	# ..duplicating a Marker2D in the editor: this code needs no changes.
	
	for hijo in _infected_spawns.get_children():
		var marcador := hijo as Marker2D
		if marcador == null:
			push_warning("World: '%s' no es un Marker2D; se ignora." % hijo.name)
			continue

		var infected := INFECTED_SCENE.instantiate() as Node2D
		_comprobar_marcador(marcador, _radio_ocupado(infected))
		# Su malla es la de este mundo, no la que quede de una carga anterior
		# (RT-34). Sin Navigation, RID() vacío: no arrancará y avisará (RT-40).
		if infected.has_method("usar_region_de_navegacion"):
			infected.usar_region_de_navegacion(_navigation.get_rid() if _navigation != null else RID())

		# Inyectar el perfil de fase ANTES de add_child para que _ready() inicialice con los datos finales.
		var perfil_asignado: InfectedProfile = _resolver_perfil_para_marcador(marcador)
		if infected.has_method("set_profile"):
			infected.set_profile(perfil_asignado)

		# El segundo argumento fuerza nombres legibles: Infected, Infected2,
		# The second argument forces readable names: Infected, Infected2,
		# Infected3... En lugar de @CharacterBody2D@2, que es lo que Godot
		# Infected3... instead of @CharacterBody2D@2, which is what Godot
		
		# genera por defecto y hace ilegible el árbol al depurar.
		# generates by default and makes the tree unreadable when debugging.
		
		add_child(infected, true)
		infected.global_position = marcador.global_position
		creados.append(infected)

	return creados


## Claves de metadato con las que un marcador fija su fase, en este orden.
## «perfil» se acepta porque el proyecto está en castellano (RT-46).
const CLAVES_DE_FASE: Array[StringName] = [&"profile", &"perfil", &"fase"]


## Resuelve qué perfil de fase corresponde a un marcador de spawn.
## 1. Si el marcador lleva un metadato de fase («profile», «perfil» o «fase»),
##    con un InfectedProfile o con su nombre, manda ése.
## 2. Si no, consulta la tabla de aparición ponderada (spawn_table).
## 3. Si no hay tabla o está vacía, recurre al perfil de Hostilidad por defecto.
## Un metadato con un nombre desconocido (una errata) se avisa y cae a la tabla:
## antes caía en silencio y la sala salía con una fase al azar (RT-46).
func _resolver_perfil_para_marcador(marcador: Marker2D) -> InfectedProfile:
	for clave in CLAVES_DE_FASE:
		if not marcador.has_meta(clave):
			continue
		var valor: Variant = marcador.get_meta(clave)
		var perfil: InfectedProfile = _perfil_por_nombre(valor)
		if perfil != null:
			return perfil
		push_warning(
			"World: el marcador '%s' tiene %s = %s, que no es ninguna fase conocida (alteracion, hostilidad, adaptacion); se usa la tabla de aparición."
			% [marcador.name, clave, var_to_str(valor)]
		)
		break

	if spawn_table != null:
		var perfil_seleccionado: InfectedProfile = spawn_table.pick_profile()
		if perfil_seleccionado != null:
			return perfil_seleccionado

	# Fallback seguro
	return perfil_hostilidad if perfil_hostilidad != null else perfil_alteracion


## El perfil que corresponde a un metadato de fase: el propio InfectedProfile, o
## su nombre sin importar mayúsculas, espacios, tildes ni que sea StringName.
## null si no es ninguna fase conocida.
func _perfil_por_nombre(valor: Variant) -> InfectedProfile:
	if valor is InfectedProfile:
		return valor
	if not (valor is String or valor is StringName):
		return null
	match String(valor).strip_edges().to_lower():
		"alteracion", "alteración":
			return perfil_alteracion
		"hostilidad":
			return perfil_hostilidad
		"adaptacion", "adaptación":
			return perfil_adaptacion
	return null


## Qué le pasa a un marcador de aparición donde nacerá un cuerpo de `radio` px,
## o "" si está bien (RT-26). Se mira contra los tiles, no contra la física ni
## la malla: en _ready ni la colisión de los muros ni la malla asíncrona están
## listas todavía.
##   - fuera del rectángulo de los muros: el cuerpo aparecería fuera del mapa;
##   - el círculo del cuerpo toca una celda de muro: la física lo expulsaría, y
##     si el centro pasa de la mitad del muro, a la sala de al lado;
##   - su celda no es suelo pisable.
func _problema_de_marcador(posicion: Vector2, radio: float) -> String:
	var walls := get_node_or_null("Walls") as TileMapLayer
	if walls == null or walls.tile_set == null:
		return ""
	var tile := Vector2(walls.tile_set.tile_size)
	var mundo: Rect2i = walls.get_used_rect()
	var rect := Rect2(Vector2(mundo.position) * tile, Vector2(mundo.size) * tile)
	if not rect.has_point(posicion):
		return "está fuera del mapa (rectángulo de los muros %s)" % str(rect)
	var desde := Vector2i(floori((posicion.x - radio) / tile.x), floori((posicion.y - radio) / tile.y))
	var hasta := Vector2i(floori((posicion.x + radio) / tile.x), floori((posicion.y + radio) / tile.y))
	for y in range(desde.y, hasta.y + 1):
		for x in range(desde.x, hasta.x + 1):
			var celda := Vector2i(x, y)
			if walls.get_cell_source_id(celda) == -1:
				continue
			var caja := Rect2(Vector2(celda) * tile, tile)
			var cercano := Vector2(clampf(posicion.x, caja.position.x, caja.end.x), clampf(posicion.y, caja.position.y, caja.end.y))
			if cercano.distance_to(posicion) < radio:
				return "el cuerpo (radio %.0f) toca el muro de la celda %s" % [radio, str(celda)]
	var ground := get_node_or_null("Ground") as TileMapLayer
	var celda_propia := Vector2i(floori(posicion.x / tile.x), floori(posicion.y / tile.y))
	if ground != null and _navigation != null and _navigation.has_method("_es_pisable"):
		if not _navigation.call("_es_pisable", ground, walls, celda_propia):
			return "su celda %s no es suelo pisable" % str(celda_propia)
	return ""


## Avisa si el marcador no sirve para un cuerpo de `radio` px (ver
## _problema_de_marcador). No lo corrige: dónde nace cada cosa es diseño.
func _comprobar_marcador(marcador: Node2D, radio: float) -> void:
	var problema: String = _problema_de_marcador(marcador.global_position, radio)
	if problema != "":
		push_warning("World: el marcador '%s' en %s %s." % [marcador.name, str(marcador.global_position), problema])


## La malla de navegación se encoge una distancia fija contra los muros, y los
## cuerpos que la recorren tienen su propio radio. Son dos números en dos
## archivos distintos y nada los ata: si el cuerpo pasa de la holgura, las rutas
## vuelven a salir pegadas al filo y el infectado se queda empujando contra la
## esquina sin avanzar.
##
## No rompe nada y no da error: produce un juego que funciona y se siente mal,
## que sólo se descubre jugando. Por eso se avisa al nacer.
func _comprobar_holgura(infectados: Array[Node2D]) -> void:
	if _navigation == null:
		return

	for infectado in infectados:
		var radio: float = _radio_ocupado(infectado)
		if _holgura_suficiente(radio):
			continue

		push_warning(
			"World: el cuerpo de '%s' ocupa %.0f px y la malla se encoge %.0f px: quedan menos de %.0f px de holgura contra los muros. Las rutas se pegarán a las esquinas y rozará los muros."
			% [infectado.name, radio, _radio_de_malla(), HOLGURA_MINIMA]
		)
		return


## Si a un cuerpo de `radio` px le queda al menos HOLGURA_MINIMA contra los
## muros (RT-48). Antes sólo se avisaba si el cuerpo era MÁS grande que el
## encogido de la malla, y con holgura cero vuelve el roce con esquinas.
func _holgura_suficiente(radio: float) -> bool:
	var encogido: float = _radio_de_malla()
	if encogido <= 0.0:
		return true  # sin malla no hay nada que comprobar (ver RT-40)
	return radio <= encogido - HOLGURA_MINIMA


## Cuánto se encoge la malla contra los muros. Se lee del polígono horneado, que
## lo tiene cualquier NavigationRegion2D, y no del script del horneador.
func _radio_de_malla() -> float:
	if _navigation == null:
		return 0.0
	if _navigation.navigation_polygon != null:
		return _navigation.navigation_polygon.agent_radius
	return float(_navigation.get("agent_radius")) if _navigation.get("agent_radius") != null else 0.0


## Cuánto espacio libre necesita un cuerpo alrededor de su centro, en el peor
## eje. El horneado supone un agente circular, así que una cápsula alta pide su
## semieje mayor y no su radio: 48 px de ancho pero 80 de alto necesitan 40, no 24.
func _radio_ocupado(cuerpo: Node2D) -> float:
	var colision := cuerpo.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if colision == null or colision.shape == null:
		return 0.0

	var forma: Shape2D = colision.shape
	if forma is CircleShape2D:
		return (forma as CircleShape2D).radius
	if forma is CapsuleShape2D:
		var capsula := forma as CapsuleShape2D
		return maxf(capsula.radius, capsula.height / 2.0)

	return 0.0
