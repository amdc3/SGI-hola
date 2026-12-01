extends Node3D
## Construye el nivel a partir de un mapa de texto (niveles/nivel_1_1.txt).
## Cada carácter es una casilla de 1×1 metro. Leyenda:
##   #  suelo de tierra con césped        B  bloque de tierra
##   ?  bloque sorpresa (moneda)          S  bloque de madera (escaleras)
##   T  tronco (sustituye a las tuberías) Z  zorro          M  mapache
##   a  arbusto (decoración)              A  árbol (decoración, detrás del camino)
##   P  inicio del jugador                C  hoguera intermedia (punto de control)
##   l  luciérnaga (recarga luz)          m  mariposa (recarga toda la luz + aura)
##   F  bandera de la UA (meta)
## La fila inferior del texto es el fondo del mundo; la parte superior del suelo está en y = 0.

const ESCENA_ZORRO := preload("res://escenas/enemigo_zorro.tscn")
const ESCENA_MAPACHE := preload("res://escenas/enemigo_mapache.tscn")
const ESCENA_BLOQUE_SORPRESA := preload("res://escenas/bloque_sorpresa.tscn")
const ESCENA_HOGUERA := preload("res://escenas/hoguera.tscn")
const ESCENA_BANDERA := preload("res://escenas/bandera.tscn")
const ESCENA_LUCIERNAGA := preload("res://escenas/luciernaga.tscn")
const ESCENA_MARIPOSA := preload("res://escenas/mariposa.tscn")
const GLB_MAPACHE := preload("res://assets/modelos/Mapache.glb")
const GLB_PERSONAJE := preload("res://assets/modelos/personaje.glb")
## Árbol exportado desde Blender con los modificadores aplicados (Matriz, Subdivision Surface y
## Solidificar), para que la copa tenga todas sus hojas como en Blender.
const GLB_ARBOL := preload("res://assets/modelos/arbol.glb")
const NODOS_ARBOL := ["tronco", "hoja", "hoja.001", "hoja.002", "hoja.003", "hoja.004", "hoja.005",
		"hoja.006", "hoja.007"]
## Base del tronco y altura total del árbol en coordenadas de arbol.glb.
const BASE_ARBOL := Vector3(0.0, -17.612, 0.0)
const ALTURA_ARBOL := 23.85
## Radio de la copa (y de las raíces) respecto a la altura del árbol.
const RADIO_COPA := 0.8
## Profundidad del suelo que se añade detrás del camino para apoyar los árboles.
const FONDO_SUELO := 9.0

const SOLIDOS := "#BS"

@export_file("*.txt") var archivo_nivel := "res://niveles/nivel_1_1.txt"
@export var jugador: NodePath
@export var camara: NodePath

@export_group("Materiales")
@export var material_tierra: Material
@export var material_cesped: Material
@export var material_bloque: Material
@export var material_madera: Material
@export var textura_fondo: Texture2D
## Sustituye el material "degradado_hoja" del árbol (su degradado de Blender no se exporta).
@export var material_hojas: Material
## Oscurece la imagen de fondo (la noche del juego es más cerrada que la imagen).
@export var color_fondo := Color(0.8, 0.8, 0.9)
## Altura en metros de cada copia de la imagen de fondo.
@export var altura_fondo := 70.0
## Cuánto acompaña el fondo a la cámara (1 = fijo en pantalla, 0 = fijo en el mundo).
## Un valor intermedio da sensación de profundidad (paralaje).
@export_range(0.0, 1.0) var paralaje_fondo := 0.6

var filas: PackedStringArray
var ancho := 0
var alto := 0
var fondo: Node3D


func _ready() -> void:
	_leer_mapa()
	_crear_colisiones()
	_crear_bloques_visuales()
	_crear_troncos()
	_crear_objetos()
	_crear_limites()
	_crear_fondo()
	var cam := get_node_or_null(camara)
	if cam:
		cam.limite_derecho = float(ancho)


func _process(_delta: float) -> void:
	# El fondo acompaña a la cámara con un poco de paralaje.
	var cam := get_viewport().get_camera_3d()
	if fondo and cam:
		fondo.global_position.x = cam.global_position.x * paralaje_fondo


# ---------------------------------------------------------------- lectura del mapa

func _leer_mapa() -> void:
	var texto := FileAccess.get_file_as_string(archivo_nivel)
	filas = texto.split("\n", false)
	alto = filas.size()
	for f in filas:
		ancho = maxi(ancho, f.length())


func casilla(x: int, f: int) -> String:
	if f < 0 or f >= alto or x < 0 or x >= filas[f].length():
		return " "
	return filas[f][x]


## Posición del centro de la casilla en el mundo.
func centro_casilla(x: int, f: int) -> Vector3:
	return Vector3(x + 0.5, (alto - 3) - f + 0.5, 0.0)


