class_name Jugador
extends CharacterBody3D
## Personaje principal (el jugador).
## - Corre a velocidad constante con ←/→ o A/D. Salta con Espacio/W/↑: el salto es inercial
##   (en el aire conserva la velocidad horizontal) y más alto si se mantiene el botón.
## - Lleva una luz que se va apagando: el radio depende de la energía. Las luciérnagas, las
##   mariposas y las hogueras la recargan. Si se queda sin luz demasiado tiempo, muere.
## - Al caer encima de un enemigo lo aplasta (lo detecta el propio enemigo, ver enemigo.gd).

signal murio(causa: String)
signal energia_cambiada(energia: float, maximo: float)

enum Estado { VIVO, MUERTO, VICTORIA }

@export_group("Movimiento")
@export var velocidad := 7.0
## Lo rápido que puede cambiar la velocidad horizontal en el aire (inercia).
@export var aceleracion_aire := 18.0
@export var gravedad := 45.0
## La caída es más rápida que la subida: el salto se siente menos "flotante".
@export var multiplicador_caida := 1.5
@export var fuerza_salto := 21.0
## Factor que se aplica a la velocidad vertical si se suelta el botón de salto subiendo.
@export var corte_salto := 0.45
@export var fuerza_rebote := 13.0
@export var limite_caida := -6.0

@export_group("Luz")
@export var energia_maxima := 100.0
## Energía que se pierde por segundo.
@export var consumo := 4.0
@export var radio_minimo := 1.5
@export var radio_maximo := 5.0
## Segundos que se aguanta con la luz agotada antes de que la oscuridad la atrape.
@export var aguante_sin_luz := 4.0

@export_group("Animaciones")
@export var anim_correr := "metarig动作"
@export var anim_reposo := "metarig动作_001"
## Metros que avanza el personaje principal en un ciclo de la animación de correr (medido en el .glb).
## La velocidad de la animación se ajusta para que los pies no patinen.
@export var metros_por_ciclo := 0.94

var estado := Estado.VIVO
var mirando := 1.0
## La cámara no retrocede, así que el jugador no puede salir por la izquierda de la pantalla.
var limite_izquierdo := -INF
var energia := 100.0
var tiempo_sin_luz := 0.0
var _estaba_en_suelo := true
var _meta_x := 0.0
var _invulnerable := 0.0
var _aura := 0.0
var _pose_salto: PoseProcedural
var _pose_muerte: PoseProcedural
var _tiempo_muerte := 0.0
var _salto_muerte := false

@onready var pivote: Node3D = $Pivote
@onready var modelo: ModeloGLB = $Pivote/Modelo
@onready var luz: OmniLight3D = $Luz
@onready var tiempo_coyote: Timer = $TiempoCoyote
@onready var buffer_salto: Timer = $BufferSalto


func _ready() -> void:
	add_to_group("jugador")
	Iluminacion.registrar(self)
	energia = energia_maxima
	modelo.reproducir(anim_reposo, 0.0)
	_crear_poses()


func _exit_tree() -> void:
	Iluminacion.quitar(self)


## Poses procedurales que se mezclan sobre la animación (no hay animación de salto en el .glb).
func _crear_poses() -> void:
	var esqueleto := modelo.esqueleto()
	if esqueleto == null:
		return
	_pose_salto = PoseProcedural.new()
	_pose_salto.giros = {
		"upper_arm.L": Vector3(0, 0, 70), "upper_arm.R": Vector3(0, 0, -70),
		"forearm.L": Vector3(-35, 0, 0), "forearm.R": Vector3(-35, 0, 0),
		"thigh.L": Vector3(-55, 0, 0), "shin.L": Vector3(80, 0, 0),
		"thigh.R": Vector3(25, 0, 0), "shin.R": Vector3(30, 0, 0),
		"spine.003": Vector3(-8, 0, 0)}
	_pose_salto.influence = 0.0
	esqueleto.add_child(_pose_salto)
	_pose_muerte = PoseProcedural.new()
	_pose_muerte.giros = {
		"upper_arm.L": Vector3(0, 0, 150), "upper_arm.R": Vector3(0, 0, -150),
		"forearm.L": Vector3(-20, 0, 0), "forearm.R": Vector3(-20, 0, 0),
		"thigh.L": Vector3(-20, 0, 0), "thigh.R": Vector3(-20, 0, 0),
		"shin.L": Vector3(40, 0, 0), "shin.R": Vector3(40, 0, 0)}
	_pose_muerte.influence = 0.0
	esqueleto.add_child(_pose_muerte)


func _physics_process(delta: float) -> void:
	match estado:
		Estado.MUERTO:
			_fisica_muerte(delta)
		Estado.VICTORIA:
			_fisica_victoria(delta)
		_:
			_fisica_normal(delta)


