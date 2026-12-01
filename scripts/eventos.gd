extends Node
## Bus de eventos global (autoload "Eventos").
## Los objetos del nivel emiten estas señales sin necesidad de conocer quién las escucha;
## el nodo Juego (main.tscn) las recibe y actualiza puntuación, monedas e interfaz.

## Se han ganado puntos en una posición del mundo (pisar un enemigo, sacar una moneda...).
signal puntos_ganados(cantidad: int, posicion: Vector3)
## Se ha sacado una moneda de un bloque sorpresa.
signal moneda_recogida(posicion: Vector3)
## El jugador ha llegado a la hoguera.
signal meta_alcanzada
## El jugador ha encendido una hoguera intermedia (punto de control).
signal checkpoint_alcanzado(posicion: Vector3)