## Posición de la parte inferior de la casilla (donde se apoyan los personajes).
func suelo_casilla(x: int, f: int) -> Vector3:
	return centro_casilla(x, f) - Vector3(0.0, 0.5, 0.0)


# ---------------------------------------------------------------- colisiones

## Una caja de colisión por cada tramo horizontal de bloques sólidos seguidos.
## Así el suelo no tiene "costuras" donde el personaje se pueda enganchar.
func _crear_colisiones() -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "ColisionesMundo"
	add_child(cuerpo)
	for f in alto:
		var x := 0
		while x < ancho:
			if SOLIDOS.contains(casilla(x, f)):
				var inicio := x
				while SOLIDOS.contains(casilla(x, f)):
					x += 1
				_caja_colision(cuerpo, inicio, f, x - inicio, 1)
			else:
				x += 1


func _caja_colision(cuerpo: StaticBody3D, x: int, f: int, w: int, h: int) -> void:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(w, h, 1.0)
	forma.shape = caja
	forma.position = suelo_casilla(x, f) + Vector3(w * 0.5 - 0.5, h * 0.5, 0.0)
	cuerpo.add_child(forma)


# ---------------------------------------------------------------- visuales

## Los cientos de bloques se dibujan con MultiMesh (una sola llamada de dibujo por tipo).
func _crear_bloques_visuales() -> void:
	var tipos := {"#": [], "B": [], "S": [], "cesped": []}
	for f in alto:
		for x in ancho:
			var c := casilla(x, f)
			if tipos.has(c):
				tipos[c].append(centro_casilla(x, f))
				if c == "#" and not SOLIDOS.contains(casilla(x, f - 1)):
					tipos["cesped"].append(centro_casilla(x, f) + Vector3(0.0, 0.5, 0.0))
	var caja := BoxMesh.new()
	caja.size = Vector3.ONE
	var losa := BoxMesh.new()
	losa.size = Vector3(1.0, 0.18, 1.04)
	_multimesh("Suelo", caja, material_tierra, tipos["#"])
	_multimesh("Cesped", losa, material_cesped, tipos["cesped"])
	# Suelo de fondo: una franja de tierra con césped detrás del camino, donde se apoyan los árboles.
	# Es solo decorativa (sin colisión) y no se pone en los huecos del nivel.
	var fondo_tierra := []
	var fondo_cesped := []
	for p: Vector3 in tipos["cesped"]:
		fondo_tierra.append(Vector3(p.x, p.y - 1.0, -0.5 - FONDO_SUELO * 0.5))
		fondo_cesped.append(Vector3(p.x, p.y, -0.5 - FONDO_SUELO * 0.5))
	var caja_fondo := BoxMesh.new()
	caja_fondo.size = Vector3(1.0, 2.0, FONDO_SUELO)
	var losa_fondo := BoxMesh.new()
	losa_fondo.size = Vector3(1.0, 0.18, FONDO_SUELO)
	_multimesh("SueloFondo", caja_fondo, material_tierra, fondo_tierra)
	_multimesh("CespedFondo", losa_fondo, material_cesped, fondo_cesped)
	_multimesh("BloquesTierra", caja, material_bloque, tipos["B"])
	_multimesh("BloquesMadera", caja, material_madera, tipos["S"])


func _multimesh(nombre: String, malla: Mesh, material: Material, posiciones: Array) -> void:
	if posiciones.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla
	mm.instance_count = posiciones.size()
	for i in posiciones.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, posiciones[i]))
	var instancia := MultiMeshInstance3D.new()
	instancia.name = nombre
	instancia.multimesh = mm
	instancia.material_override = material
	add_child(instancia)


## Los troncos ocupan bloques de 2 de ancho y N de alto: se crea una colisión y un modelo por tronco.
func _crear_troncos() -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Troncos"
	add_child(cuerpo)
	for f in alto:
		for x in ancho:
			if casilla(x, f) != "T" or casilla(x - 1, f) == "T" or casilla(x, f - 1) == "T":
				continue
			var w := 0
			while casilla(x + w, f) == "T":
				w += 1
			var h := 0
			while casilla(x, f + h) == "T":
				h += 1
			var base := suelo_casilla(x, f + h - 1)
			_caja_colision(cuerpo, x, f + h - 1, w, h)
			var m := _modelo(GLB_MAPACHE, ["Tronco"], Vector3(-0.22, -1.05, 0.14), 2.1, h)
			m.resetear_transform = true
			var s := float(h) / 2.1
			var grosor := (w * 0.92 / 1.27) / s
			m.escala_extra = Vector3(grosor, 1.0, grosor)
			m.giro_y = 90.0
			m.position = base + Vector3(w * 0.5 - 0.5, 0.0, 0.0)
			m.name = "Tronco"
			cuerpo.add_child(m)


