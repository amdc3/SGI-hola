extends Area3D
## Meta del nivel: bandera de la Universidad de Alicante.
## Empieza abajo. Cuando el personaje principal llega, se reproduce la animación "Subir" (hecha en Blender,
## assets/blender/bandera_juego.blend) y se gana la partida. La tela ondea con un shader.

const TEXTURA_UA := "res://assets/modelos/bandera_ua.png"

@export var material_tela: ShaderMaterial
@export var radio := 4.5

var _alcanzada := false

@onready var modelo: ModeloGLB = $Modelo
@onready var foco: OmniLight3D = $Foco


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	Iluminacion.registrar(self)
	if material_tela and ResourceLoader.exists(TEXTURA_UA):
		material_tela.set_shader_parameter("textura", load(TEXTURA_UA))
		material_tela.set_shader_parameter("usar_textura", true)
	# Bandera abajo: primer fotograma de "Subir" y en pausa.
	if modelo.anim and modelo.anim.has_animation("Subir"):
		modelo.anim.play("Subir")
		modelo.anim.seek(0.0, true)
		modelo.anim.pause()


func _exit_tree() -> void:
	Iluminacion.quitar(self)


func _process(_delta: float) -> void:
	# El foco sigue a la tela mientras sube.
	var tela := modelo.find_child("Tela", true, false) as Node3D
	if tela:
		foco.global_position = tela.global_position + Vector3(1.2, -1.2, 1.5)


func centro_luz() -> Vector3:
	return foco.global_position - Vector3(0.0, 0.0, 1.5)


func radio_luz() -> float:
	return radio


func _on_body_entered(body: Node3D) -> void:
	if _alcanzada or not body is Jugador or body.estado != Jugador.Estado.VIVO:
		return
	_alcanzada = true
	(body as Jugador).celebrar(global_position.x - 1.2)
	Sonido.reproducir("bandera", 0.0, 0.0)
	if modelo.anim:
		modelo.anim.play("Subir")
	var t := create_tween()
	t.tween_property(self, "radio", 9.0, 2.5)
	Eventos.meta_alcanzada.emit()
