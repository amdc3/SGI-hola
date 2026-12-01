extends CanvasLayer
## Velo de oscuridad (mecánica principal).
## Cada frame proyecta las fuentes de luz registradas en Iluminacion a coordenadas de pantalla
## y se las pasa al shader, que oscurece todo lo demás. Además dibuja los ojos brillantes de los
## enemigos cercanos que están a oscuras, como aviso de que hay peligro.

const MAX_LUCES := 24

@export var activa := true
@export_range(0.0, 1.0) var oscuridad := 0.96
## Distancia máxima al personaje principal a la que se ven los ojos de los enemigos en la oscuridad.
@export var distancia_ojos := 11.0

@onready var velo: ColorRect = $Velo
@onready var ojos: Control = $Ojos

var _material: ShaderMaterial


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_material = velo.material
	ojos.draw.connect(_dibujar_ojos)


func _process(_delta: float) -> void:
	velo.visible = activa
	ojos.visible = activa
	if not activa:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var tam := get_viewport().get_visible_rect().size
	var datos := PackedVector4Array()
	for f in Iluminacion.fuentes:
		if datos.size() >= MAX_LUCES:
			break
		if not is_instance_valid(f):
			continue
		var r: float = f.radio_luz()
		var c: Vector3 = f.centro_luz()
		if r <= 0.01 or cam.is_position_behind(c):
			continue
		var p := cam.unproject_position(c)
		var rp := p.distance_to(cam.unproject_position(c + cam.global_basis.x * r))
		if p.x < -rp or p.x > tam.x + rp or p.y < -rp or p.y > tam.y + rp:
			continue
		datos.append(Vector4(p.x, p.y, rp, 1.0))
	var n := datos.size()
	datos.resize(MAX_LUCES)
	_material.set_shader_parameter("luces", datos)
	_material.set_shader_parameter("num_luces", n)
	_material.set_shader_parameter("tam_vista", tam)
	_material.set_shader_parameter("oscuridad", oscuridad)
	ojos.queue_redraw()


func _dibujar_ojos() -> void:
	var cam := get_viewport().get_camera_3d()
	var jugador := get_tree().get_first_node_in_group("jugador") as Node3D
	if cam == null or jugador == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.muerto or e.global_position.distance_to(jugador.global_position) > distancia_ojos:
			continue
		var oscuro := 1.0 - Iluminacion.iluminacion(e.centro_ojos())
		if oscuro < 0.3:
			continue
		# Parpadeo: cada enemigo cierra los ojos de vez en cuando (desfase según su posición).
		var fase := fmod(t + e.global_position.x * 0.37, 3.2)
		if fase < 0.12:
			continue
		var centro := cam.unproject_position(e.centro_ojos())
		var sep := cam.unproject_position(e.centro_ojos() + Vector3(0.09, 0, 0)).x - centro.x
		var color := Color(1.0, 0.25, 0.15, oscuro)
		for lado in [-1.0, 1.0]:
			var pos := centro + Vector2(sep * lado, 0.0)
			ojos.draw_circle(pos, maxf(sep * 0.55, 2.0), Color(color, color.a * 0.35))
			ojos.draw_circle(pos, maxf(sep * 0.28, 1.2), color)
