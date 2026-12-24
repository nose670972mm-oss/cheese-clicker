extends Node

const SCRIPT_EXTRAS = preload("res://scrips/sistemas_extra.gd")
const FUENTE_LILITA = preload("res://fonts/lilita-one.regular.ttf")

var capa_ui: CanvasLayer
var contenedor_botones: HBoxContainer
var btn_logros: Button
var btn_stats: Button

var panel_modal: PanelContainer
var label_modal_titulo: Label
var lista_modal: VBoxContainer

func _ready() -> void:
	capa_ui = CanvasLayer.new()
	capa_ui.layer = 40
	add_child(capa_ui)
	
	contenedor_botones = HBoxContainer.new()
	contenedor_botones.position = Vector2(18, 68)
	contenedor_botones.add_theme_constant_override("separation", 10)
	capa_ui.add_child(contenedor_botones)
	
	btn_logros = Button.new()
	btn_logros.custom_minimum_size = Vector2(165, 42)
	btn_logros.add_theme_font_override("font", FUENTE_LILITA)
	btn_logros.add_theme_font_size_override("font_size", 16)
	btn_logros.pressed.connect(_abrir_modal_logros)
	contenedor_botones.add_child(btn_logros)
	
	btn_stats = Button.new()
	btn_stats.custom_minimum_size = Vector2(155, 42)
	btn_stats.add_theme_font_override("font", FUENTE_LILITA)
	btn_stats.add_theme_font_size_override("font_size", 16)
	btn_stats.pressed.connect(_abrir_modal_estadisticas)
	contenedor_botones.add_child(btn_stats)
	
	_construir_modal()
	get_tree().tree_changed.connect(_verificar_visibilidad)
	call_deferred("_verificar_visibilidad")

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_actualizar_textos()

func _verificar_visibilidad() -> void:
	if not is_inside_tree():
		return
	var arbol: SceneTree = get_tree()
	if arbol == null or arbol.current_scene == null:
		return
	
	var ruta: String = arbol.current_scene.scene_file_path.to_lower()
	var en_menu: bool = "menu" in ruta
	capa_ui.visible = en_menu
	if en_menu:
		_actualizar_textos()
	else:
		panel_modal.hide()

func _leer_datos_guardados() -> Dictionary:
	var temp := Node.new()
	temp.set_script(SCRIPT_EXTRAS)
	
	var cfg := ConfigFile.new()
	var datos := {
		"quesos": 0.0,
		"nivel_clic": 1,
		"qps": 0.0,
		"anejos": 0,
		"clics": 0,
		"historicos": 0.0,
		"tiempo": 0.0,
		"logros": temp.logros.duplicate(true)
	}
	temp.free()
	
	if cfg.load("user://partida.cfg") == OK:
		datos["quesos"] = cfg.get_value("progreso", "quesos", 0.0)
		datos["nivel_clic"] = cfg.get_value("progreso", "nivel_clic", 1)
		datos["qps"] = cfg.get_value("progreso", "queso_por_segundo", 0.0)
		datos["anejos"] = cfg.get_value("progreso", "quesos_anejos", 0)
		datos["clics"] = cfg.get_value("estadisticas", "clics_totales", 0)
		datos["historicos"] = cfg.get_value("estadisticas", "quesos_historicos", 0.0)
		datos["tiempo"] = cfg.get_value("estadisticas", "tiempo_jugado", 0.0)
		
		var guardados: Dictionary = cfg.get_value("logros", "estado", {})
		for k in guardados:
			if datos["logros"].has(k):
				datos["logros"][k]["desbloqueado"] = guardados[k]
	
	return datos

func _actualizar_textos() -> void:
	var datos: Dictionary = _leer_datos_guardados()
	var total: int = datos["logros"].size()
	var desb: int = 0
	for k in datos["logros"]:
		if datos["logros"][k]["desbloqueado"]:
			desb += 1
	
	btn_logros.text = "%s (%d/%d)" % [tr("LOGROS"), desb, total]
	btn_stats.text = tr("ESTADÍSTICAS")

func _construir_modal() -> void:
	panel_modal = PanelContainer.new()
	panel_modal.visible = false
	panel_modal.custom_minimum_size = Vector2(460, 400)
	panel_modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	capa_ui.add_child(panel_modal)
	
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 16)
	margen.add_theme_constant_override("margin_right", 16)
	margen.add_theme_constant_override("margin_top", 14)
	margen.add_theme_constant_override("margin_bottom", 14)
	panel_modal.add_child(margen)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margen.add_child(vbox)
	
	label_modal_titulo = Label.new()
	label_modal_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_modal_titulo.add_theme_font_override("font", FUENTE_LILITA)
	label_modal_titulo.add_theme_font_size_override("font_size", 26)
	vbox.add_child(label_modal_titulo)
	
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(420, 280)
	vbox.add_child(scroll)
	
	lista_modal = VBoxContainer.new()
	lista_modal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_modal.add_theme_constant_override("separation", 6)
	scroll.add_child(lista_modal)
	
	var btn_cerrar := Button.new()
	btn_cerrar.custom_minimum_size = Vector2(0, 40)
	btn_cerrar.text = tr("Cerrar")
	btn_cerrar.add_theme_font_override("font", FUENTE_LILITA)
	btn_cerrar.pressed.connect(func() -> void: panel_modal.hide())
	vbox.add_child(btn_cerrar)

func _abrir_modal_logros() -> void:
	for h in lista_modal.get_children():
		h.queue_free()
	
	var datos: Dictionary = _leer_datos_guardados()
	label_modal_titulo.text = tr("LOGROS")
	
	for k in datos["logros"]:
		var info: Dictionary = datos["logros"][k]
		var lbl := Label.new()
		var ok: bool = info["desbloqueado"]
		lbl.text = "%s %s" % ["[✔]" if ok else "[🔒]", tr(info["nombre"])]
		lbl.add_theme_font_override("font", FUENTE_LILITA)
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.45) if ok else Color(0.8, 0.8, 0.8))
		lista_modal.add_child(lbl)
	
	panel_modal.show()

func _abrir_modal_estadisticas() -> void:
	for h in lista_modal.get_children():
		h.queue_free()
	
	var datos: Dictionary = _leer_datos_guardados()
	label_modal_titulo.text = tr("ESTADÍSTICAS")
	
	var lineas: Array[String] = [
		"Quesos Actuales: %s" % SCRIPT_EXTRAS.formatear_numero(datos["quesos"]),
		"Quesos Históricos: %s" % SCRIPT_EXTRAS.formatear_numero(datos["historicos"]),
		"Producción Base: %s Q/s" % SCRIPT_EXTRAS.formatear_numero(datos["qps"]),
		"Clics Totales: %d" % datos["clics"],
		"Nivel Dedo Maestro: Nv.%d" % datos["nivel_clic"],
		"Quesos Añejos (Prestigio): %d (+%d%%)" % [datos["anejos"], datos["anejos"] * 10],
		"Tiempo Jugado: %d min %d s" % [int(datos["tiempo"] / 60.0), int(datos["tiempo"]) % 60]
	]
	for texto in lineas:
		var lbl := Label.new()
		lbl.text = texto
		lbl.add_theme_font_override("font", FUENTE_LILITA)
		lbl.add_theme_font_size_override("font_size", 18)
		lista_modal.add_child(lbl)
	
	panel_modal.show()
