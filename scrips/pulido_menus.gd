extends Node

const FUENTE_CHEESE: FontFile = preload("res://fonts/cheese/Cheese-Regular.otf")
const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")
const SHADER_BOTON: Shader = preload("res://shaders/botones.gdshader")

var escena_anterior: String = ""
var capa_fps: CanvasLayer
var lbl_fps: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_crear_monitor_fps()
	get_tree().node_added.connect(_preparar_nodo_ui)
	get_tree().tree_changed.connect(_al_cambiar_escena)

func _crear_monitor_fps() -> void:
	capa_fps = CanvasLayer.new()
	capa_fps.layer = 90
	add_child(capa_fps)

	lbl_fps = Label.new()
	lbl_fps.anchor_left = 1.0
	lbl_fps.anchor_right = 1.0
	lbl_fps.offset_left = -110.0
	lbl_fps.offset_top = 8.0
	lbl_fps.offset_right = -12.0
	lbl_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_fps.add_theme_font_override("font", FUENTE_LILITA)
	lbl_fps.add_theme_font_size_override("font_size", 16)
	lbl_fps.add_theme_color_override("font_color", Color(0.55, 1.0, 0.45))
	lbl_fps.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.01, 1.0))
	lbl_fps.add_theme_constant_override("outline_size", 4)
	capa_fps.add_child(lbl_fps)

	var cfg: ConfigFile = ConfigFile.new()
	var ver: bool = false
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		ver = bool(cfg.get_value("ajustes", "mostrar_fps", false))
	capa_fps.visible = ver

func set_fps_visible(estado: bool) -> void:
	if capa_fps != null:
		capa_fps.visible = estado

func _process(_delta: float) -> void:
	if capa_fps != null and capa_fps.visible and lbl_fps != null:
		lbl_fps.text = "FPS: %d" % Engine.get_frames_per_second()

func _al_cambiar_escena() -> void:
	if not is_inside_tree():
		return
	var arbol: SceneTree = get_tree()
	if arbol == null or arbol.current_scene == null:
		return
	var ruta: String = arbol.current_scene.scene_file_path
	if ruta != "" and ruta != escena_anterior:
		escena_anterior = ruta
		if arbol.current_scene is Control:
			var raiz: Control = arbol.current_scene as Control
			raiz.modulate.a = 0.0
			raiz.create_tween().tween_property(raiz, "modulate:a", 1.0, 0.25)
		call_deferred("_dar_foco_inicial_para_mando", arbol.current_scene)

func _dar_foco_inicial_para_mando(escena: Node) -> void:
	if not is_instance_valid(escena):
		return
	var botones: Array[Node] = escena.find_children("*", "Button", true, false)
	for b: Node in botones:
		var btn: Button = b as Button
		if btn != null and btn.visible and not btn.disabled and btn.focus_mode != Control.FOCUS_NONE:
			btn.grab_focus()
			break

func _preparar_nodo_ui(nodo: Node) -> void:
	if nodo is Button:
		var btn: Button = nodo as Button
		if not btn.focus_entered.is_connected(_on_boton_foco_entrado.bind(btn)):
			btn.focus_entered.connect(_on_boton_foco_entrado.bind(btn))
			btn.focus_exited.connect(_on_boton_foco_salido.bind(btn))

	# Estilizar cualquier PanelFin / PanelGameOver de todos los minijuegos
	if nodo is PanelContainer and (nodo.name == "PanelFin" or nodo.name == "PanelGameOver"):
		var panel: PanelContainer = nodo as PanelContainer
		call_deferred("_estilizar_panel_fin_minijuego", panel)

func _estilizar_panel_fin_minijuego(panel: PanelContainer) -> void:
	if not is_instance_valid(panel):
		return
	panel.z_index = 40
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.20, 0.11, 0.03, 0.96)
	sb.border_width_left = 5
	sb.border_width_top = 5
	sb.border_width_right = 5
	sb.border_width_bottom = 5
	sb.border_color = Color(1.0, 0.82, 0.18, 1.0)
	sb.corner_radius_top_left = 22
	sb.corner_radius_top_right = 22
	sb.corner_radius_bottom_left = 22
	sb.corner_radius_bottom_right = 22
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.75)
	sb.shadow_size = 24
	panel.add_theme_stylebox_override("panel", sb)

	# Estilizar títulos y textos dentro del panel
	for lbl_node: Node in panel.find_children("*", "Label", true, false):
		var lbl: Label = lbl_node as Label
		if lbl.name.contains("Titulo"):
			lbl.add_theme_font_override("font", FUENTE_CHEESE)
			lbl.add_theme_font_size_override("font_size", 34)
			lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.22))
			lbl.add_theme_color_override("font_outline_color", Color(0.22, 0.08, 0.01))
			lbl.add_theme_constant_override("outline_size", 7)
		else:
			lbl.add_theme_font_override("font", FUENTE_LILITA)
			lbl.add_theme_font_size_override("font_size", 20)
			lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))

	# Estilizar botones de Reintentar / Salir con el shader de queso
	for btn_node: Node in panel.find_children("*", "Button", true, false):
		var btn: Button = btn_node as Button
		btn.custom_minimum_size = Vector2(180.0, 50.0)
		var es_reintentar: bool = btn.name.contains("Reintentar")
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = SHADER_BOTON
		mat.set_shader_parameter("calidad", 2)
		if es_reintentar:
			mat.set_shader_parameter("color_queso_arriba", Color(0.42, 0.92, 0.52))
			mat.set_shader_parameter("color_queso_abajo", Color(0.18, 0.72, 0.30))
			mat.set_shader_parameter("color_agujero", Color(0.10, 0.50, 0.18))
			btn.add_theme_color_override("font_color", Color(0.12, 0.06, 0.01))
		else:
			mat.set_shader_parameter("color_queso_arriba", Color(0.99, 0.29, 0.25))
			mat.set_shader_parameter("color_queso_abajo", Color(0.85, 0.05, 0.12))
			mat.set_shader_parameter("color_agujero", Color(0.65, 0.0, 0.05))
			btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.90))
		btn.material = mat
		btn.add_theme_font_override("font", FUENTE_LILITA)
		btn.add_theme_font_size_override("font_size", 20)

	# Animación de entrada elástica cada vez que pierdes o ganas
	panel.visibility_changed.connect(func() -> void:
		if panel.visible:
			panel.pivot_offset = panel.size * 0.5
			panel.scale = Vector2(0.65, 0.65)
			panel.modulate.a = 0.0
			var tw: Tween = panel.create_tween().set_parallel(true)
			tw.tween_property(panel, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(panel, "modulate:a", 1.0, 0.22)
			var btn_ok: Button = panel.find_child("BtnReintentar", true, false) as Button
			if btn_ok != null:
				btn_ok.grab_focus()
	)

func _on_boton_foco_entrado(btn: Button) -> void:
	if not is_instance_valid(btn):
		return
	btn.pivot_offset = btn.size * 0.5
	var tw: Tween = btn.create_tween().set_parallel(true)
	tw.tween_property(btn, "scale", Vector2(1.07, 1.07), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "modulate", Color(1.16, 1.12, 0.90), 0.12)

func _on_boton_foco_salido(btn: Button) -> void:
	if not is_instance_valid(btn):
		return
	var tw: Tween = btn.create_tween().set_parallel(true)
	tw.tween_property(btn, "scale", Vector2.ONE, 0.12)
	tw.tween_property(btn, "modulate", Color.WHITE, 0.12)
