extends Node3D
## Nodo raíz de la escena principal. Controla el estado de la partida, la puntuación,
## las monedas, las vidas, los puntos de control, el tiempo y la interfaz.
## Escucha las señales del bus "Eventos".

enum Estado { INICIO, JUGANDO, PAUSA, DERROTA, VICTORIA }

const PUNTOS_POR_SEGUNDO := 50
const ARCHIVO_RECORD := "user://record.cfg"

## Al reiniciar desde la pantalla de fin, no se vuelve a mostrar la pantalla de título.
static var reinicio_rapido := false

@export var tiempo_inicial := 300
@export var vidas_iniciales := 3

var estado := Estado.INICIO
var puntos := 0
var monedas := 0
var tiempo := 0
var vidas := 3
var record := 0
var punto_control := Vector3.ZERO
var _reapareciendo := false
var _avisado_luz := false

@onready var jugador: Jugador = $Jugador
@onready var camara: Camera3D = $Camara
@onready var reloj: Timer = $RelojNivel
@onready var hud: HUD = $HUD


func _ready() -> void:
	tiempo = tiempo_inicial
	vidas = vidas_iniciales
	record = _cargar_record()
	punto_control = jugador.global_position
	Eventos.puntos_ganados.connect(_on_puntos_ganados)
	Eventos.moneda_recogida.connect(_on_moneda_recogida)
	Eventos.meta_alcanzada.connect(_on_meta_alcanzada)
	Eventos.checkpoint_alcanzado.connect(_on_checkpoint_alcanzado)
	jugador.murio.connect(_on_jugador_murio)
	jugador.energia_cambiada.connect(_on_energia_cambiada)
	reloj.timeout.connect(_on_reloj)
	hud.pulsado_jugar.connect(_empezar)
	hud.pulsado_reiniciar.connect(reiniciar)
	_actualizar_hud()
	Sonido.ambiente("grillos")
	Sonido.musica("res://assets/sonidos/musica_fondo.mp3")
	if reinicio_rapido:
		_empezar()
	else:
		get_tree().paused = true
		hud.mostrar_inicio(record)
	hud.fundido(0.0, 0.8)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("reiniciar"):
		reiniciar()
		return
	match estado:
		Estado.INICIO:
			if evento.is_action_pressed("aceptar") or evento.is_action_pressed("saltar"):
				_empezar()
		Estado.JUGANDO:
			if evento.is_action_pressed("pausa"):
				estado = Estado.PAUSA
				get_tree().paused = true
				hud.mostrar_pausa()
		Estado.PAUSA:
			if evento.is_action_pressed("pausa") or evento.is_action_pressed("aceptar"):
				estado = Estado.JUGANDO
				get_tree().paused = false
				hud.ocultar_paneles()
		Estado.DERROTA, Estado.VICTORIA:
			if evento.is_action_pressed("aceptar"):
				reiniciar()


func _empezar() -> void:
	if estado != Estado.INICIO:
		return
	estado = Estado.JUGANDO
	get_tree().paused = false
	hud.ocultar_paneles()
	reloj.start()


func reiniciar() -> void:
	reinicio_rapido = true
	get_tree().paused = false
	await hud.fundido(1.0, 0.35)
	get_tree().reload_current_scene()


func _actualizar_hud() -> void:
	hud.actualizar(puntos, monedas, tiempo, vidas)


# ---------------------------------------------------------------- eventos

func _on_reloj() -> void:
	if estado != Estado.JUGANDO or _reapareciendo:
		return
	tiempo -= 1
	_actualizar_hud()
	if tiempo == 50:
		hud.mostrar_aviso("¡Date prisa!")
	if tiempo <= 0:
		jugador.morir("tiempo")


func _on_puntos_ganados(cantidad: int, posicion: Vector3) -> void:
	puntos += cantidad
	_actualizar_hud()
	_texto_flotante("+%d" % cantidad, posicion)


func _on_moneda_recogida(_posicion: Vector3) -> void:
	monedas += 1
	Sonido.reproducir("moneda", -3.0, 0.0)
	_actualizar_hud()


func _on_energia_cambiada(energia: float, maximo: float) -> void:
	hud.actualizar_luz(energia, maximo)
	if energia <= maximo * 0.2 and not _avisado_luz and estado == Estado.JUGANDO:
		_avisado_luz = true
		Sonido.reproducir("aviso", -2.0, 0.0)
		hud.mostrar_aviso("¡Tu luz se apaga! Busca luciérnagas")
	elif energia > maximo * 0.35:
		_avisado_luz = false


func _on_checkpoint_alcanzado(posicion: Vector3) -> void:
	punto_control = posicion
	hud.mostrar_aviso("Hoguera encendida · punto de control")


## Al morir se pierde una vida y se reaparece en la última hoguera encendida.
## Sin vidas (o si se acaba el tiempo) termina la partida.
func _on_jugador_murio(causa: String) -> void:
	if estado != Estado.JUGANDO:
		return
	vidas -= 1
	_actualizar_hud()
	if vidas <= 0 or causa == "tiempo":
		estado = Estado.DERROTA
		reloj.stop()
		await get_tree().create_timer(1.8).timeout
		Sonido.reproducir("fin", -2.0, 0.0)
		await hud.fundido(0.6, 0.6)
		_guardar_record()
		hud.mostrar_derrota(puntos, record, causa)
		return
	_reapareciendo = true
	await get_tree().create_timer(1.6).timeout
	await hud.fundido(1.0, 0.4)
	jugador.reaparecer(punto_control)
	camara.reiniciar(punto_control.x)
	await get_tree().create_timer(0.2).timeout
	Sonido.reproducir("reaparecer", -3.0, 0.0)
	hud.mostrar_aviso("Vidas: %d" % vidas, 1.5)
	await hud.fundido(0.0, 0.4)
	_reapareciendo = false


func _on_meta_alcanzada() -> void:
	if estado != Estado.JUGANDO:
		return
	estado = Estado.VICTORIA
	reloj.stop()
	await get_tree().create_timer(2.6).timeout  # mientras sube la bandera
	# El tiempo restante se convierte en puntos.
	while tiempo > 0:
		var paso := mini(tiempo, 5)
		tiempo -= paso
		puntos += paso * PUNTOS_POR_SEGUNDO
		_actualizar_hud()
		Sonido.reproducir("boton", -12.0, 0.0)
		await get_tree().create_timer(0.03).timeout
	_guardar_record()
	hud.mostrar_victoria(puntos, record)


func _texto_flotante(texto: String, posicion: Vector3) -> void:
	var etiqueta := Label3D.new()
	etiqueta.text = texto
	etiqueta.font_size = 64
	etiqueta.pixel_size = 0.01
	etiqueta.outline_size = 14
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.no_depth_test = true
	etiqueta.modulate = Color(1.0, 0.95, 0.6)
	add_child(etiqueta)
	etiqueta.global_position = posicion
	var t := etiqueta.create_tween().set_parallel(true)
	t.tween_property(etiqueta, "global_position:y", posicion.y + 1.5, 0.8)
	t.tween_property(etiqueta, "modulate:a", 0.0, 0.8).set_delay(0.3)
	t.chain().tween_callback(etiqueta.queue_free)


# ---------------------------------------------------------------- récord

func _cargar_record() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(ARCHIVO_RECORD) == OK:
		return int(cfg.get_value("partida", "record", 0))
	return 0


func _guardar_record() -> void:
	if puntos <= record:
		return
	record = puntos
	var cfg := ConfigFile.new()
	cfg.set_value("partida", "record", record)
	cfg.save(ARCHIVO_RECORD)