func _process(delta: float) -> void:
	_actualizar_luz(delta)
	if _invulnerable > 0.0:
		_invulnerable -= delta
		pivote.visible = _invulnerable <= 0.0 or fmod(_invulnerable, 0.2) > 0.08  # parpadeo


func _fisica_normal(delta: float) -> void:
	var dir := Input.get_axis("izquierda", "derecha")

	# Gravedad (más fuerte al caer).
	if not is_on_floor():
		velocity.y -= gravedad * (multiplicador_caida if velocity.y < 0.0 else 1.0) * delta
	else:
		tiempo_coyote.start()  # se puede saltar durante un instante tras salir de un borde

	# Salto con "buffer": si se pulsa justo antes de tocar el suelo, también cuenta.
	if Input.is_action_just_pressed("saltar"):
		buffer_salto.start()
	if not buffer_salto.is_stopped() and (is_on_floor() or not tiempo_coyote.is_stopped()):
		velocity.y = fuerza_salto
		buffer_salto.stop()
		tiempo_coyote.stop()
		Sonido.reproducir("salto", -6.0)
	if Input.is_action_just_released("saltar") and velocity.y > 0.0:
		velocity.y *= corte_salto

	# Movimiento horizontal: constante en el suelo, inercial en el aire.
	if is_on_floor():
		velocity.x = dir * velocidad
	else:
		velocity.x = move_toward(velocity.x, dir * velocidad, aceleracion_aire * delta)

	move_and_slide()
	_mantener_en_plano()
	if global_position.x < limite_izquierdo:
		global_position.x = limite_izquierdo
		velocity.x = maxf(velocity.x, 0.0)

	_comprobar_golpes_de_cabeza()
	if global_position.y < limite_caida:
		morir("vacio")
	_animar(dir, delta)


## Si la cabeza choca contra un bloque desde abajo, se le avisa (bloque sorpresa → moneda).
func _comprobar_golpes_de_cabeza() -> void:
	for i in get_slide_collision_count():
		var choque := get_slide_collision(i)
		if choque.get_normal().y < -0.7:
			var objeto := choque.get_collider()
			if objeto and objeto.has_method("golpear"):
				objeto.golpear()
				return


func _animar(dir: float, delta: float) -> void:
	if dir != 0.0:
		mirando = signf(dir)
	pivote.rotation.y = lerp_angle(pivote.rotation.y, 0.0 if mirando > 0.0 else PI, 15.0 * delta)

	var en_suelo := is_on_floor()
	if en_suelo and not _estaba_en_suelo:
		_aplastar_al_aterrizar()
	_estaba_en_suelo = en_suelo

	# Pose de salto: se mezcla con la animación según esté en el aire o no.
	if _pose_salto:
		_pose_salto.influence = move_toward(_pose_salto.influence, 0.0 if en_suelo else 1.0, 8.0 * delta)
	# Inclinación hacia delante al subir y hacia atrás al caer.
	var inclinacion := 0.0 if en_suelo else clampf(velocity.y * 0.012, -0.2, 0.2)
	pivote.rotation.z = lerpf(pivote.rotation.z, inclinacion * mirando, 10.0 * delta)

	if not en_suelo:
		modelo.reproducir(anim_correr, 0.15, 0.3)
	elif dir != 0.0:
		# Animación sincronizada con la velocidad real: los pies no patinan.
		var ciclos := absf(velocity.x) / metros_por_ciclo
		modelo.reproducir(anim_correr, 0.15, ciclos * modelo.duracion(anim_correr))
	else:
		modelo.reproducir(anim_reposo, 0.25, 1.0)


func _aplastar_al_aterrizar() -> void:
	var t := create_tween()
	t.tween_property(pivote, "scale", Vector3(1.15, 0.85, 1.15), 0.06)
	t.tween_property(pivote, "scale", Vector3.ONE, 0.12)


func _mantener_en_plano() -> void:
	global_position.z = 0.0
	velocity.z = 0.0


# ---------------------------------------------------------------- luz

func _actualizar_luz(delta: float) -> void:
	if estado == Estado.VIVO and not get_tree().paused:
		if _aura > 0.0:
			_aura -= delta
		else:
			energia = maxf(energia - consumo * delta, 0.0)
		if energia <= 0.0:
			tiempo_sin_luz += delta
			if tiempo_sin_luz >= aguante_sin_luz:
				morir("oscuridad")
		else:
			tiempo_sin_luz = 0.0
		energia_cambiada.emit(energia, energia_maxima)
	var r := radio_luz()
	luz.omni_range = r * 1.4
	luz.light_energy = 0.6 + 1.6 * (energia / energia_maxima) + (0.8 if _aura > 0.0 else 0.0)


