class_name HUD
extends CanvasLayer
## Interfaz: marcador (puntos, monedas, barra de luz, mundo, vidas, tiempo), avisos,
## paneles de inicio / pausa / derrota / victoria y fundido a negro para las transiciones.
## Funciona aunque el juego esté en pausa.

signal pulsado_jugar
signal pulsado_reiniciar

@export var titulo_juego := "LA NOCHE DEL BOSQUE"

var _tween_aviso: Tween

@onready var etiqueta_puntos: Label = %Puntos
@onready var etiqueta_monedas: Label = %Monedas
@onready var etiqueta_tiempo: Label = %Tiempo
@onready var etiqueta_vidas: Label = %Vidas
@onready var barra_luz: ProgressBar = %Barra
@onready var aviso: Label = %Aviso
@onready var panel: Control = %Panel
@onready var panel_titulo: Label = %Titulo
@onready var panel_texto: Label = %Texto
@onready var boton: Button = %Boton
@onready var fundido_rect: ColorRect = %Fundido


func _ready() -> void:
	boton.pressed.connect(_on_boton)
	ocultar_paneles()
	aviso.text = ""


func actualizar(puntos: int, monedas: int, tiempo: int, vidas: int) -> void:
	etiqueta_puntos.text = "%06d" % puntos
	etiqueta_monedas.text = "× %02d" % monedas
	etiqueta_tiempo.text = "%03d" % maxi(tiempo, 0)
	etiqueta_tiempo.modulate = Color(1.0, 0.4, 0.35) if tiempo <= 50 else Color.WHITE
	etiqueta_vidas.text = "♥ × %d" % maxi(vidas, 0)


## Barra de luz: amarilla cuando está llena, roja y parpadeante cuando se agota.
func actualizar_luz(energia: float, maximo: float) -> void:
	var f := energia / maximo
	barra_luz.value = f * 100.0
	var relleno := barra_luz.get_theme_stylebox("fill") as StyleBoxFlat
	relleno.bg_color = Color(1.0, 0.25, 0.15).lerp(Color(1.0, 0.82, 0.3), clampf(f * 2.5, 0.0, 1.0))
	barra_luz.modulate.a = 1.0 if f > 0.2 else 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.008))


## Mensaje temporal en el centro de la pantalla.
func mostrar_aviso(texto: String, segundos := 2.0) -> void:
	aviso.text = texto
	aviso.modulate.a = 1.0
	if _tween_aviso:
		_tween_aviso.kill()
	_tween_aviso = create_tween()
	_tween_aviso.tween_interval(segundos)
	_tween_aviso.tween_property(aviso, "modulate:a", 0.0, 0.5)


## Fundido de pantalla: 1 = negro, 0 = transparente. Se puede esperar con `await`.
func fundido(objetivo: float, duracion := 0.5) -> void:
	var t := create_tween()
	t.tween_property(fundido_rect, "color:a", objetivo, duracion)
	await t.finished


func mostrar_inicio(record: int) -> void:
	_mostrar(titulo_juego,
		"Mundo 1-1 · La noche ha caído sobre el bosque\n\n"
		+ "Tu luz se apaga poco a poco: recoge luciérnagas y mariposas\n"
		+ "y enciende las hogueras para no quedarte a oscuras.\n"
		+ "Los enemigos solo se ven cuando entran en tu luz… salvo sus ojos.\n"
		+ "Llega a la bandera de la UA para ganar.\n\n"
		+ "← → / A D   correr      Espacio / W / ↑   saltar (mantén = más alto)\n"
		+ "Esc / P   pausa      R   reiniciar\n\nRécord: %06d" % record,
		"JUGAR  (Enter)")


func mostrar_pausa() -> void:
	_mostrar("PAUSA", "Pulsa Esc o Enter para continuar", "")


func mostrar_derrota(puntos: int, record: int, causa: String) -> void:
	var motivo: String = {"oscuridad": "La oscuridad te ha atrapado.", "tiempo": "Se acabó el tiempo.",
		"vacio": "Has caído al vacío.", "enemigo": "Te han alcanzado."}.get(causa, "")
	_mostrar("FIN DE LA PARTIDA", "%s\n\nPuntuación: %06d\nRécord: %06d" % [motivo, puntos, record], "REINTENTAR  (Enter)")


func mostrar_victoria(puntos: int, record: int) -> void:
	_mostrar("¡BANDERA IZADA!", "Has cruzado la noche.\n\nPuntuación final: %06d\nRécord: %06d" % [puntos, record], "JUGAR OTRA VEZ  (Enter)")


func ocultar_paneles() -> void:
	panel.hide()


func _mostrar(titulo: String, texto: String, texto_boton: String) -> void:
	panel_titulo.text = titulo
	panel_texto.text = texto
	boton.text = texto_boton
	boton.visible = texto_boton != ""
	panel.show()
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.25)
	if boton.visible:
		boton.grab_focus()


func _on_boton() -> void:
	Sonido.reproducir("boton", -4.0, 0.0)
	if panel_titulo.text == titulo_juego:
		pulsado_jugar.emit()
	else:
		pulsado_reiniciar.emit()
