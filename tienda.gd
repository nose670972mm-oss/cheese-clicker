extends VBoxContainer

const SCRIPT_EXTRAS: GDScript = preload("res://scrips/sistemas_extra.gd")
const HITOS_NIVEL: Array[int] = [10, 25, 50, 75, 100, 150, 200, 250, 300, 400, 500]

signal compra_realizada(coste: float, extra_qps: float)
signal mejora_clic_comprada(coste: float, nuevo_nivel_clic: int)

var nivel_mejora_clic: int = 1
var coste_clic: float = 100.0

var orden_generadores: Array[String] = [
	"cursor", "rallador", "raton", "vaca", "granja",
	"fabrica", "cueva", "banco", "templo", "luna", "portal"
]

var generadores: Dictionary = {
	"cursor":   { "nombre": "Cursor Automático",   "coste": 15.0,          "qps": 0.5,         "cantidad": 0 },
	"rallador": { "nombre": "Rallador Manual",     "coste": 100.0,         "qps": 4.0,         "cantidad": 0 },
	"raton":    { "nombre": "Ratón Becario",       "coste": 1100.0,        "qps": 32.0,        "cantidad": 0 },
	"vaca":     { "nombre": "Vaca Feliz",          "coste": 12000.0,       "qps": 240.0,       "cantidad": 0 },
	"granja":   { "nombre": "Granja Láctea",       "coste": 130000.0,      "qps": 1800.0,      "cantidad": 0 },
	"fabrica":  { "nombre": "Fábrica Cheddar",     "coste": 1400000.0,     "qps": 15000.0,     "cantidad": 0 },
	"cueva":    { "nombre": "Cueva Maduración",    "coste": 20000000.0,    "qps": 120000.0,    "cantidad": 0 },
	"banco":    { "nombre": "Banco Suizo",         "coste": 330000000.0,   "qps": 1000000.0,   "cantidad": 0 },
	"templo":   { "nombre": "Templo Parmesano",    "coste": 5100000000.0,  "qps": 9000000.0,   "cantidad": 0 },
	"luna":     { "nombre": "Mina Lunar",          "coste": 75000000000.0, "qps": 85000000.0,  "cantidad": 0 },
	"portal":   { "nombre": "Portal Lácteo",       "coste": 1e12,          "qps": 800000000.0, "cantidad": 0 }
}

var botones_generadores: Dictionary = {}
var quesos_disponibles: float = 0.0
var sfx_compra: AudioStreamPlayer
var usa_sonido_sintetico: bool = false

@onready var btn_clic: Button = $BtnMejoraClic
@onready var lista_edificios: VBoxContainer = $ScrollTienda/ListaEdificios

func _ready() -> void:
	sfx_compra = AudioStreamPlayer.new()
	add_child(sfx_compra)
	if ResourceLoader.exists("res://sonidos/comprar.mp3"):
		sfx_compra.stream = load("res://sonidos/comprar.mp3") as AudioStream
	elif ResourceLoader.exists("res://sonidos/comprar.wav"):
		sfx_compra.stream = load("res://sonidos/comprar.wav") as AudioStream
	else:
		var gen: AudioStreamGenerator = AudioStreamGenerator.new()
		gen.mix_rate = 22050.0
		gen.buffer_length = 0.25
		sfx_compra.stream = gen
		sfx_compra.volume_db = -6.0
		usa_sonido_sintetico = true

	for id: String in orden_generadores:
		var ruta_boton: String = "Fila_" + id + "/Boton"
		if lista_edificios.has_node(ruta_boton):
			var btn: Button = lista_edificios.get_node(ruta_boton) as Button
			btn.pressed.connect(comprar_generador.bind(id))
			botones_generadores[id] = btn

func calcular_nivel_herramienta(cantidad: int) -> int:
	var nivel: int = 1
	for h: int in HITOS_NIVEL:
		if cantidad >= h:
			nivel += 1
	return nivel

func reproducir_sonido_compra() -> void:
	if not usa_sonido_sintetico:
		sfx_compra.pitch_scale = randf_range(0.95, 1.08)
		sfx_compra.play()
		return
	sfx_compra.play()
	var playback: AudioStreamGeneratorPlayback = sfx_compra.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var sample_rate: float = 22050.0
	var total_muestras: int = int(sample_rate * 0.16)
	var fase: float = 0.0
	var tono_base: float = randf_range(0.96, 1.06)
	for i: int in range(total_muestras):
		var t: float = float(i) / sample_rate
		var freq: float = (987.77 if t < 0.055 else 1318.51) * tono_base
		fase = fmod(fase + freq / sample_rate, 1.0)
		var envolvente: float = 1.0 - (float(i) / float(total_muestras))
		var onda: float = sin(fase * TAU) * envolvente * 0.35
		playback.push_frame(Vector2(onda, onda))

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		actualizar(quesos_disponibles)

func actualizar(quesos: float) -> void:
	quesos_disponibles = quesos
	btn_clic.text = "%s Nv.%d (x3 Clic +2%% Q/s) - %s" % [
		tr("Dedo Maestro"),
		nivel_mejora_clic,
		SCRIPT_EXTRAS.formatear_numero(coste_clic)
	]
	btn_clic.disabled = quesos_disponibles < coste_clic

	for id: String in orden_generadores:
		if not botones_generadores.has(id):
			continue
		var item: Dictionary = generadores[id] as Dictionary
		var boton: Button = botones_generadores[id] as Button
		var cant: int = int(item["cantidad"])
		var qps_val: float = float(item["qps"])
		var coste_val: float = float(item["coste"])
		var nivel_herr: int = calcular_nivel_herramienta(cant)
		var qps_texto: String = "%.1f" % qps_val if qps_val < 1.0 else SCRIPT_EXTRAS.formatear_numero(qps_val)
		boton.text = " [%d] %s (Nv.%d | +%s/s) - %s" % [
			cant,
			tr(String(item["nombre"])),
			nivel_herr,
			qps_texto,
			SCRIPT_EXTRAS.formatear_numero(coste_val)
		]
		boton.disabled = quesos_disponibles < coste_val

func _on_btn_mejora_clic_pressed() -> void:
	if quesos_disponibles >= coste_clic:
		var pagado: float = coste_clic
		nivel_mejora_clic += 1
		coste_clic = coste_clic * 4.2
		reproducir_sonido_compra()
		mejora_clic_comprada.emit(pagado, nivel_mejora_clic)

func comprar_generador(id: String) -> void:
	var item: Dictionary = generadores[id] as Dictionary
	var coste_actual: float = float(item["coste"])
	if quesos_disponibles >= coste_actual:
		var pagado: float = coste_actual
		var cant_antes: int = int(item["cantidad"])
		var nivel_antes: int = calcular_nivel_herramienta(cant_antes)
		var cant_despues: int = cant_antes + 1
		item["cantidad"] = cant_despues
		var nivel_despues: int = calcular_nivel_herramienta(cant_despues)
		var qps_actual: float = float(item["qps"])
		var extra_qps: float = qps_actual
		# Al subir de nivel de herramienta (10, 25, 50, 100...), multiplica x4 toda la producción de este edificio
		if nivel_despues > nivel_antes:
			var qps_anterior_total: float = qps_actual * float(cant_antes)
			var nuevo_qps: float = qps_actual * 4.0
			item["qps"] = nuevo_qps
			extra_qps = (nuevo_qps * float(cant_despues)) - qps_anterior_total
		item["coste"] = ceilf(coste_actual * 1.14)
		reproducir_sonido_compra()
		compra_realizada.emit(pagado, extra_qps)
