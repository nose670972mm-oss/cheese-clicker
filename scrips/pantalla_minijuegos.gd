extends Control

const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")
const SHADER_BOTON: Shader = preload("res://shaders/botones.gdshader")
const JUEGOS: Array[Dictionary] = [
	{ "nombre": "1. SONIC CHEESE RUNNER",    "ruta": "res://minijuegos/sonic cheese/sonic cheese.tscn",     "c1": Color(0.25, 0.65, 1.0), "c2": Color(0.08, 0.35, 0.88), "c3": Color(0.03, 0.18, 0.58), "txt": Color(1.0, 0.96, 0.85) },
	{ "nombre": "2. CHEESE PAC-MAN ARCADE",  "ruta": "res://minijuegos/pacman/pacman_cheese.tscn",          "c1": Color(0.99, 0.84, 0.25), "c2": Color(0.88, 0.64, 0.12), "c3": Color(0.68, 0.42, 0.05), "txt": Color(0.22, 0.10, 0.01) },
	{ "nombre": "3. ATRAPAR QUESOS DORADOS", "ruta": "res://minijuegos/atrapar_quesos/atrapar_quesos.tscn", "c1": Color(1.0, 0.65, 0.20), "c2": Color(0.88, 0.42, 0.08), "c3": Color(0.60, 0.22, 0.02), "txt": Color(0.22, 0.08, 0.01) },
	{ "nombre": "4. FLAPPY CHEESE",          "ruta": "res://minijuegos/flappy_cheese/flappy_cheese.tscn",   "c1": Color(0.42, 0.92, 0.52), "c2": Color(0.18, 0.72, 0.30), "c3": Color(0.10, 0.50, 0.18), "txt": Color(0.15, 0.08, 0.01) },
	{ "nombre": "5. MEMORIA DE QUESOS",      "ruta": "res://minijuegos/memoria_quesos/memoria_quesos.tscn", "c1": Color(0.75, 0.52, 1.0), "c2": Color(0.52, 0.25, 0.88), "c3": Color(0.32, 0.12, 0.62), "txt": Color(1.0, 0.96, 0.95) },
	{ "nombre": "6. TORRE DE QUESOS",        "ruta": "res://minijuegos/torre_quesos/torre_quesos.tscn",     "c1": Color(1.0, 0.45, 0.35), "c2": Color(0.85, 0.18, 0.15), "c3": Color(0.58, 0.05, 0.05), "txt": Color(1.0, 0.95, 0.85) }
]

@onready var lbl_inventario: Label = $Contenedor/LblInventario
@onready var grid_juegos: Control = $Contenedor/GridJuegos
@onready var btn_volver: Button = $Contenedor/BtnVolver

func _ready() -> void:
	GestorMusica.cambiar_pista(GestorMusica.musica_menu, -3.0)
	_cargar_inventario_minijuegos()

	for h: Node in grid_juegos.get_children():
		h.queue_free()

	var columnas: GridContainer = GridContainer.new()
	columnas.columns = 2
	columnas.add_theme_constant_override("h_separation", 18)
	columnas.add_theme_constant_override("v_separation", 14)
	columnas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid_juegos.add_child(columnas)

	for j: Dictionary in JUEGOS:
		var btn: Button = Button.new()
		btn.text = j["nombre"] as String
		btn.custom_minimum_size = Vector2(360.0, 56.0)

		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = SHADER_BOTON
		mat.set_shader_parameter("calidad", 2)
		mat.set_shader_parameter("color_queso_arriba", j["c1"])
		mat.set_shader_parameter("color_queso_abajo", j["c2"])
		mat.set_shader_parameter("color_agujero", j["c3"])
		btn.material = mat

		btn.add_theme_font_override("font", FUENTE_LILITA)
		btn.add_theme_font_size_override("font_size", 20)
		btn.add_theme_color_override("font_color", j["txt"] as Color)

		var ruta_destino: String = j["ruta"] as String
		btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(ruta_destino))
		columnas.add_child(btn)

	btn_volver.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://esenas/MenuPrincipal.tscn")
	)

func _cargar_inventario_minijuegos() -> void:
	var monedas: int = 0
	var diamantes: int = 0
	var record: int = 0
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		monedas = int(cfg.get_value("minijuegos", "monedas_queso", 0))
		diamantes = int(cfg.get_value("minijuegos", "diamantes_queso", 0))
		record = int(cfg.get_value("minijuegos", "record_sonic", 0))
	lbl_inventario.text = "🪙 MONEDAS: %d   |   💎 GEMAS: %d   |   RÉCORD SONIC: %d" % [
		monedas, diamantes, record
	]
