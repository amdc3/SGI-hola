extends SceneTree
## Bot que juega el nivel entero con las reglas reales (la luz se gasta, 3 vidas, 300 s)
## para comprobar que se puede completar de principio a fin.
##   godot --headless --fixed-fps 60 -s tools/bot.gd
## Solo usa lo que "vería" un jugador: el mapa cercano y los enemigos que tiene delante.

var main: Node
var jug
var nivel
var _salto_restante := 0
var _ultimo_x := 0.0
var _atascado := 0.0
var energia_minima := 100.0
var muertes := []


func _solido(c: int, f: int) -> bool:
	return "#BST?".contains(nivel.casilla(c, f))


func _initialize() -> void:
	load("res://scripts/juego.gd").reinicio_rapido = true
	main = load("res://escenas/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	jug = main.get_node("Jugador")
	nivel = main.get_node("Nivel")
	jug.murio.connect(func(causa): muertes.append("%s en x=%.1f" % [causa, jug.global_position.x]))
	root.get_node("Eventos").checkpoint_alcanzado.connect(func(p): print("  checkpoint en x=%.1f (t=%d s)" % [p.x, 300 - main.tiempo]))
	var frames := 0
	while frames < 60 * 320:
		await physics_frame
		frames += 1
		if main.estado != main.Estado.JUGANDO:
			break
		if jug.estado != 0:
			Input.action_release("derecha")
			Input.action_release("saltar")
			_salto_restante = 0
			continue
		energia_minima = minf(energia_minima, jug.energia)
		_decidir(1.0 / 60.0)
		if frames % 600 == 0:
			print("  t=%3d s  x=%6.1f  luz=%3.0f  vidas=%d  puntos=%d" % [frames / 60, jug.global_position.x, jug.energia, main.vidas, main.puntos])
	Input.action_release("derecha")
	Input.action_release("saltar")
	print("RESULTADO: ", ["INICIO", "JUGANDO", "PAUSA", "DERROTA", "VICTORIA"][main.estado])
	print("  x final=%.1f  tiempo usado=%d s  vidas=%d  puntos=%d  monedas=%d" % [jug.global_position.x, 300 - main.tiempo, main.vidas, main.puntos, main.monedas])
	print("  energía mínima=%.0f  muertes=%s" % [energia_minima, muertes])
	quit()


func _decidir(delta: float) -> void:
	Input.action_press("derecha")
	if _salto_restante > 0:
		_salto_restante -= 1
		if _salto_restante == 0:
			Input.action_release("saltar")
		return
	if not jug.is_on_floor():
		return
	var x: float = jug.global_position.x
	var y: float = jug.global_position.y
	var fila_pies := int(nivel.alto - 3 - roundf(y)) # fila de la casilla donde están los pies
	var saltar := false
	# Obstáculo delante (bloque, tronco o escalón).
	for d in [0.7, 1.4]:
		if _solido(int(x + d), fila_pies):
			saltar = true
	# Hueco delante.
	if not _solido(int(x + 1.1), fila_pies + 1) and not _solido(int(x + 0.4), fila_pies + 1):
		saltar = true
	# Enemigo delante a la misma altura.
	for e in get_nodes_in_group("enemigos"):
		if e.muerto:
			continue
		var dx: float = e.global_position.x - x
		if dx > 0.3 and dx < 3.2 and absf(e.global_position.y - y) < 1.2:
			saltar = true
	# Atascado contra algo.
	if absf(x - _ultimo_x) < 0.01:
		_atascado += delta
	else:
		_atascado = 0.0
	_ultimo_x = x
	if _atascado > 0.4:
		saltar = true
		_atascado = 0.0
	if saltar:
		Input.action_press("saltar")
		_salto_restante = 20  # mantener ~0.33 s = salto alto
