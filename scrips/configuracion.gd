extends Node

const RUTA_AJUSTES := "user://ajustes.cfg"

# Perfiles gráficos: 0 = Bajo (sin shaders pesados ni migas), 1 = Medio, 2 = Alto (todo activo)
var perfil_grafico: int = 2
var volumen_general: float = 1.0
var pantalla_completa: bool = false

signal ajustes_cambiados

func _ready() -> void:
	cargar_ajustes()
	aplicar_ajustes()

func aplicar_ajustes() -> void:
	# 1. Aplicar volumen global al bus Master de Godot
	var bus_master: int = AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus_master, linear_to_db(volumen_general))
	AudioServer.set_bus_mute(bus_master, volumen_general <= 0.01)
	
	# 2. Aplicar modo de ventana (Pantalla completa o Maximizada por defecto)
	if pantalla_completa:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	
	# 3. Avisar a las escenas activas para que enciendan/apaguen shaders y partículas
	ajustes_cambiados.emit()


func guardar_ajustes() -> void:
	var config := ConfigFile.new()
	config.set_value("graficos", "perfil", perfil_grafico)
	config.set_value("graficos", "pantalla_completa", pantalla_completa)
	config.set_value("audio", "volumen", volumen_general)
	config.save(RUTA_AJUSTES)

func cargar_ajustes() -> void:
	var config := ConfigFile.new()
	if config.load(RUTA_AJUSTES) == OK:
		perfil_grafico = config.get_value("graficos", "perfil", 2)
		pantalla_completa = config.get_value("graficos", "pantalla_completa", false)
		volumen_general = config.get_value("audio", "volumen", 1.0)
