extends Control

@onready var lbl_inventario: Label = $Contenedor/LblInventario
@onready var btn_sonic: Button = $Contenedor/GridJuegos/BtnSonicRunner
@onready var btn_volver: Button = $Contenedor/BtnVolver

func _ready() -> void:
	GestorMusica.cambiar_pista(GestorMusica.musica_menu, -3.0)
	_cargar_inventario_minijuegos()
	
	btn_sonic.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://minijuegos/sonic cheese/sonic cheese.tscn")
	)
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
	
	lbl_inventario.text = "MONEDAS DE QUESO: %d   |   DIAMANTES DE QUESO: %d   |   RÉCORD SONIC: %d" % [
		monedas, diamantes, record
	]
