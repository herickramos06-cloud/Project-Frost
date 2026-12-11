class_name InfectedProfile
extends Resource
## Perfil de fase de un infectado. Define las velocidades, radios, umbrales y
## decaimiento que configuran su comportamiento. Tres perfiles cubren el arco
## del GDD: Alteración (desorientado), Hostilidad (amenaza estándar) y
## Adaptación (cazador persistente).
##
## Es un Resource: se edita en el inspector, se guarda como .tres y se
## comparte entre todas las instancias de la misma fase sin coste adicional.
## El infectado lo recibe al nacer y nunca lo modifica.
##
## Los rangos de abajo sólo limitan el inspector. Lo que llegue por código, o un
## .tres editado a mano, lo valida el infectado al aplicarlo (_aplicar_perfil,
## RT-32): un valor fuera de rango se sustituye por el de Hostilidad y se avisa.


@export_group("Identidad")

## Nombre legible de la fase, para depuración y UI futura.
@export var fase_nombre: String = ""


@export_group("Movimiento")

## Velocidad de persecución y carrera hacia la memoria, en píxeles por segundo.
@export_range(0.0, 1000.0, 1.0, "or_greater") var speed: float = 220.0

## Velocidad de investigación en estado Alerta.
@export_range(0.0, 1000.0, 1.0, "or_greater") var alert_speed: float = 70.0

## Velocidad de deambulación en Rutina y registro local en Búsqueda.
@export_range(0.0, 1000.0, 1.0, "or_greater") var wander_speed: float = 120.0

## Límite de giro de la mirada, en grados por segundo.
@export_range(0.0, 1080.0, 1.0, "or_greater") var turn_speed: float = 150.0


@export_group("Percepción")

## Alcance máximo del cono de visión, en píxeles.
@export_range(0.0, 1000.0, 1.0, "or_greater") var vision_radius: float = 190.0

## Apertura total del cono de visión, en grados.
@export_range(10.0, 360.0, 5.0) var vision_angle: float = 100.0

## Radio de detección a 360° (a quemarropa), en píxeles. Ahí también oye
## moverse al Player aunque vaya agachado.
@export_range(0.0, 500.0, 1.0, "or_greater") var close_radius: float = 64.0


@export_group("Oído")

## Hasta dónde oye un ruido de caminar (nivel 1), en píxeles. Un ruido de nivel
## N llega N veces más lejos: correr (3) se oye al triple. Atraviesa muros.
@export_range(0.0, 1000.0, 1.0, "or_greater") var hearing_radius: float = 96.0

## Ruido mínimo que le inquieta, en la escala del Player (agachado 0, caminar 1,
## correr 3). Con 3 sólo oye correr.
@export_range(0.0, 10.0, 0.1, "or_greater") var noise_threshold: float = 1.0

## Cuánto le sube la sospecha (la agitación) por segundo y por unidad de ruido
## mientras te oye. Si supera al decaimiento, oírte sin parar acaba llenando el
## medidor y te persigue.
@export_range(0.0, 5.0, 0.01, "or_greater") var agitacion_por_ruido: float = 0.16


@export_group("Merodeo")

## Radio máximo de cada salto de merodeo, en píxeles.
@export_range(0.0, 2000.0, 1.0, "or_greater") var wander_radius: float = 350.0

## Duración base de la parada de inspección entre saltos, en segundos.
@export_range(0.0, 10.0, 0.05, "or_greater") var wander_pause: float = 1.0


@export_group("Persistencia")

## Tiempo de búsqueda tras perder al jugador, en segundos.
@export_range(0.0, 120.0, 0.5, "or_greater") var search_duration: float = 8.0

## Decaimiento de agitación por segundo sin estímulos. Tiene que ser > 0: con 0
## nunca se calma, y negativo hace que la agitación suba sola.
@export_range(0.001, 2.0, 0.001, "or_greater") var agitacion_decaimiento: float = 0.08


@export_group("Combate")

## Daño por impacto al jugador. Con 0 el infectado no ataca (RT-14).
@export_range(0.0, 1000.0, 1.0, "or_greater") var damage_amount: float = 20.0

## Segundos entre golpes consecutivos. Mínimo 0,05: con 0 golpearía en cada
## fotograma.
@export_range(0.05, 10.0, 0.05, "or_greater") var attack_cooldown: float = 1.0


@export_group("Reglas de fase")

## Estado máximo al que puede escalar este perfil.
## 0 = RUTINA (nunca reacciona: decorativo o dormido), 1 = ALERTA, 2 = PERSECUCION.
## Lo aplica infected.gd en cambiar_estado().
@export_range(0, 2) var max_estado: int = 2
