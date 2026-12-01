extends Camera3D
## Cámara lateral 2.5D: sigue al jugador en X, nunca retrocede (como en Mario)
## y no se sale del final del nivel.

@export var objetivo: NodePath
## Distancia al plano de juego (z = 0).
@export var distancia := 14.0
@export var altura := 6.5
## Altura del punto al que mira (algo más baja que la cámara para dar sensación 3D).
@export var altura_mirada := 4.0
## Posición del jugador en pantalla a partir de la cual la cámara empieza a avanzar.
@export var adelanto := 1.5
## A partir de esta altura del jugador la cámara sube con él (suavemente).
@export var altura_seguimiento := 2.5

var limite_derecho := INF
var _x := 0.0
var _y_extra := 0.0

@onready var _jugador: Jugador = get_node(objetivo)


func _ready() -> void:
	_x = maxf(_jugador.global_position.x, media_anchura())
	_colocar()


func _physics_process(delta: float) -> void:
	if _jugador.estado == Jugador.Estado.VIVO or _jugador.estado == Jugador.Estado.VICTORIA:
		_x = maxf(_x, _jugador.global_position.x - adelanto)
		var objetivo_y := maxf(_jugador.global_position.y - altura_seguimiento, 0.0)
		_y_extra = lerpf(_y_extra, objetivo_y, 3.0 * delta)
	_x = clampf(_x, media_anchura(), limite_derecho - media_anchura())
	_colocar()
	_jugador.limite_izquierdo = _x - media_anchura() + 0.4


func _colocar() -> void:
	global_position = Vector3(_x, altura + _y_extra, distancia)
	look_at(Vector3(_x, altura_mirada + _y_extra, 0.0))


## Media anchura visible (en metros) en el plano z = 0.
func media_anchura() -> float:
	var tam := get_viewport().get_visible_rect().size
	var aspecto := tam.x / maxf(tam.y, 1.0)
	return distancia * tan(deg_to_rad(fov) * 0.5) * aspecto


## Tras reaparecer en un punto de control, la cámara salta a esa posición.
func reiniciar(x: float) -> void:
	_x = x
	_y_extra = 0.0
	_colocar()
