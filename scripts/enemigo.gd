class_name Enemigo
extends CharacterBody3D
## Enemigo genérico (zorro y mapache usan este script con distintos parámetros).
## - Está quieto hasta que entra en la pantalla (como en Mario).
## - Camina en línea recta y da la vuelta al chocar con una pared u otro enemigo.
## - Si `no_caer_bordes` está activo (mapache), también se da la vuelta al llegar a un borde.
## - Su Area3D "Zona" detecta al jugador: si le cae desde arriba muere el enemigo,
##   si le toca desde cualquier otro lado muere el jugador.
## - Solo es visible cuando está dentro de una luz; a oscuras solo se le ven los ojos
##   (los dibuja oscuridad.gd).

@export var velocidad := 2.0
@export var gravedad := 45.0
@export var no_caer_bordes := false
@export var puntos := 100
## Altura (desde los pies) por encima de la cual se considera que el jugador le ha pisado.
@export var altura_pisoton := 0.45
## Se activa cuando está a esta distancia del centro de la cámara.
@export var distancia_activacion := 15.0
@export var anim_caminar := ""
## Metros que avanza el modelo en un ciclo completo de su animación (medido en el .glb).
## Se usa para que la animación vaya a la misma velocidad que el movimiento.
@export var metros_por_ciclo := 1.0
## Altura de los ojos (para dibujarlos en la oscuridad).
@export var altura_ojos := 0.8

var direccion := -1.0
var activo := false
var muerto := false
var _visibilidad := 0.0

@onready var pivote: Node3D = $Pivote
@onready var modelo: ModeloGLB = $Pivote/Modelo
@onready var zona: Area3D = $Zona
@onready var sensor_borde: RayCast3D = $Pivote/SensorBorde


func _ready() -> void:
	add_to_group("enemigos")
	zona.body_entered.connect(_on_zona_body_entered)
	sensor_borde.enabled = no_caer_bordes
	_orientar()
	if modelo.anim:
		modelo.anim.pause()
	modelo.fijar_transparencia(1.0)


func _process(delta: float) -> void:
	# Aparece y desaparece suavemente según la luz que le llegue.
	var objetivo := clampf(Iluminacion.iluminacion(centro_ojos()) * 1.6, 0.0, 1.0)
	if muerto:
		objetivo = 1.0
	if not is_equal_approx(objetivo, _visibilidad):
		_visibilidad = move_toward(_visibilidad, objetivo, delta * 4.0)
		modelo.fijar_transparencia(1.0 - _visibilidad)


func centro_ojos() -> Vector3:
	return global_position + Vector3(direccion * 0.3, altura_ojos, 0.0)


func _physics_process(delta: float) -> void:
	if muerto:
		return
	if not activo:
		var camara := get_viewport().get_camera_3d()
		if camara == null or global_position.x > camara.global_position.x + distancia_activacion:
			return
		activo = true
		# Velocidad de la animación sincronizada con la velocidad de avance.
		modelo.reproducir(anim_caminar, 0.0, velocidad / metros_por_ciclo * modelo.duracion(anim_caminar))

	if not is_on_floor():
		velocity.y -= gravedad * delta
	velocity.x = direccion * velocidad
	move_and_slide()
	global_position.z = 0.0

	if is_on_wall():
		_dar_la_vuelta()
	elif no_caer_bordes and is_on_floor() and not sensor_borde.is_colliding():
		_dar_la_vuelta()

	if global_position.y < -8.0:
		queue_free()


func _dar_la_vuelta() -> void:
	direccion = -direccion
	_orientar()


func _orientar() -> void:
	pivote.rotation.y = 0.0 if direccion > 0.0 else PI


func _on_zona_body_entered(body: Node3D) -> void:
	if muerto or not body is Jugador:
		return
	var jugador := body as Jugador
	if jugador.estado != Jugador.Estado.VIVO:
		return
	if jugador.esta_invulnerable() and jugador.global_position.y <= global_position.y + altura_pisoton:
		return
	var desde_arriba := jugador.velocity.y <= 0.0 and jugador.global_position.y > global_position.y + altura_pisoton
	if desde_arriba:
		jugador.rebotar()
		aplastar()
	else:
		jugador.morir()


func aplastar() -> void:
	muerto = true
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	zona.set_deferred("monitoring", false)
	if modelo.anim:
		modelo.anim.pause()
	Sonido.reproducir("pisoton")
	Eventos.puntos_ganados.emit(puntos, global_position + Vector3.UP * 1.2)
	var t := create_tween()
	t.tween_property(pivote, "scale", Vector3(1.3, 0.2, 1.3), 0.08)
	_polvo()
	t.tween_interval(0.5)  # se queda aplastado medio segundo antes de desaparecer
	t.tween_callback(queue_free)


## Pequeña nube de polvo al ser aplastado.
func _polvo() -> void:
	var p := CPUParticles3D.new()
	var malla := SphereMesh.new()
	malla.radius = 0.08
	malla.height = 0.16
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.75, 0.65, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	malla.material = mat
	p.mesh = malla
	p.amount = 14
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.5
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -4, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var rampa := Gradient.new()
	rampa.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	p.color_ramp = rampa
	add_child(p)
	p.position.y = 0.2
	p.emitting = true
