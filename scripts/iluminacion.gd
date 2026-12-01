extends Node
## Registro global de fuentes de luz (autoload "Iluminacion").
##
## La mecánica central del juego es la oscuridad: solo se ve lo que está dentro de una luz.
## Cada fuente (el personaje principal, luciérnagas, mariposas, hogueras encendidas, la bandera) se registra aquí
## y debe tener los métodos:
##   centro_luz() -> Vector3   punto desde el que ilumina
##   radio_luz()  -> float     radio en metros (0 = apagada)
## El velo de oscuridad (oscuridad.gd) abre un "agujero" por cada fuente y los enemigos
## consultan iluminacion() para saber si deben hacerse visibles.

var fuentes: Array[Node3D] = []


func registrar(fuente: Node3D) -> void:
	if not fuentes.has(fuente):
		fuentes.append(fuente)


func quitar(fuente: Node3D) -> void:
	fuentes.erase(fuente)


## Cantidad de luz en un punto: 0 = oscuridad total, 1 = completamente iluminado.
## Solo cuenta la distancia en el plano de juego (X, Y).
func iluminacion(punto: Vector3) -> float:
	var luz := 0.0
	for f in fuentes:
		if not is_instance_valid(f):
			continue
		var r: float = f.radio_luz()
		if r <= 0.01:
			continue
		var c: Vector3 = f.centro_luz()
		var d := Vector2(punto.x - c.x, punto.y - c.y).length()
		luz = maxf(luz, 1.0 - smoothstep(r * 0.55, r, d))
		if luz >= 1.0:
			break
	return luz
