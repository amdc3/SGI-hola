extends SceneTree
## Pruebas automáticas de las mecánicas. Simulan pulsaciones de teclado y comprueban el resultado.
##   godot --headless -s tools/prueba_jugabilidad.gd
var main: Node
var jug
var fallos := 0


func _cargar(consumo_luz := 0.0) -> void:
	if main:
		main.queue_free()
		await process_frame
	paused = false
	load("res://scripts/juego.gd").reinicio_rapido = true
	main = load("res://escenas/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	jug = main.get_node("Jugador")
	jug.consumo = consumo_luz  # por defecto sin gastar luz, para aislar cada prueba


func _esperar(seg: float) -> void:
	for i in int(seg * 60):
		await physics_frame


func _pulsar(accion: String, seg: float) -> void:
	Input.action_press(accion)
	await _esperar(seg)
	Input.action_release(accion)


func _comprobar(nombre: String, ok: bool, info := "") -> void:
	print(("OK    " if ok else "FALLO ") + nombre + "  " + info)
	if not ok:
		fallos += 1


func _cercano(grupo: String, x: float):
	var mejor = null
	for e in get_nodes_in_group(grupo):
		if mejor == null or absf(e.global_position.x - x) < absf(mejor.global_position.x - x):
			mejor = e
	return mejor


func _hijo_cercano(clase_script: String, x: float):
	var mejor = null
	for n in main.get_node("Nivel").get_children():
		if n.get_script() and n.get_script().resource_path.ends_with(clase_script):
			if mejor == null or absf(n.global_position.x - x) < absf(mejor.global_position.x - x):
				mejor = n
	return mejor


func _colocar(x: float, y := 0.05) -> void:
	jug.global_position = Vector3(x, y, 0)
	jug.velocity = Vector3.ZERO
	main.get_node("Camara").reiniciar(x)


func _initialize() -> void:
	# 1) Salto
	await _cargar()
	_colocar(6.0)
	await _esperar(0.3)
	var y0: float = jug.global_position.y
	var ymax := y0
	Input.action_press("saltar")
	for i in 60:
		await physics_frame
		ymax = maxf(ymax, jug.global_position.y)
	Input.action_release("saltar")
	_comprobar("salto largo supera tronco de 4", ymax - y0 > 4.3, "altura=%.2f" % (ymax - y0))
	await _esperar(1.0)
	Input.action_press("saltar")
	await _esperar(0.05)
	Input.action_release("saltar")
	y0 = jug.global_position.y
	ymax = y0
	for i in 60:
		await physics_frame
		ymax = maxf(ymax, jug.global_position.y)
	_comprobar("salto corto más bajo", ymax - y0 < 2.5, "altura=%.2f" % (ymax - y0))

	# 2) Velocidad constante y animación sincronizada
	await _esperar(0.5)
	Input.action_press("derecha")
	await _esperar(0.5)
	var vx: float = jug.velocity.x
	var vel_anim: float = jug.modelo.anim.speed_scale
	Input.action_release("derecha")
	_comprobar("corre a velocidad constante", is_equal_approx(vx, jug.velocidad), "vx=%.2f" % vx)
	_comprobar("animación de correr sincronizada", absf(vel_anim - 7.0 / 0.94 * 1.0417) < 0.1, "speed_scale=%.2f" % vel_anim)

	# 3) Bloque sorpresa
	await _cargar()
	_colocar(16.5)
	await _esperar(0.3)
	await _pulsar("saltar", 0.4)
	await _esperar(1.0)
	_comprobar("golpe de cabeza da moneda", main.monedas == 1 and main.puntos == 200, "monedas=%d puntos=%d" % [main.monedas, main.puntos])

	# 4) Pisotón
	await _cargar()
	_colocar(34.0)
	await _esperar(0.5)
	var zorro = _cercano("enemigos", 40.5)
	jug.global_position = Vector3(zorro.global_position.x, zorro.global_position.y + 2.5, 0)
	jug.velocity = Vector3(0, -2, 0)
	await _esperar(0.6)
	_comprobar("pisotón mata al enemigo", (not is_instance_valid(zorro) or zorro.muerto) and main.puntos == 100, "puntos=%d" % main.puntos)

	# 5) Enemigo invisible a oscuras y visible en la luz
	await _cargar()
	var lejano = _cercano("enemigos", 114.5)
	_colocar(8.0)
	await _esperar(0.5)
	var oculto: bool = not lejano.modelo.visible
	_colocar(lejano.global_position.x - 3.0)
	await _esperar(1.0)
	_comprobar("enemigo oculto a oscuras, visible en la luz", oculto and lejano.modelo.visible and lejano._visibilidad > 0.9, "vis=%.2f" % lejano._visibilidad)

	# 6) Contacto lateral → pierde vida y reaparece en el inicio
	await _cargar()
	_colocar(19.0)
	await _esperar(0.3)
	Input.action_press("derecha")
	for i in 240:
		await physics_frame
		if jug.estado != 0:
			break
	Input.action_release("derecha")
	_comprobar("contacto lateral mata", jug.estado == 1)
	await _esperar(3.1)
	_comprobar("reaparece con una vida menos", jug.estado == 0 and main.vidas == 2 and jug.global_position.x < 6.0, "vidas=%d x=%.1f" % [main.vidas, jug.global_position.x])
	_comprobar("invulnerable tras reaparecer", jug.esta_invulnerable(), "")

	# 7) Luciérnaga recarga la luz
	await _cargar()
	var luciernaga = _hijo_cercano("recarga_luz.gd", 13.5)
	jug.energia = 30.0
	_colocar(luciernaga.global_position.x - 0.2, luciernaga.global_position.y - 0.9)
	await _esperar(0.5)
	_comprobar("luciérnaga recarga luz", jug.energia >= 54.0 and main.puntos == 50, "energia=%.0f" % jug.energia)

	# 8) La luz se apaga con el tiempo y la oscuridad mata
	await _cargar(25.0)
	_colocar(8.0)
	await _esperar(1.0)
	var radio_lleno: float = jug.radio_maximo
	await _esperar(3.5)
	_comprobar("la luz se gasta", jug.energia < 15.0 and jug.radio_luz() < radio_lleno, "energia=%.0f radio=%.2f" % [jug.energia, jug.radio_luz()])
	await _esperar(5.0)
	_comprobar("sin luz demasiado tiempo = muerte", main.vidas == 2, "vidas=%d" % main.vidas)

	# 9) Hoguera intermedia = punto de control
	await _cargar()
	var hoguera = _hijo_cercano("hoguera.gd", 74.5)
	_colocar(hoguera.global_position.x - 2.0)
	jug.energia = 20.0
	Input.action_press("derecha")
	await _esperar(0.5)
	Input.action_release("derecha")
	_comprobar("la hoguera se enciende y recarga", hoguera.encendida and jug.energia > 95.0, "energia=%.0f" % jug.energia)
	_colocar(85.0)  # caer por el hueco de x 86-88
	Input.action_press("derecha")
	await _esperar(1.5)
	Input.action_release("derecha")
	await _esperar(3.5)
	_comprobar("reaparece en la hoguera", jug.estado == 0 and absf(jug.global_position.x - hoguera.global_position.x) < 3.0, "x=%.1f" % jug.global_position.x)

	# 10) Sin vidas = fin de partida
	await _cargar()
	for k in 3:
		await _esperar(0.3)
		jug.morir("vacio")
		await _esperar(3.5)
	_comprobar("tres muertes = fin de partida", main.estado == main.Estado.DERROTA and main.hud.panel.visible, "estado=%d" % main.estado)

	# 11) Bandera: sube y se gana
	await _cargar()
	var bandera = _hijo_cercano("bandera.gd", 198.5)
	var tela: Node3D = bandera.modelo.find_child("Tela", true, false)
	var y_tela_ini := tela.global_position.y
	_colocar(191.0)
	await _esperar(0.3)
	Input.action_press("derecha")
	for i in 300:
		await physics_frame
		if main.estado == main.Estado.VICTORIA:
			break
	Input.action_release("derecha")
	_comprobar("bandera = victoria", main.estado == main.Estado.VICTORIA)
	await _esperar(3.0)
	_comprobar("la bandera ha subido", tela.global_position.y > y_tela_ini + 4.5, "de %.1f a %.1f" % [y_tela_ini, tela.global_position.y])
	await _esperar(4.0)
	_comprobar("bonus de tiempo y panel de victoria", main.tiempo == 0 and main.hud.panel.visible, "puntos=%d" % main.puntos)

	# 12) Reloj
	await _cargar()
	var t0: int = main.tiempo
	await _esperar(2.2)
	_comprobar("el reloj descuenta", main.tiempo <= t0 - 2, "%d -> %d" % [t0, main.tiempo])

	print("FALLOS: ", fallos)
	quit()
