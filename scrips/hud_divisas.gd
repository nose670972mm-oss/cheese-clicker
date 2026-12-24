extends CanvasLayer

const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")

var lbl_divisas: Label = null
var monedas: int = 0
var diamantes: int = 0
var timer_sync: float = 0.0

func _ready() -> void:
	layer = 50

	var panel: PanelContainer = PanelContainer.new()
	panel.position = Vector2(18.0, 16.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.09, 0.01, 0.82)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.98, 0.78, 0.18, 1.0)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var margen: MarginContainer = MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 14)
	margen.add_theme_constant_override("margin_right", 14)
	margen.add_theme_constant_override("margin_top", 6)
	margen.add_theme_constant_override("margin_bottom", 6)
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margen)

	lbl_divisas = Label.new()
	lbl_divisas.add_theme_font_override("font", FUENTE_LILITA)
	lbl_divisas.add_theme_font_size_override("font_size", 18)
	lbl_divisas.add_theme_color_override("font_color", Color(1.0, 0.93, 0.45))
	lbl_divisas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margen.add_child(lbl_divisas)

	recargar_desde_disco()

func _process(delta: float) -> void:
	timer_sync += delta
	if timer_sync >= 0.4:
		timer_sync = 0.0
		recargar_desde_disco()

func recargar_desde_disco() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		monedas = int(cfg.get_value("minijuegos", "monedas_queso", 0))
		diamantes = int(cfg.get_value("minijuegos", "diamantes_queso", 0))
	else:
		monedas = 0
		diamantes = 0

	if lbl_divisas != null:
		lbl_divisas.text = "Monedas: %d    |    Gemas: %d" % [monedas, diamantes]

func aplicar_skin_a_material(mat: ShaderMaterial) -> void:
	if mat == null:
		return
	var cfg: ConfigFile = ConfigFile.new()
	var color_eq: Color = Color(1.0, 1.0, 1.0, 1.0)
	var skin_eq: int = 0
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		var val_color: Variant = cfg.get_value("cosmeticos", "color_equipado", color_eq)
		if val_color is Color:
			color_eq = val_color as Color
		skin_eq = int(cfg.get_value("cosmeticos", "skin_equipada", 0))
	mat.set_shader_parameter("tinte_color", color_eq)
	mat.set_shader_parameter("tipo_skin", skin_eq)
