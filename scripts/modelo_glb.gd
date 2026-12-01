@tool
class_name ModeloGLB
extends Node3D
## Muestra solo una parte de un archivo .glb exportado desde Blender.
##
## Nuestros .glb contienen escenas completas (suelo, varios objetos, luces...), así que este
## nodo instancia el .glb, se queda solo con los nodos indicados en `nodos`, lo recoloca para que
## el punto `centro` (los pies del personaje, en coordenadas del .glb) quede en el origen, lo
## escala a la `altura` deseada y lo gira para que mire hacia +X (la dirección de avance del nivel).
##
## También limpia las animaciones: quita las pistas de nodos que ya no existen y anula el
## desplazamiento ("root motion") de un hueso, para que sea el código quien mueva al personaje.
##
## El resultado se guarda en una caché por combinación de parámetros, así que instanciar
## 10 enemigos iguales solo procesa el .glb una vez.
##
## Es @tool para que los modelos también se vean en el editor de Godot.

@export var escena: PackedScene
## Nodos de primer nivel del .glb que se conservan (el resto se elimina).
@export var nodos: PackedStringArray
## Pone a cero la transformación de los nodos conservados (útil si en Blender estaban girados).
@export var resetear_transform := false
## Punto del .glb (tras resetear) que debe quedar en el origen de este nodo (normalmente los pies).
@export var centro := Vector3.ZERO
## Altura del modelo en unidades del .glb.
@export var altura_origen := 1.0
## Altura final deseada en metros (1 metro = 1 casilla del nivel).
@export var altura := 1.0
## Giro en grados sobre el eje Y para que el modelo mire hacia +X.
@export var giro_y := 0.0
## Escala adicional por eje (para estirar el tronco, por ejemplo).
@export var escala_extra := Vector3.ONE
## Animación que se reproduce al empezar (vacío = ninguna).
@export var animacion := ""
@export var velocidad_animacion := 1.0
## Rutas de nodo cuyas pistas de animación se eliminan (p. ej. "mariposa").
@export var quitar_pistas: PackedStringArray
## Nodos cuyas pistas de posición/rotación/escala se eliminan, conservando el resto
## (p. ej. la mariposa: se quita su trayectoria de vuelo pero se mantiene el aleteo).
@export var quitar_movimiento: PackedStringArray
## Animaciones que no deben repetirse en bucle (p. ej. "Subir" de la bandera).
@export var sin_bucle: PackedStringArray
## Hueso cuyo desplazamiento horizontal en la animación se anula (root motion).
@export var anular_avance_hueso := ""
## Fusiona todas las mallas estáticas en una sola (el arbusto tiene más de 1000 hojas).
@export var fusionar_mallas := false
## Sustituye materiales por nombre (p. ej. un degradado de Blender que no se exporta a glTF).
@export var materiales := {}
## Nodos internos del modelo que se eliminan (p. ej. "bola_fire", la esfera que en Blender solo
## servía de modelo para las partículas de la hoguera y no debe verse en el juego).
@export var quitar_nodos: PackedStringArray

static var _cache := {}

var modelo: Node3D
var anim: AnimationPlayer


func _ready() -> void:
	construir()


func construir() -> void:
	if modelo:
		modelo.queue_free()
		modelo = null
	if escena == null:
		return
	var clave := "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [escena.resource_path, ",".join(nodos), resetear_transform,
			fusionar_mallas, ",".join(quitar_pistas), anular_avance_hueso, materiales.keys(),
			",".join(quitar_movimiento), ",".join(sin_bucle), ",".join(quitar_nodos)]
	if not _cache.has(clave):
		_cache[clave] = _preparar()
	modelo = (_cache[clave] as PackedScene).instantiate()
	var base := Basis(Vector3.UP, deg_to_rad(giro_y)) * Basis.from_scale(escala_extra * (altura / altura_origen))
	modelo.transform = Transform3D(base, base * -centro)
	add_child(modelo)  # sin owner: no se guarda dentro de la escena .tscn
	anim = modelo.get_node_or_null("AnimationPlayer")
	if animacion != "":
		reproducir(animacion, 0.0)


## Reproduce una animación con transición suave (mezcla) desde la actual.
func reproducir(nombre: String, mezcla := 0.2, velocidad := -1.0) -> void:
	if anim == null or not anim.has_animation(nombre):
		return
	if anim.current_animation != nombre:
		anim.play(nombre, mezcla)
	anim.speed_scale = velocidad_animacion if velocidad < 0.0 else velocidad


