extends CanvasLayer

const SHADER_VENTANA = preload("res://shaders/ventana queso.gdshader")
const SHADER_BOTON = preload("res://shaders/botones.gdshader")
const FUENTE_CHEESE = preload("res://fonts/cheese/Cheese-Regular.otf")
const FUENTE_LILITA = preload("res://fonts/lilita-one.regular.ttf")
const ESCENA_AJUSTES = preload("res://esenas/menu_ajustes.tscn")

var btn_pausa_hud: Button
var fondo_oscuro: ColorRect
var panel_pausa: PanelContainer
var lbl_resumen_sesion: Label
var lbl_aviso_guardado: Label
var instancia_ajustes: Control

var tiempo_sesion: float = 0.0
var escenas_con_pausa: Array[String] = [
	"res://esenas/main.tscn",
	"res://minijuegos/sonic cheese/sonic cheese.tscn",
	"res://minijuegos/pacman/pacman_cheese.tscn",
	"res://minijuegos/atrapar_quesos/atrapar_quesos.tscn",
	"res://minijuegos/flappy_cheese/flappy_cheese.tscn",
	"res://minijuegos/memoria_quesos/memoria_quesos.tscn",
	"res://minijuegos/torre_quesos/torre_quesos.tscn"
]

func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir_ui_pausa()
	get_tree().tree_changed.connect(_actualizar_visibilidad_boton)
	call_deferred("_actualizar_visibilidad_boton")

func _process(delta: float) -> void:
	if not get_tree().paused:
		tiempo_sesion += delta

func _crear_material_boton(c_arriba: Color, c_abajo: Color, c_agujero: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_BOTON
	mat.set_shader_parameter("calidad", 2)
	mat.set_shader_parameter("color_queso_arriba", c_arriba)
	mat.set_shader_parameter("color_queso_abajo", c_abajo)
	mat.set_shader_parameter("color_agujero", c_agujero)
	return mat

func _construir_ui_pausa() -> void:
	# Botón rápido en esquina superior derecha durante partida o minijuego
	btn_pausa_hud = Button.new()
	btn_pausa_hud.text = "⏸ PAUSA"
	btn_pausa_hud.custom_minimum_size = Vector2(130, 42)
	btn_pausa_hud.anchor_left = 1.0
	btn_pausa_hud.anchor_right = 1.0
	btn_pausa_hud.offset_left = -150.0
	btn_pausa_hud.offset_top = 36.0
	btn_pausa_hud.offset_right = -20.0
	btn_pausa_hud.offset_bottom = 78.0
	btn_pausa_hud.material = _crear_material_boton(Color(0.99, 0.84, 0.25), Color(0.88, 0.64, 0.12), Color(0.68, 0.42, 0.05))
	btn_pausa_hud.add_theme_font_override("font", FUENTE_LILITA)
	btn_pausa_hud.add_theme_font_size_override("font_size", 18)
	btn_pausa_hud.add_theme_color_override("font_color", Color(0.22, 0.10, 0.01))
	btn_pausa_hud.pressed.connect(alternar_pausa)
	btn_pausa_hud.visible = false
	add_child(btn_pausa_hud)

	# Fondo oscuro modal
	fondo_oscuro = ColorRect.new()
	fondo_oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo_oscuro.color = Color(0.05, 0.02, 0.01, 0.78)
	fondo_oscuro.visible = false
	add_child(fondo_oscuro)

	# Panel central de Pausa
	panel_pausa = PanelContainer.new()
	panel_pausa.set_anchors_preset(Control.PRESET_CENTER)
	panel_pausa.offset_left = -240.0
	panel_pausa.offset_top = -230.0
	panel_pausa.offset_right = 240.0
	panel_pausa.offset_bottom = 230.0
	
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.12, 0.03, 0.96)
	sb.border_width_left = 4
	sb.border_width_top = 4
	sb.border_width_right = 4
	sb.border_width_bottom = 4
	sb.border_color = Color(0.98, 0.78, 0.20, 1.0)
	sb.corner_radius_top_left = 18
	sb.corner_radius_top_right = 18
	sb.corner_radius_bottom_left = 18
	sb.corner_radius_bottom_right = 18
	panel_pausa.add_theme_stylebox_override("panel", sb)
	fondo_oscuro.add_child(panel_pausa)

	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 28)
	margen.add_theme_constant_override("margin_right", 28)
	margen.add_theme_constant_override("margin_top", 22)
	margen.add_theme_constant_override("margin_bottom", 22)
	panel_pausa.add_child(margen)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margen.add_child(vbox)

	var titulo := Label.new()
	titulo.text = tr("JUEGO PAUSADO")
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_override("font", FUENTE_CHEESE)
	titulo.add_theme_font_size_override("font_size", 38)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.90, 0.25))
	vbox.add_child(titulo)

	lbl_resumen_sesion = Label.new()
	lbl_resumen_sesion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_resumen_sesion.add_theme_font_override("font", FUENTE_LILITA)
	lbl_resumen_sesion.add_theme_font_size_override("font_size", 16)
	lbl_resumen_sesion.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	vbox.add_child(lbl_resumen_sesion)

	var btn_continuar := _crear_boton_menu(tr("CONTINUAR"), _crear_material_boton(Color(0.42, 0.92, 0.52), Color(0.18, 0.72, 0.30), Color(0.10, 0.50, 0.18)))
	btn_continuar.pressed.connect(reanudar_juego)
	vbox.add_child(btn_continuar)

	var btn_ajustes := _crear_boton_menu(tr("AJUSTES"), _crear_material_boton(Color(0.44, 0.84, 1.0), Color(0.04, 0.65, 0.95), Color(0.05, 0.42, 0.72)))
	btn_ajustes.pressed.connect(_abrir_ajustes_en_pausa)
	vbox.add_child(btn_ajustes)

	var btn_guardar := _crear_boton_menu(tr("GUARDAR PARTIDA"), _crear_material_boton(Color(0.99, 0.84, 0.25), Color(0.88, 0.64, 0.12), Color(0.68, 0.42, 0.05)))
	btn_guardar.pressed.connect(_guardar_en_pausa)
	vbox.add_child(btn_guardar)

	var btn_salir_menu := _crear_boton_menu(tr("MENÚ PRINCIPAL"), _crear_material_boton(Color(0.99, 0.29, 0.25), Color(0.85, 0.05, 0.12), Color(0.65, 0.0, 0.05)))
	btn_salir_menu.pressed.connect(_volver_al_menu_principal)
	vbox.add_child(btn_salir_menu)

	lbl_aviso_guardado = Label.new()
	lbl_aviso_guardado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_aviso_guardado.add_theme_font_override("font", FUENTE_LILITA)
	lbl_aviso_guardado.add_theme_font_size_override("font_size", 15)
	lbl_aviso_guardado.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	vbox.add_child(lbl_aviso_guardado)

	# Instancia de Ajustes disponible incluso durante la pausa
	instancia_ajustes = ESCENA_AJUSTES.instantiate() as Control
	instancia_ajustes.visible = false
	add_child(instancia_ajustes)

