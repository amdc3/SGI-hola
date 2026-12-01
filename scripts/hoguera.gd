extends Area3D
## Hoguera intermedia = punto de control.
## Empieza apagada (solo brasas). Al tocarla el personaje principal, se enciende: guarda el punto de reaparición,
## recarga toda la luz y pasa a iluminar una zona grande del nivel.

@export var encendida := false
@export var radio_encendida := 5.5
@export var radio_brasas := 1.1
@export var energia_luz := 7.0

var _ruido := FastNoiseLite.new()
var _t := 0.0
var _llama := 0.0  # 0 = apagada, 1 = encendida (se anima al encender)

@onready var modelo: ModeloGLB = $Modelo
@onready var luz: OmniLight3D = $Luz
@onready var chispas: CPUParticles3D = $Chispas
@onready var crepitar: AudioStreamPlayer3D = $Crepitar
@onready var punto_reaparicion: Marker3D = $PuntoReaparicion


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_ruido.frequency = 2.0
	Iluminacion.registrar(self)
	crepitar.stream = Sonido.flujo("fuego")
	_llama = 1.0 if encendida else 0.0
	_aplicar_llama()


func _exit_tree() -> void:
	Iluminacion.quitar(self)


func _process(delta: float) -> void:
	_t += delta
	var parpadeo := _ruido.get_noise_1d(_t * 10.0)
	luz.light_energy = lerpf(0.4, energia_luz, _llama) + parpadeo * lerpf(0.2, 2.0, _llama)
	luz.omni_range = lerpf(2.0, 10.0, _llama)


func _aplicar_llama() -> void:
	var n := modelo.find_child("fire", true, false) as Node3D
	if n:
		n.visible = _llama > 0.01
		n.scale = Vector3.ONE * maxf(_llama, 0.01) * 0.34
	chispas.emitting = _llama > 0.5
	if _llama > 0.5 and not crepitar.playing:
		crepitar.play()


func centro_luz() -> Vector3:
	return global_position + Vector3.UP * 1.0


func radio_luz() -> float:
	return lerpf(radio_brasas, radio_encendida, _llama) * (1.0 + _ruido.get_noise_1d(_t * 6.0) * 0.06)


func encender() -> void:
	if encendida:
		return
	encendida = true
	Sonido.reproducir("hoguera")
	var t := create_tween()
	t.tween_method(func(v: float) -> void:
		_llama = v
		_aplicar_llama(), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_body_entered(body: Node3D) -> void:
	if not body is Jugador or body.estado != Jugador.Estado.VIVO:
		return
	(body as Jugador).recargar(1000.0)
	if not encendida:
		encender()
		Eventos.checkpoint_alcanzado.emit(punto_reaparicion.global_position)
