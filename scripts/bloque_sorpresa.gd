extends StaticBody3D
## Bloque "?": al golpearlo desde abajo sale una moneda (+200 puntos) y queda gastado.

@export var puntos := 200
@export var material_gastado: Material

var usado := false

@onready var malla: MeshInstance3D = $Malla
@onready var interrogaciones: Node3D = $Malla/Interrogaciones


func _process(_delta: float) -> void:
	# Parpadeo suave de los "?" mientras el bloque tiene moneda.
	if not usado:
		var brillo := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
		for etiqueta: Label3D in interrogaciones.get_children():
			etiqueta.modulate = Color(1.0, 0.85, 0.2) * brillo


func golpear() -> void:
	_sacudir()
	if usado:
		return
	usado = true
	interrogaciones.hide()
	if material_gastado:
		malla.material_override = material_gastado
	_soltar_moneda()
	Eventos.moneda_recogida.emit(global_position)
	Eventos.puntos_ganados.emit(puntos, global_position + Vector3.UP * 2.2)


func _sacudir() -> void:
	var t := create_tween()
	t.tween_property(malla, "position:y", 0.3, 0.07)
	t.tween_property(malla, "position:y", 0.0, 0.1)


func _soltar_moneda() -> void:
	var moneda := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.32
	cilindro.bottom_radius = 0.32
	cilindro.height = 0.08
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.8, 0.15)
	mat.metallic = 0.8
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.7, 0.1)
	mat.emission_energy_multiplier = 0.6
	cilindro.material = mat
	moneda.mesh = cilindro
	moneda.rotation_degrees.x = 90.0
	add_child(moneda)
	moneda.position = Vector3(0.0, 0.9, 0.0)
	var t := create_tween().set_parallel(true)
	t.tween_property(moneda, "position:y", 3.2, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(moneda, "rotation:y", TAU * 3.0, 0.55)
	t.chain().tween_property(moneda, "position:y", 1.6, 0.25).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(moneda.queue_free)
