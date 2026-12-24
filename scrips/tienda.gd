extends VBoxContainer

const SCRIPT_EXTRAS = preload("res://scrips/sistemas_extra.gd")
const FUENTE_LILITA = preload("res://fonts/lilita-one.regular.ttf")
const SHADER_ICONOS = preload("res://shaders/iconos_edificios.gdshader")

signal compra_realizada(coste: int, extra_qps: float)
signal mejora_clic_comprada(coste: int, nuevo_nivel_clic: int)

var nivel_mejora_clic: int = 1
var coste_clic: int = 100

var orden_generadores: Array[String] = [
	"cursor", "rallador", "raton", "vaca", "granja",
	"fabrica", "cueva", "banco", "templo", "luna", "portal"
]

var generadores: Dictionary = {
	"cursor":   { "nombre": "Cursor Automático",   "coste": 15,         "qps": 0.1,        "cantidad": 0 },
	"rallador": { "nombre": "Rallador Manual",     "coste": 100,        "qps": 1.0,        "cantidad": 0 },
	"raton":    { "nombre": "Ratón Becario",       "coste": 1100,       "qps": 8.0,        "cantidad": 0 },
	"vaca":     { "nombre": "Vaca Feliz",          "coste": 12000,      "qps": 47.0,       "cantidad": 0 },
	"granja":   { "nombre": "Granja Láctea",       "coste": 130000,     "qps": 260.0,      "cantidad": 0 },
	"fabrica":  { "nombre": "Fábrica Cheddar",     "coste": 1400000,    "qps": 1400.0,     "cantidad": 0 },
	"cueva":    { "nombre": "Cueva Maduración",    "coste": 20000000,   "qps": 7800.0,     "cantidad": 0 },
	"banco":    { "nombre": "Banco Suizo",         "coste": 330000000,  "qps": 44000.0,    "cantidad": 0 },
	"templo":   { "nombre": "Templo Parmesano",    "coste": 5100000000, "qps": 260000.0,   "cantidad": 0 },
	"luna":     { "nombre": "Mina Lunar",          "coste": 75000000000,"qps": 1600000.0,  "cantidad": 0 },
	"portal":   { "nombre": "Portal Lácteo",       "coste": 1000000000000,"qps": 10000000.0,"cantidad": 0 }
}

var botones_generadores: Dictionary = {}
var quesos_disponibles: float = 0.0
var sfx_compra: AudioStreamPlayer
var usa_sonido_sintetico: bool = false

@onready var btn_clic: Button = $BtnMejoraClic

func _ready() -> void:
	offset_left = -380.0
	offset_top = -230.0
	offset_bottom = 230.0
	
	# Configurar reproductor de sonido de compra
	sfx_compra = AudioStreamPlayer.new()
	add_child(sfx_compra)
	
	if ResourceLoader.exists("res://sonidos/comprar.mp3"):
		sfx_compra.stream = load("res://sonidos/comprar.mp3")
	elif ResourceLoader.exists("res://sonidos/comprar.wav"):
		sfx_compra.stream = load("res://sonidos/comprar.wav")
	else:
		# Sonido procedural de moneda/compra (dos notas agudas rápidas)
		var gen := AudioStreamGenerator.new()
		gen.mix_rate = 22050.0
		gen.buffer_length = 0.25
		sfx_compra.stream = gen
		sfx_compra.volume_db = -6.0
		usa_sonido_sintetico = true
	
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(350, 340)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	
	var lista_scroll := VBoxContainer.new()
	lista_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_scroll.add_theme_constant_override("separation", 8)
	scroll.add_child(lista_scroll)
	
	for viejo in ["BtnRallador", "BtnRaton", "BtnVaca"]:
		if has_node(viejo):
			get_node(viejo).hide()
	
	for i in range(orden_generadores.size()):
		var id: String = orden_generadores[i]
		
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 8)
		lista_scroll.add_child(fila)
		
		var icono := ColorRect.new()
		icono.custom_minimum_size = Vector2(42, 42)
		var mat := ShaderMaterial.new()
		mat.shader = SHADER_ICONOS
		mat.set_shader_parameter("tipo_icono", i)
		icono.material = mat
		fila.add_child(icono)
		
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 44)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_override("font", FUENTE_LILITA)
		btn.add_theme_font_size_override("font_size", 15)
		btn.pressed.connect(comprar_generador.bind(id))
		fila.add_child(btn)
		
		botones_generadores[id] = btn

func reproducir_sonido_compra() -> void:
	if not usa_sonido_sintetico:
		sfx_compra.pitch_scale = randf_range(0.95, 1.08)
		sfx_compra.play()
		return
	
	sfx_compra.play()
	var playback := sfx_compra.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	
	var sample_rate: float = 22050.0
	var total_muestras: int = int(sample_rate * 0.16)
	var fase: float = 0.0
	var tono_base: float = randf_range(0.96, 1.06)
	
	for i in range(total_muestras):
		var t: float = float(i) / sample_rate
		# Salto de nota Si5 (987 Hz) a Mi6 (1318 Hz) estilo moneda clásica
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
	
	btn_clic.text = "%s Nv.%d (x2 Clic +1%% Q/s) - %s" % [tr("Dedo Maestro"),
		nivel_mejora_clic,
		SCRIPT_EXTRAS.formatear_numero(coste_clic)
	]
	btn_clic.disabled = quesos_disponibles < coste_clic
	
	for id in orden_generadores:
		var item: Dictionary = generadores[id]
		var boton: Button = botones_generadores[id]
		var qps_texto: String = "%.1f" % item["qps"] if item["qps"] < 1.0 else SCRIPT_EXTRAS.formatear_numero(item["qps"])
		boton.text = " [%d] %s (+%s/s) - %s" % [
			item["cantidad"],
			tr(item["nombre"]),
			qps_texto,
			SCRIPT_EXTRAS.formatear_numero(item["coste"])
		]
		boton.disabled = quesos_disponibles < item["coste"]

func _on_btn_mejora_clic_pressed() -> void:
	if quesos_disponibles >= coste_clic:
		var pagado: int = coste_clic
		nivel_mejora_clic += 1
		coste_clic = int(coste_clic * 5.0)
		reproducir_sonido_compra()
		mejora_clic_comprada.emit(pagado, nivel_mejora_clic)

func comprar_generador(id: String) -> void:
	var item: Dictionary = generadores[id]
	if quesos_disponibles >= item["coste"]:
		var pagado: int = item["coste"]
		item["cantidad"] += 1
		item["coste"] = int(ceil(item["coste"] * 1.15))
		reproducir_sonido_compra()
		compra_realizada.emit(pagado, item["qps"])