func _crear_boton_menu(texto: String, mat: ShaderMaterial) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(260, 46)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.material = mat
	btn.add_theme_font_override("font", FUENTE_LILITA)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", Color(0.20, 0.08, 0.01))
	return btn

func _actualizar_visibilidad_boton() -> void:
	if not is_inside_tree():
		return
	var arbol: SceneTree = get_tree()
	if arbol == null or arbol.current_scene == null:
		return
	var ruta: String = arbol.current_scene.scene_file_path
	btn_pausa_hud.visible = (ruta in escenas_con_pausa) and not arbol.paused

func _input(event: InputEvent) -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var ruta: String = get_tree().current_scene.scene_file_path
	if not (ruta in escenas_con_pausa):
		return

	var tecla_pausa: bool = event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.keycode == KEY_P)
	var mando_pausa: bool = event is InputEventJoypadButton and event.pressed and (event.button_index == JOY_BUTTON_START)
	
	if tecla_pausa or mando_pausa:
		if instancia_ajustes != null and instancia_ajustes.visible:
			instancia_ajustes.hide()
		else:
			alternar_pausa()

func alternar_pausa() -> void:
	if get_tree().paused:
		reanudar_juego()
	else:
		pausar_juego()

func pausar_juego() -> void:
	get_tree().paused = true
	btn_pausa_hud.visible = false
	lbl_aviso_guardado.text = ""
	
	var mins: int = int(tiempo_sesion / 60.0)
	var segs: int = int(tiempo_sesion) % 60
	lbl_resumen_sesion.text = "Tiempo en esta sesión: %02d:%02d" % [mins, segs]
	
	panel_pausa.pivot_offset = panel_pausa.size * 0.5
	panel_pausa.scale = Vector2(0.75, 0.75)
	panel_pausa.modulate.a = 0.0
	fondo_oscuro.visible = true
	
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel_pausa, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel_pausa, "modulate:a", 1.0, 0.20)

func reanudar_juego() -> void:
	if instancia_ajustes != null:
		instancia_ajustes.hide()
	fondo_oscuro.visible = false
	get_tree().paused = false
	_actualizar_visibilidad_boton()

func _abrir_ajustes_en_pausa() -> void:
	if instancia_ajustes != null:
		instancia_ajustes.show()

func _guardar_en_pausa() -> void:
	var escena: Node = get_tree().current_scene
	if escena != null and "extras" in escena and "tienda" in escena:
		escena.extras.guardar_partida(escena, escena.tienda)
	lbl_aviso_guardado.text = "✔ Progreso guardado correctamente."

func _volver_al_menu_principal() -> void:
	_guardar_en_pausa()
	reanudar_juego()
	get_tree().change_scene_to_file("res://esenas/MenuPrincipal.tscn")