func _crear_objetos() -> void:
	var decoracion := Node3D.new()
	decoracion.name = "Decoracion"
	add_child(decoracion)
	var enemigos := Node3D.new()
	enemigos.name = "Enemigos"
	add_child(enemigos)
	var semilla := RandomNumberGenerator.new()
	semilla.seed = 11
	for f in alto:
		for x in ancho:
			var pos := suelo_casilla(x, f)
			match casilla(x, f):
				"?":
					var b := ESCENA_BLOQUE_SORPRESA.instantiate()
					b.position = centro_casilla(x, f)
					add_child(b)
				"Z", "M":
					var e: Node3D = (ESCENA_ZORRO if casilla(x, f) == "Z" else ESCENA_MAPACHE).instantiate()
					e.position = pos
					enemigos.add_child(e)
				"P":
					var j := get_node(jugador) as Node3D
					j.global_position = pos
				"C":
					var h := ESCENA_HOGUERA.instantiate()
					h.position = pos + Vector3(0.0, 0.0, -0.6)
					add_child(h)
				"F":
					var b := ESCENA_BANDERA.instantiate()
					b.position = pos
					add_child(b)
				"l", "m":
					var r: Node3D = (ESCENA_LUCIERNAGA if casilla(x, f) == "l" else ESCENA_MARIPOSA).instantiate()
					r.position = centro_casilla(x, f)
					add_child(r)
				"a":
					var a := _modelo(GLB_MAPACHE, ["arbusto"], Vector3(34.38, -14.49, 7.5), 7.29, 1.5)
					a.fusionar_mallas = true
					a.position = pos + Vector3(0.0, 0.0, -1.3)
					a.giro_y = semilla.randf_range(0.0, 360.0)
					decoracion.add_child(a)
				"A":
					# Solo donde hay suelo debajo (no en los huecos del nivel).
					if casilla(x, f + 1) != "#":
						continue
					var altura_arbol := semilla.randf_range(5.0, 6.5)
					var t := _modelo(GLB_ARBOL, NODOS_ARBOL, BASE_ARBOL, ALTURA_ARBOL, altura_arbol)
					if material_hojas:
						t.materiales = {"degradado_hoja": material_hojas}
					# La base del tronco queda sobre el césped, justo detrás del camino, y lo bastante
					# atrás para que la copa no tape al personaje ni a los enemigos.
					var detras := 0.6 + altura_arbol * RADIO_COPA
					t.position = pos + Vector3(0.0, 0.0, -detras)
					t.giro_y = semilla.randf_range(0.0, 360.0)
					decoracion.add_child(t)


func _modelo(glb: PackedScene, nodos: Array, centro: Vector3, altura_origen: float, altura: float) -> ModeloGLB:
	var m := ModeloGLB.new()
	m.escena = glb
	m.nodos = PackedStringArray(nodos)
	m.centro = centro
	m.altura_origen = altura_origen
	m.altura = altura
	return m


## Paredes invisibles al principio y al final del nivel.
func _crear_limites() -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Limites"
	add_child(cuerpo)
	for x in [-0.5, ancho + 0.5]:
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(1.0, 40.0, 2.0)
		forma.shape = caja
		forma.position = Vector3(x, 15.0, 0.0)
		cuerpo.add_child(forma)


## Fondo nocturno: varias copias de la imagen de fondo, una al lado de otra, para cubrir todo el
## recorrido de la cámara. Las copias alternan entre la imagen normal y su reflejo en espejo:
## así cada borde se une con su propio reflejo y no se nota el corte entre copias.
func _crear_fondo() -> void:
	if textura_fondo == null:
		return
	fondo = Node3D.new()
	fondo.name = "FondoNocturno"
	fondo.position = Vector3(0.0, 8.0, -45.0)
	add_child(fondo)
	var ancho_copia := altura_fondo * textura_fondo.get_width() / textura_fondo.get_height()
	var plano := QuadMesh.new()
	plano.size = Vector2(ancho_copia, altura_fondo)
	var normal := _material_fondo(false)
	var espejo := _material_fondo(true)
	# El fondo se desplaza más despacio que la cámara: estas copias cubren el nivel de sobra.
	var copias := ceili(ancho * (1.0 - paralaje_fondo) / ancho_copia) + 3
	for i in range(-1, copias):
		var copia := MeshInstance3D.new()
		copia.name = "Copia%d" % i
		copia.mesh = plano
		copia.material_override = espejo if posmod(i, 2) == 1 else normal
		copia.position.x = i * ancho_copia
		fondo.add_child(copia)


func _material_fondo(en_espejo: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = textura_fondo
	mat.albedo_color = color_fondo
	mat.disable_fog = true
	if en_espejo:
		mat.uv1_scale = Vector3(-1.0, 1.0, 1.0)
		mat.uv1_offset = Vector3(1.0, 0.0, 0.0)
	return mat
