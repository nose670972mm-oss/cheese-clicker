extends CanvasLayer

const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")

var panel_divisas: PanelContainer
var lbl_divisas: Label
var monedas_actuales: int = 0
var gemas_actuales: int = 0

func _ready() -> void:
	layer = 35
	_construir_hud()
	_cargar_divisas()
	get_tree().tree_changed.connect(_actualizar_visibilidad)
	call_deferred("_actualizar_visibilidad")

func _construir_hud() -> void:
	panel_divisas = PanelContainer.new()
	panel_divisas.anchor_left = 1.0
	panel_divisas.anchor_right = 1.0
	panel_divisas.anchor_top = 1.0
	panel_divisas.anchor_bottom = 1.0
	panel_divisas.offset_left = -275.0
	panel_divisas.offset_right = -16.0
	panel_divisas.offset_top = -56.0
	panel_divisas.offset_bottom = -12.0
	panel_divisas.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.08, 0.02, 0.85)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(1.0, 0.82, 0.20, 0.90)
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	panel_divisas.add_theme_stylebox_override("panel", sb)
	add_child(panel_divisas)

	lbl_divisas = Label.new()
	lbl_divisas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_divisas.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_divisas.add_theme_font_override("font", FUENTE_LILITA)
	lbl_divisas.add_theme_font_size_override("font_size", 18)
	lbl_divisas.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
	panel_divisas.add_child(lbl_divisas)

func _cargar_divisas() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		monedas_actuales = int(cfg.get_value("minijuegos", "monedas_queso", 0))
		gemas_actuales = int(cfg.get_value("minijuegos", "diamantes_queso", 0))
	if lbl_divisas != null:
		lbl_divisas.text = "🪙 %d   |   💎 %d" % [monedas_actuales, gemas_actuales]

func _process(_delta: float) -> void:
	if panel_divisas != null and panel_divisas.visible:
		_cargar_divisas()

func _actualizar_visibilidad() -> void:
	if not is_inside_tree() or get_tree().current_scene == null or panel_divisas == null:
		return
	var ruta: String = get_tree().current_scene.scene_file_path.to_lower()
	panel_divisas.visible = ("menuprincipal.tscn" in ruta or "main.tscn" in ruta or "minijuegos.tscn" in ruta or "tienda_skins.tscn" in ruta)
	if panel_divisas.visible:
		_cargar_divisas()
