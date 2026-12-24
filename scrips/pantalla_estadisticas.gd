extends Control

const SCRIPT_EXTRAS: GDScript = preload("res://scrips/sistemas_extra.gd")
const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")
const SHADER_TARJETA: Shader = preload("res://shaders/tarjeta_logro.gdshader")

@onready var lbl_titulo: Label = $ContenedorPrincipal/TituloStats
@onready var grid_stats: GridContainer = $ContenedorPrincipal/ScrollStats/GridStats
@onready var btn_volver: Button = $ContenedorPrincipal/BtnVolver

func _ready() -> void:
	btn_volver.pressed.connect(_on_btn_volver_pressed)
	_animar_boton(btn_volver)
	_cargar_estadisticas()

func _animar_boton(btn: Button) -> void:
	btn.pivot_offset = btn.size * 0.5
	btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
	btn.mouse_entered.connect(func() -> void:
		var tw: Tween = btn.create_tween().set_parallel(true)
		tw.tween_property(btn, "scale", Vector2(1.07, 1.07), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "rotation_degrees", randf_range(-2.0, 2.0), 0.14)
	)
	btn.mouse_exited.connect(func() -> void:
		var tw: Tween = btn.create_tween().set_parallel(true)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "rotation_degrees", 0.0, 0.14)
	)
	btn.button_down.connect(func() -> void:
		btn.create_tween().tween_property(btn, "scale", Vector2(0.92, 0.92), 0.06).set_trans(Tween.TRANS_QUAD)
	)
	btn.button_up.connect(func() -> void:
		btn.create_tween().tween_property(btn, "scale", Vector2(1.07, 1.07), 0.06).set_trans(Tween.TRANS_QUAD)
	)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_cargar_estadisticas()

func _cargar_estadisticas() -> void:
	for h: Node in grid_stats.get_children():
		h.queue_free()
	
	lbl_titulo.text = tr("ESTADÍSTICAS")
	btn_volver.text = tr("MENÚ")
	
	var cfg: ConfigFile = ConfigFile.new()
	var quesos: float = 0.0
	var nivel_clic: int = 1
	var qps: float = 0.0
	var anejos: int = 0
	var clics: int = 0
	var historicos: float = 0.0
	var tiempo: float = 0.0
	var edificios_totales: int = 0
	
	if cfg.load("user://partida.cfg") == OK:
		quesos = float(cfg.get_value("progreso", "quesos", 0.0))
		nivel_clic = int(cfg.get_value("progreso", "nivel_clic", 1))
		qps = float(cfg.get_value("progreso", "queso_por_segundo", 0.0))
		anejos = int(cfg.get_value("progreso", "quesos_anejos", 0))
		clics = int(cfg.get_value("estadisticas", "clics_totales", 0))
		historicos = float(cfg.get_value("estadisticas", "quesos_historicos", 0.0))
		tiempo = float(cfg.get_value("estadisticas", "tiempo_jugado", 0.0))
		
		var gens: Dictionary = cfg.get_value("tienda", "generadores", {}) as Dictionary
		if gens.is_empty():
			gens = cfg.get_value("generadores", "cantidades", {}) as Dictionary
		for k: Variant in gens:
			var entrada: Variant = gens[k]
			if entrada is Dictionary and (entrada as Dictionary).has("cantidad"):
				edificios_totales += int((entrada as Dictionary)["cantidad"])
			elif entrada is int or entrada is float:
				edificios_totales += int(entrada)
	
	var tarjetas: Array[Array] = [
		[tr("Quesos"), SCRIPT_EXTRAS.formatear_numero(quesos)],
		["Quesos Históricos", SCRIPT_EXTRAS.formatear_numero(historicos)],
		["Producción (Q/s)", "%s Q/s" % SCRIPT_EXTRAS.formatear_numero(qps)],
		["Clics Totales", "%d" % clics],
		[tr("Dedo Maestro"), "Nv. %d" % nivel_clic],
		["Edificios Totales", "%d" % edificios_totales],
		["Quesos Añejos (Prestigio)", "%d (+%d%%)" % [anejos, anejos * 10]],
		["Tiempo Jugado", "%d min %d s" % [int(tiempo / 60.0), int(tiempo) % 60]]
	]
	
	var idx: int = 0
	for par: Array in tarjetas:
		var panel: PanelContainer = PanelContainer.new()
		panel.custom_minimum_size = Vector2(380.0, 74.0)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = SHADER_TARJETA
		mat.set_shader_parameter("desbloqueado", 1.0)
		panel.material = mat
		grid_stats.add_child(panel)
		
		panel.modulate.a = 0.0
		var tw_p: Tween = panel.create_tween()
		tw_p.tween_interval(0.05 * float(idx))
		tw_p.tween_property(panel, "modulate:a", 1.0, 0.25)
		idx += 1
		
		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		panel.add_child(vbox)
		
		var l_tit: Label = Label.new()
		l_tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_tit.add_theme_font_override("font", FUENTE_LILITA)
		l_tit.add_theme_font_size_override("font_size", 16)
		l_tit.add_theme_color_override("font_color", Color(0.32, 0.16, 0.03))
		l_tit.text = str(par[0])
		vbox.add_child(l_tit)
		
		var l_val: Label = Label.new()
		l_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l_val.add_theme_font_override("font", FUENTE_LILITA)
		l_val.add_theme_font_size_override("font_size", 26)
		l_val.add_theme_color_override("font_color", Color(0.15, 0.06, 0.0))
		l_val.text = str(par[1])
		vbox.add_child(l_val)

func _on_btn_volver_pressed() -> void:
	get_tree().change_scene_to_file("res://esenas/MenuPrincipal.tscn")
