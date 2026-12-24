extends Control

const SCRIPT_EXTRAS: GDScript = preload("res://scrips/sistemas_extra.gd")
const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")
const SHADER_TARJETA: Shader = preload("res://shaders/tarjeta_logro.gdshader")

@onready var lbl_titulo: Label = $ContenedorPrincipal/Cabecera/TituloLogros
@onready var lbl_progreso: Label = $ContenedorPrincipal/Cabecera/ProgresoLogros
@onready var barra_progreso: ProgressBar = $ContenedorPrincipal/BarraTotal
@onready var grid_logros: GridContainer = $ContenedorPrincipal/ScrollLogros/GridLogros
@onready var btn_volver: Button = $ContenedorPrincipal/BtnVolver

func _ready() -> void:
	btn_volver.pressed.connect(_on_btn_volver_pressed)
	_animar_boton(btn_volver)
	_cargar_y_mostrar_logros()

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
		_cargar_y_mostrar_logros()

func _cargar_y_mostrar_logros() -> void:
	for h: Node in grid_logros.get_children():
		h.queue_free()
	
	var temp: Node = Node.new()
	temp.set_script(SCRIPT_EXTRAS)
	var logros_dict: Dictionary = (temp.get("logros") as Dictionary).duplicate(true)
	temp.free()
	
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load("user://partida.cfg") == OK:
		var guardados: Dictionary = cfg.get_value("logros", "estado", {}) as Dictionary
		for k: Variant in guardados:
			var clave: String = str(k)
			if logros_dict.has(clave):
				(logros_dict[clave] as Dictionary)["desbloqueado"] = bool(guardados[k])
	
	var total: int = logros_dict.size()
	var desbloqueados: int = 0
	for k: Variant in logros_dict:
		var info_check: Dictionary = logros_dict[k] as Dictionary
		if bool(info_check["desbloqueado"]):
			desbloqueados += 1
	
	lbl_titulo.text = tr("LOGROS")
	lbl_progreso.text = "%d / %d (%d%%)" % [desbloqueados, total, int((float(desbloqueados) / float(maxi(1, total))) * 100.0)]
	barra_progreso.max_value = float(total)
	barra_progreso.value = 0.0
	create_tween().tween_property(barra_progreso, "value", float(desbloqueados), 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	btn_volver.text = tr("MENÚ")
	
	var idx: int = 0
	for k: Variant in logros_dict:
		var info: Dictionary = logros_dict[k] as Dictionary
		var ok: bool = bool(info["desbloqueado"])
		
		var tarjeta: PanelContainer = PanelContainer.new()
		tarjeta.custom_minimum_size = Vector2(380.0, 56.0)
		tarjeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = SHADER_TARJETA
		mat.set_shader_parameter("desbloqueado", 1.0 if ok else 0.0)
		tarjeta.material = mat
		grid_logros.add_child(tarjeta)
		
		tarjeta.modulate.a = 0.0
		var tw_t: Tween = tarjeta.create_tween()
		tw_t.tween_interval(minf(0.02 * float(idx), 0.6))
		tw_t.tween_property(tarjeta, "modulate:a", 1.0, 0.22)
		idx += 1
		
		var margen: MarginContainer = MarginContainer.new()
		margen.add_theme_constant_override("margin_left", 14)
		margen.add_theme_constant_override("margin_right", 14)
		tarjeta.add_child(margen)
		
		var lbl: Label = Label.new()
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", FUENTE_LILITA)
		lbl.add_theme_font_size_override("font_size", 17)
		lbl.text = "%s  %s" % ["[✔]" if ok else "[🔒]", tr(String(info["nombre"]))]
		lbl.add_theme_color_override("font_color", Color(0.20, 0.10, 0.01) if ok else Color(0.85, 0.85, 0.85))
		margen.add_child(lbl)

func _on_btn_volver_pressed() -> void:
	get_tree().change_scene_to_file("res://esenas/MenuPrincipal.tscn")
