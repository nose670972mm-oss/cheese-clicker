extends Control

const SFX_CLIC: AudioStream = preload("res://sonidos/sfx_minijuegos/clic_juego.wav")
const SFX_PUNTO: AudioStream = preload("res://sonidos/sfx_minijuegos/punto.wav")
var sfx: AudioStreamPlayer
const RUTA_QUESOS: String = "res://texturas/99_ingredients/ingredients_png/cheese_png/"
const ARCHIVOS_QUESO: Array[String] = [
	"cheddar.png", "camembert.png", "mozzarella.png", "goudse.png",
	"maasdam.png", "parmigiano_reggiano.png", "mascarpone.png", "valencay.png"
]
const FUENTE_CHEESE: FontFile = preload("res://fonts/cheese/Cheese-Regular.otf")
const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")

@onready var grid: GridContainer = $Centro/GridCartas
@onready var lbl_hud: Label = $HUD/LblInfo
@onready var panel_fin: PanelContainer = $PanelFin
@onready var lbl_detalle: Label = $PanelFin/Margen/VBox/LblDetalle
@onready var btn_reintentar: Button = $PanelFin/Margen/VBox/Botones/BtnReintentar
@onready var btn_volver: Button = $PanelFin/Margen/VBox/Botones/BtnVolver

var cartas_datos: Array[String] = []
var cartas_btn: Array[Button] = []
var reveladas: Array[bool] = []
var seleccion_1: int = -1
var seleccion_2: int = -1
var bloqueado: bool = false
var intentos: int = 0
var parejas_encontradas: int = 0

func _ready() -> void:
	panel_fin.visible = false
	sfx = AudioStreamPlayer.new()
	add_child(sfx)
	btn_reintentar.pressed.connect(func() -> void: get_tree().reload_current_scene())
	btn_volver.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://esenas/minijuegos.tscn"))

	for arch: String in ARCHIVOS_QUESO:
		cartas_datos.append(arch)
		cartas_datos.append(arch)
	cartas_datos.shuffle()

	for i: int in range(16):
		reveladas.append(false)
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(115.0, 115.0)
		btn.text = "?"
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.add_theme_font_override("font", FUENTE_CHEESE)
		btn.add_theme_font_size_override("font_size", 34)
		var idx: int = i
		btn.pressed.connect(func() -> void: _pulsar_carta(idx))
		grid.add_child(btn)
		cartas_btn.append(btn)

	_actualizar_hud()

func _actualizar_hud() -> void:
	lbl_hud.text = "PAREJAS: %d / 8   |   INTENTOS: %d" % [parejas_encontradas, intentos]

func _pulsar_carta(idx: int) -> void:
	if bloqueado or reveladas[idx] or idx == seleccion_1:
		return
	var ruta: String = RUTA_QUESOS + cartas_datos[idx]
	sfx.stream = SFX_CLIC
	sfx.play()
	if ResourceLoader.exists(ruta):
		cartas_btn[idx].icon = load(ruta) as Texture2D
		cartas_btn[idx].text = ""

	if seleccion_1 == -1:
		seleccion_1 = idx
	else:
		seleccion_2 = idx
		intentos += 1
		_actualizar_hud()
		bloqueado = true

		if cartas_datos[seleccion_1] == cartas_datos[seleccion_2]:
			reveladas[seleccion_1] = true
			reveladas[seleccion_2] = true
			parejas_encontradas += 1
			sfx.stream = SFX_PUNTO
			sfx.play()
			seleccion_1 = -1
			seleccion_2 = -1
			bloqueado = false
			_actualizar_hud()
			if parejas_encontradas >= 8:
				_finalizar_memoria()
		else:
			await get_tree().create_timer(0.75).timeout
			if is_instance_valid(cartas_btn[seleccion_1]):
				cartas_btn[seleccion_1].icon = null
				cartas_btn[seleccion_1].text = "?"
			if is_instance_valid(cartas_btn[seleccion_2]):
				cartas_btn[seleccion_2].icon = null
				cartas_btn[seleccion_2].text = "?"
			seleccion_1 = -1
			seleccion_2 = -1
			bloqueado = false

func _finalizar_memoria() -> void:
	var monedas: int = maxi(4, 24 - intentos)
	var gemas: int = 4 if intentos <= 12 else 2
	var premio_quesos: float = float(maxi(1000, (30 - intentos) * 450))
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")
	cfg.set_value("minijuegos", "monedas_queso", int(cfg.get_value("minijuegos", "monedas_queso", 0)) + monedas)
	cfg.set_value("minijuegos", "diamantes_queso", int(cfg.get_value("minijuegos", "diamantes_queso", 0)) + gemas)
	cfg.set_value("progreso", "quesos", float(cfg.get_value("progreso", "quesos", 0.0)) + premio_quesos)
	cfg.set_value("estadisticas", "quesos_historicos", float(cfg.get_value("estadisticas", "quesos_historicos", 0.0)) + premio_quesos)
	cfg.save("user://partida.cfg")

	lbl_detalle.text = "¡COMPLETADO EN %d INTENTOS!\n🪙 MONEDAS: +%d\n💎 GEMAS: +%d\n🧀 QUESOS: +%d" % [
		intentos, monedas, gemas, int(premio_quesos)
	]
	panel_fin.visible = true