## Todas las mallas visibles del modelo.
func mallas() -> Array:
	return modelo.find_children("*", "GeometryInstance3D", true, false) if modelo else []


## 0 = opaco, 1 = invisible. Se usa para que los enemigos aparezcan al entrar en la luz.
func fijar_transparencia(valor: float) -> void:
	for m: GeometryInstance3D in mallas():
		m.transparency = valor
	visible = valor < 0.99


## Esqueleto del modelo (si tiene rig).
func esqueleto() -> Skeleton3D:
	var lista := modelo.find_children("*", "Skeleton3D", true, false) if modelo else []
	return lista[0] if lista.size() > 0 else null


## Duración de una animación (0 si no existe).
func duracion(nombre: String) -> float:
	return anim.get_animation(nombre).length if anim and anim.has_animation(nombre) else 0.0


func _preparar() -> PackedScene:
	var raiz: Node3D = escena.instantiate()
	for hijo in raiz.get_children():
		if hijo is AnimationPlayer:
			continue
		if not nodos.has(String(hijo.name)):
			raiz.remove_child(hijo)
			hijo.free()
	for nombre in quitar_nodos:
		var sobrante := raiz.find_child(nombre, true, false)
		if sobrante:
			sobrante.get_parent().remove_child(sobrante)
			sobrante.free()
	if not materiales.is_empty():
		for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var actual := mi.get_active_material(s)
				if actual and materiales.has(actual.resource_name):
					mi.set_surface_override_material(s, materiales[actual.resource_name])
	for hijo in raiz.get_children():
		if hijo is Node3D:
			if resetear_transform:
				hijo.transform = Transform3D.IDENTITY
			if fusionar_mallas:
				_fusionar(hijo)
	var ap: AnimationPlayer = raiz.get_node_or_null("AnimationPlayer")
	if ap:
		var biblioteca := AnimationLibrary.new()
		for nombre in ap.get_animation_list():
			var a: Animation = ap.get_animation(nombre).duplicate(true)
			_limpiar_animacion(a)
			if sin_bucle.has(nombre):
				a.loop_mode = Animation.LOOP_NONE
			biblioteca.add_animation(nombre, a)
		for b in ap.get_animation_library_list():
			ap.remove_animation_library(b)
		ap.add_animation_library("", biblioteca)
	raiz.scene_file_path = ""  # que se guarde como escena propia y no como "instancia del .glb"
	var empaquetada := PackedScene.new()
	empaquetada.pack(raiz)
	raiz.free()
	return empaquetada


func _limpiar_animacion(a: Animation) -> void:
	a.loop_mode = Animation.LOOP_LINEAR
	for i in range(a.get_track_count() - 1, -1, -1):
		var ruta := String(a.track_get_path(i))
		if quitar_pistas.has(ruta.get_slice(":", 0)):
			a.remove_track(i)
			continue
		if quitar_movimiento.has(ruta) and a.track_get_type(i) in [Animation.TYPE_POSITION_3D,
				Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
			a.remove_track(i)
			continue
		if anular_avance_hueso != "" and a.track_get_type(i) == Animation.TYPE_POSITION_3D \
				and ruta.ends_with(":" + anular_avance_hueso) and a.track_get_key_count(i) > 0:
			var inicial: Vector3 = a.track_get_key_value(i, 0)
			for k in a.track_get_key_count(i):
				var v: Vector3 = a.track_get_key_value(i, k)
				a.track_set_key_value(i, k, Vector3(inicial.x, v.y, inicial.z))


## Junta todas las MeshInstance3D estáticas que cuelgan de `nodo` en una sola malla,
## con una superficie por material. Pasa de ~1100 llamadas de dibujo a 3 en el arbusto.
func _fusionar(nodo: Node3D) -> void:
	var grupos := {}
	var mallas := nodo.find_children("*", "MeshInstance3D", true, false)
	for mi: MeshInstance3D in mallas:
		if mi.skin != null or mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != nodo:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			if not grupos.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				grupos[mat] = st
			(grupos[mat] as SurfaceTool).append_from(mi.mesh, s, xf)
	if grupos.is_empty():
		return
	var malla := ArrayMesh.new()
	for mat in grupos:
		(grupos[mat] as SurfaceTool).commit(malla)
		malla.surface_set_material(malla.get_surface_count() - 1, mat)
	for mi: MeshInstance3D in mallas:
		if mi.skin == null:
			mi.get_parent().remove_child(mi)
			mi.free()
	var nueva := MeshInstance3D.new()
	nueva.name = "MallaFusionada"
	nueva.mesh = malla
	nodo.add_child(nueva)
	nueva.owner = nodo.owner