func centro_luz() -> Vector3:
	return global_position + Vector3.UP * 0.9


func radio_luz() -> float:
	if estado == Estado.MUERTO:
		return lerpf(radio_minimo, 0.0, clampf(_tiempo_muerte, 0.0, 1.0))
	var base := lerpf(radio_minimo, radio_maximo, energia / energia_maxima)
	if _aura > 0.0:
		base += 1.5
	# Parpadeo suave de llama; al quedarse sin energía tiembla más.
	var t := Time.get_ticks_msec() / 1000.0
	var temblor := 0.06 + (0.25 if energia <= 0.0 else 0.0)
	return maxf(base * (1.0 + sin(t * 11.0) * temblor * 0.5 + sin(t * 23.0) * temblor * 0.3), 0.5)


func recargar(cantidad: float) -> void:
	energia = minf(energia + cantidad, energia_maxima)
	tiempo_sin_luz = 0.0
	energia_cambiada.emit(energia, energia_maxima)


## Luz extra durante unos segundos sin consumir energía (lo da la mariposa).
func dar_aura(segundos: float) -> void:
	_aura = segundos


func esta_invulnerable() -> bool:
	return _invulnerable > 0.0


# ---------------------------------------------------------------- muerte y reaparición

## Llamado por un enemigo cuando el jugador cae sobre él.
func rebotar() -> void:
	velocity.y = fuerza_salto * 0.85 if Input.is_action_pressed("saltar") else fuerza_rebote


func morir(causa := "enemigo") -> void:
	if estado != Estado.VIVO or (causa == "enemigo" and esta_invulnerable()):
		return
	estado = Estado.MUERTO
	_tiempo_muerte = 0.0
	_salto_muerte = false
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	pivote.rotation = Vector3(0.0, -PI / 2.0, 0.0)  # mira a la cámara
	pivote.visible = true
	if modelo.anim:
		modelo.anim.pause()
	if _pose_salto:
		_pose_salto.influence = 0.0
	Sonido.reproducir("muerte", -2.0, 0.0)
	murio.emit(causa)


func _fisica_muerte(delta: float) -> void:
	# Como en Mario: se queda quieta un instante, salta hacia arriba y cae fuera de la pantalla.
	_tiempo_muerte += delta
	if _pose_muerte:
		_pose_muerte.influence = minf(_tiempo_muerte * 5.0, 1.0)
	if _tiempo_muerte < 0.45:
		return
	if not _salto_muerte:
		_salto_muerte = true
		velocity.y = 15.0
	velocity.y -= gravedad * delta
	global_position += velocity * delta
	pivote.rotate_z(5.0 * delta)


## Vuelve a la vida en un punto de control.
func reaparecer(posicion: Vector3) -> void:
	estado = Estado.VIVO
	limite_izquierdo = -INF  # la cámara lo recalcula en su siguiente fotograma
	global_position = posicion
	velocity = Vector3.ZERO
	collision_layer = 2
	collision_mask = 1
	pivote.rotation = Vector3.ZERO
	pivote.scale = Vector3.ONE
	mirando = 1.0
	energia = energia_maxima
	tiempo_sin_luz = 0.0
	_invulnerable = 2.0
	if _pose_muerte:
		_pose_muerte.influence = 0.0
	modelo.reproducir(anim_reposo, 0.0)
	if modelo.anim:
		modelo.anim.play()


## Llamado por la bandera: el jugador camina solo hasta ella y se gira hacia la cámara.
func celebrar(meta_x: float) -> void:
	if estado != Estado.VIVO:
		return
	estado = Estado.VICTORIA
	_meta_x = meta_x
	dar_aura(999.0)


func _fisica_victoria(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravedad * delta
	if _pose_salto:
		_pose_salto.influence = move_toward(_pose_salto.influence, 0.0 if is_on_floor() else 1.0, 8.0 * delta)
	var restante := _meta_x - global_position.x
	if absf(restante) > 0.1:
		velocity.x = signf(restante) * velocidad * 0.5
		modelo.reproducir(anim_correr, 0.15, velocidad * 0.5 / metros_por_ciclo * modelo.duracion(anim_correr))
		pivote.rotation.y = 0.0 if restante > 0.0 else PI
	else:
		velocity.x = 0.0
		modelo.reproducir(anim_reposo, 0.3, 1.0)
		pivote.rotation.y = lerp_angle(pivote.rotation.y, -PI / 2.0, 6.0 * delta)
	pivote.rotation.z = lerpf(pivote.rotation.z, 0.0, 10.0 * delta)
	move_and_slide()
	_mantener_en_plano()
