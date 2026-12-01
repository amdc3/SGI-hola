class_name PoseProcedural
extends SkeletonModifier3D
## Modificador de esqueleto que añade una pose por encima de la animación que se esté reproduciendo.
## El personaje principal no tiene animación de salto ni de muerte en el .glb, así que se generan por código:
## se gira cada hueso indicado (ángulos en grados, ejes locales del hueso) y la propiedad
## `influence` (0..1) del modificador mezcla suavemente la pose con la animación de caminar.

## nombre de hueso -> Vector3 con giros en grados (X, Y, Z locales del hueso)
@export var giros := {}


func _process_modification_with_delta(_delta: float) -> void:
	var esqueleto := get_skeleton()
	if esqueleto == null:
		return
	for nombre in giros:
		var i := esqueleto.find_bone(nombre)
		if i < 0:
			continue
		var g: Vector3 = giros[nombre]
		var extra := Quaternion.from_euler(Vector3(deg_to_rad(g.x), deg_to_rad(g.y), deg_to_rad(g.z)))
		esqueleto.set_bone_pose_rotation(i, esqueleto.get_bone_pose_rotation(i) * extra)
