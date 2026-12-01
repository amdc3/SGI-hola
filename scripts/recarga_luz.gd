extends Area3D
## Recarga de luz: luciérnaga (pequeña) o mariposa (grande, da además un aura temporal).
## Flota en el aire, ilumina un poco a su alrededor (sirve de guía en la oscuridad) y al tocarla
## el personaje principal recupera energía.

@export var energia := 25.0
@export var puntos := 50
## Segundos de aura (luz extra sin consumo). Solo la mariposa.
@export var aura := 0.0
@export var radio := 1.8
@export var sonido := "luciernaga"
@export var amplitud := Vector2(0.35, 0.25)
@export var frecuencia := 1.3

var _origen: Vector3
var _t := 0.0
var _recogida := false

@onready var cuerpo: Node3D = $Cuerpo


func _ready() -> void:
	_origen = position
	_t = randf() * TAU
	body_entered.connect(_on_body_entered)
	Iluminacion.registrar(self)


func _exit_tree() -> void:
	Iluminacion.quitar(self)


func _process(delta: float) -> void:
	_t += delta * frecuencia
	# Vuelo en forma de ocho alrededor de su posición.
	position = _origen + Vector3(sin(_t) * amplitud.x, sin(_t * 2.0) * amplitud.y, 0.0)
	cuerpo.rotation.y = 0.0 if cos(_t) > 0.0 else PI


func centro_luz() -> Vector3:
	return global_position


func radio_luz() -> float:
	return 0.0 if _recogida else radio * (0.9 + 0.1 * sin(_t * 5.0))


func _on_body_entered(body: Node3D) -> void:
	if _recogida or not body is Jugador or body.estado != Jugador.Estado.VIVO:
		return
	_recogida = true
	var j := body as Jugador
	j.recargar(energia)
	if aura > 0.0:
		j.dar_aura(aura)
	Sonido.reproducir(sonido)
	Eventos.puntos_ganados.emit(puntos, global_position + Vector3.UP * 0.6)
	set_deferred("monitoring", false)
	var t := create_tween().set_parallel(true)
	t.tween_property(cuerpo, "scale", Vector3.ONE * 0.01, 0.3)
	t.tween_property(self, "position:y", position.y + 0.8, 0.3)
	t.chain().tween_callback(queue_free)
