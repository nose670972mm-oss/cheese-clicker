extends Control

const CLAVE_DEBUG: String = "0909"
const RUTA_PARTIDA: String = "user://partida.cfg"
const RUTA_FINALES: String = "user://finales.cfg"

@onready var panel_login: PanelContainer = $PanelLogin
@onready var input_pass: LineEdit = $PanelLogin/Margen/VBox/InputPass
@onready var lbl_error: Label = $PanelLogin/Margen/VBox/LblError
@onready var btn_entrar: Button = $PanelLogin/Margen/VBox/BtnEntrar

@onready var panel_herramientas: PanelContainer = $PanelHerramientas
@onready var lbl_estado: Label = $PanelHerramientas/Margen/VBox/LblEstado
@onready var btn_borrar_todo: Button = $PanelHerramientas/Margen/VBox/BtnBorrarTodo
@onready var btn_dar_quesos: Button = $PanelHerramientas/Margen/VBox/BtnDarQuesos
@onready var btn_dar_decillon: Button = $PanelHerramientas/Margen/VBox/BtnDarDecillon
@onready var btn_volver: Button = $BtnVolver

func _ready() -> void:
	panel_login.visible = true
	panel_herramientas.visible = false
	lbl_error.text = ""
	lbl_estado.text = "Modo Desarrollador listo."
	input_pass.grab_focus()

	btn_entrar.pressed.connect(_verificar_clave)
	input_pass.text_submitted.connect(func(_t: String) -> void: _verificar_clave())
	btn_borrar_todo.pressed.connect(_borrar_todos_los_guardados)
	btn_dar_quesos.pressed.connect(func() -> void: _inyectar_quesos(1_000_000.0))
	btn_dar_decillon.pressed.connect(func() -> void: _inyectar_quesos(1e33))
	btn_volver.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://esenas/menu_principal.tscn"))

func _verificar_clave() -> void:
	if input_pass.text.strip_edges() == CLAVE_DEBUG:
		panel_login.visible = false
		panel_herramientas.visible = true
		lbl_error.text = ""
	else:
		lbl_error.text = "❌ Contraseña incorrecta"
		input_pass.text = ""
		input_pass.grab_focus()

func _borrar_todos_los_guardados() -> void:
	var dir: DirAccess = DirAccess.open("user://")
	var borrados: int = 0
	if dir != null:
		if dir.file_exists("partida.cfg") and dir.remove("partida.cfg") == OK:
			borrados += 1
		if dir.file_exists("finales.cfg") and dir.remove("finales.cfg") == OK:
			borrados += 1

	# Reiniciar estado en memoria de los Autoloads activos
	var gf: Node = get_node_or_null("/root/GestorFinales")
	if gf != null:
		gf.set("finales_completados", 0)
		gf.set("ultimo_final_mostrado", 0)

	lbl_estado.add_theme_color_override("font_color", Color(0.35, 1.0, 0.45))
	lbl_estado.text = "✔ Guardados eliminados (%d archivos). Juego reiniciado a 0." % borrados

func _inyectar_quesos(cantidad: float) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists(RUTA_PARTIDA):
		cfg.load(RUTA_PARTIDA)
	var actuales: float = float(cfg.get_value("progreso", "quesos", 0.0))
	var hist: float = float(cfg.get_value("estadisticas", "quesos_historicos", 0.0))
	cfg.set_value("progreso", "quesos", actuales + cantidad)
	cfg.set_value("estadisticas", "quesos_historicos", hist + cantidad)
	cfg.save(RUTA_PARTIDA)

	lbl_estado.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
	lbl_estado.text = "✔ Quesos inyectados en el guardado. Pulsa JUGAR para probar."
