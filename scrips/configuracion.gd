extends Node

const RUTA_AJUSTES := "user://ajustes.cfg"

# Perfiles gráficos: 0 = Bajo, 1 = Medio, 2 = Alto
var perfil_grafico: int = 2
var volumen_general: float = 1.0
var pantalla_completa: bool = false

signal ajustes_cambiados

func _ready() -> void:
	cargar_ajustes()
	get_tree().tree_changed.connect(_sincronizar_shaders_escena)
	aplicar_ajustes()

func aplicar_ajustes() -> void:
	var bus_master: int = AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus_master, linear_to_db(volumen_general))
	AudioServer.set_bus_mute(bus_master, volumen_general <= 0.01)
	
	if pantalla_completa:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	
	# Mantener siempre 60 FPS fluidos en todos los perfiles
	Engine.max_fps = 60
	
	_sincronizar_shaders_escena()
	ajustes_cambiados.emit()

func _sincronizar_shaders_escena() -> void:
	if not is_inside_tree():
		return
	var arbol: SceneTree = get_tree()
	if arbol == null or arbol.root == null:
		return
	_aplicar_calidad_en_arbol(arbol.root)

func _aplicar_calidad_en_arbol(nodo: Node) -> void:
	if nodo is CanvasItem and nodo.material is ShaderMaterial:
		var mat: ShaderMaterial = nodo.material
		mat.set_shader_parameter("calidad", perfil_grafico)
	
	for hijo in nodo.get_children():
		_aplicar_calidad_en_arbol(hijo)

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
