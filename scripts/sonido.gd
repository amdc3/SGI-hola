extends Node
## Efectos de sonido (autoload "Sonido"). Los .wav de assets/sonidos/ se generan con
## tools/generar_sonidos.py (síntesis por código, sin material de terceros).

const CARPETA := "res://assets/sonidos/"
const CANALES := 10

var _sonidos := {}
var _reproductores: Array[AudioStreamPlayer] = []
var _siguiente := 0
var _ambiente: AudioStreamPlayer
var _musica: AudioStreamPlayer



func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for nombre in ["salto", "moneda", "pisoton", "muerte", "luciernaga", "mariposa", "hoguera",
			"bandera", "aviso", "reaparecer", "fin", "boton", "grillos", "fuego"]:
		var ruta: String = CARPETA + nombre + ".wav"
		if ResourceLoader.exists(ruta):
			_sonidos[nombre] = load(ruta)
	for bucle in ["grillos", "fuego"]:
		if _sonidos.has(bucle):
			var s: AudioStreamWAV = _sonidos[bucle]
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
	for i in CANALES:
		var r := AudioStreamPlayer.new()
		add_child(r)
		_reproductores.append(r)
	_ambiente = AudioStreamPlayer.new()
	_ambiente.volume_db = -14.0
	add_child(_ambiente)
	
	_musica = AudioStreamPlayer.new()
	_musica.volume_db = -18.0
	add_child(_musica)




## Reproduce un efecto. `variacion` cambia un poco el tono para que no suene repetitivo.
func reproducir(nombre: String, volumen_db := 0.0, variacion := 0.05) -> void:
	if not _sonidos.has(nombre):
		return
	var r := _reproductores[_siguiente]
	_siguiente = (_siguiente + 1) % CANALES
	r.stream = _sonidos[nombre]
	r.volume_db = volumen_db
	r.pitch_scale = 1.0 + randf_range(-variacion, variacion)
	r.play()


func ambiente(nombre: String) -> void:
	if _sonidos.has(nombre) and _ambiente.stream != _sonidos[nombre]:
		_ambiente.stream = _sonidos[nombre]
		_ambiente.play()


## Sonido que se repite en bucle (para un AudioStreamPlayer3D, como el fuego de las hogueras).
func flujo(nombre: String) -> AudioStream:
	return _sonidos.get(nombre)
	
	
## Música de fondo en bucle. Si ya está sonando la misma pista, no la reinicia.
func musica(ruta: String) -> void:
	if not ResourceLoader.exists(ruta):
		return
	var pista: AudioStream = load(ruta)
	if _musica.stream == pista and _musica.playing:
		return
	if pista is AudioStreamMP3:
		(pista as AudioStreamMP3).loop = true
	_musica.stream = pista
	_musica.play()
