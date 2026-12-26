extends CanvasLayer

const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")

var contenedor_ui: Control
var panel_sonic: Control
var panel_pacman: Control
var panel_catch: Control

# Estados táctiles consultables desde cualquier minijuego
var dir_tactil: Vector2 = Vector2.ZERO
var sonic_saltar: bool = false
var sonic_rodar: bool = false
var sonic_turbo: bool = false
var sonic_frenar: bool = false
var catch_izq: bool = false
var catch_der: bool = false
var catch_drag_x: float = -1.0

var inicio_swipe: Vector2 = Vector2.ZERO
var haciendo_swipe: bool = false

func _ready() -> void:
	layer = 60
	_construir_controles()
	get_tree().tree_changed.connect(_actualizar_por_escena)
	call_deferred("_actualizar_por_escena")

func _crear_boton_tactil(texto: String, pos: Vector2, tam: Vector2, color_base: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = texto
	btn.position = pos
	btn.size = tam
	btn.custom_minimum_size = tam
	btn.focus_mode = Control.FOCUS_NONE
	
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(color_base.r, color_base.g, color_base.b, 0.38)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(1.0, 0.92, 0.45, 0.72)
	sb.corner_radius_top_left = 18
	sb.corner_radius_top_right = 18
	sb.corner_radius_bottom_left = 18
	sb.corner_radius_bottom_right = 18
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	
	var sb_press: StyleBoxFlat = sb.duplicate() as StyleBoxFlat
	sb_press.bg_color = Color(color_base.r, color_base.g, color_base.b, 0.72)
	btn.add_theme_stylebox_override("pressed", sb_press)
	
	btn.add_theme_font_override("font", FUENTE_LILITA)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90, 0.92))
	return btn

func _construir_controles() -> void:
	contenedor_ui = Control.new()
	contenedor_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenedor_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(contenedor_ui)

	# --- CONTROLES TÁCTILES SONIC ---
	panel_sonic = Control.new()
	panel_sonic.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_sonic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_sonic.visible = false
	contenedor_ui.add_child(panel_sonic)

	var b_freno: Button = _crear_boton_tactil("◄ FRENO", Vector2(24.0, 0.0), Vector2(115.0, 72.0), Color(0.2, 0.5, 0.9))
	b_freno.anchor_top = 1.0
	b_freno.anchor_bottom = 1.0
	b_freno.offset_top = -96.0
	b_freno.offset_bottom = -24.0
	b_freno.button_down.connect(func() -> void: sonic_frenar = true)
	b_freno.button_up.connect(func() -> void: sonic_frenar = false)
	panel_sonic.add_child(b_freno)

	var b_turbo: Button = _crear_boton_tactil("TURBO ►", Vector2(152.0, 0.0), Vector2(115.0, 72.0), Color(1.0, 0.65, 0.1))
	b_turbo.anchor_top = 1.0
	b_turbo.anchor_bottom = 1.0
	b_turbo.offset_top = -96.0
	b_turbo.offset_bottom = -24.0
	b_turbo.button_down.connect(func() -> void: sonic_turbo = true)
	b_turbo.button_up.connect(func() -> void: sonic_turbo = false)
	panel_sonic.add_child(b_turbo)

	var b_rodar: Button = _crear_boton_tactil("▼ RODAR", Vector2(0.0, 0.0), Vector2(115.0, 72.0), Color(0.95, 0.35, 0.15))
	b_rodar.anchor_left = 1.0
	b_rodar.anchor_right = 1.0
	b_rodar.anchor_top = 1.0
	b_rodar.anchor_bottom = 1.0
	b_rodar.offset_left = -268.0
	b_rodar.offset_right = -153.0
	b_rodar.offset_top = -96.0
	b_rodar.offset_bottom = -24.0
	b_rodar.button_down.connect(func() -> void: sonic_rodar = true)
	b_rodar.button_up.connect(func() -> void: sonic_rodar = false)
	panel_sonic.add_child(b_rodar)

	var b_saltar: Button = _crear_boton_tactil("▲ SALTAR", Vector2(0.0, 0.0), Vector2(120.0, 82.0), Color(0.25, 0.88, 0.35))
	b_saltar.anchor_left = 1.0
	b_saltar.anchor_right = 1.0
	b_saltar.anchor_top = 1.0
	b_saltar.anchor_bottom = 1.0
	b_saltar.offset_left = -140.0
	b_saltar.offset_right = -20.0
	b_saltar.offset_top = -102.0
	b_saltar.offset_bottom = -20.0
	b_saltar.button_down.connect(func() -> void: sonic_saltar = true)
	b_saltar.button_up.connect(func() -> void: sonic_saltar = false)
	panel_sonic.add_child(b_saltar)

	# --- CONTROLES TÁCTILES PAC-MAN (Cruceta D-Pad + Swipe) ---
	panel_pacman = Control.new()
	panel_pacman.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_pacman.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_pacman.visible = false
	contenedor_ui.add_child(panel_pacman)

	var dpad_base: Control = Control.new()
	dpad_base.anchor_top = 1.0
	dpad_base.anchor_bottom = 1.0
	dpad_base.offset_left = 20.0
	dpad_base.offset_top = -210.0
	dpad_base.offset_right = 210.0
	dpad_base.offset_bottom = -20.0
	dpad_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_pacman.add_child(dpad_base)

	var btn_up: Button = _crear_boton_tactil("▲", Vector2(62.0, 0.0), Vector2(60.0, 60.0), Color(1.0, 0.8, 0.15))
	btn_up.button_down.connect(func() -> void: dir_tactil = Vector2.UP)
	dpad_base.add_child(btn_up)

	var btn_down: Button = _crear_boton_tactil("▼", Vector2(62.0, 124.0), Vector2(60.0, 60.0), Color(1.0, 0.8, 0.15))
	btn_down.button_down.connect(func() -> void: dir_tactil = Vector2.DOWN)
	dpad_base.add_child(btn_down)

	var btn_left: Button = _crear_boton_tactil("◄", Vector2(0.0, 62.0), Vector2(60.0, 60.0), Color(1.0, 0.8, 0.15))
	btn_left.button_down.connect(func() -> void: dir_tactil = Vector2.LEFT)
	dpad_base.add_child(btn_left)

	var btn_right: Button = _crear_boton_tactil("►", Vector2(124.0, 62.0), Vector2(60.0, 60.0), Color(1.0, 0.8, 0.15))
	btn_right.button_down.connect(func() -> void: dir_tactil = Vector2.RIGHT)
	dpad_base.add_child(btn_right)

	# --- CONTROLES TÁCTILES ATRAPAR QUESOS ---
	panel_catch = Control.new()
	panel_catch.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_catch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_catch.visible = false
	contenedor_ui.add_child(panel_catch)

	var c_izq: Button = _crear_boton_tactil("◄ MOVER", Vector2(24.0, 0.0), Vector2(130.0, 74.0), Color(1.0, 0.78, 0.15))
	c_izq.anchor_top = 1.0
	c_izq.anchor_bottom = 1.0
	c_izq.offset_top = -96.0
	c_izq.offset_bottom = -22.0
	c_izq.button_down.connect(func() -> void: catch_izq = true)
	c_izq.button_up.connect(func() -> void: catch_izq = false)
	panel_catch.add_child(c_izq)

	var c_der: Button = _crear_boton_tactil("MOVER ►", Vector2(0.0, 0.0), Vector2(130.0, 74.0), Color(1.0, 0.78, 0.15))
	c_der.anchor_left = 1.0
	c_der.anchor_right = 1.0
	c_der.anchor_top = 1.0
	c_der.anchor_bottom = 1.0
	c_der.offset_left = -154.0
	c_der.offset_right = -24.0
	c_der.offset_top = -96.0
	c_der.offset_bottom = -22.0
	c_der.button_down.connect(func() -> void: catch_der = true)
	c_der.button_up.connect(func() -> void: catch_der = false)
	panel_catch.add_child(c_der)

func _actualizar_por_escena() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var ruta: String = get_tree().current_scene.scene_file_path.to_lower()
	panel_sonic.visible = ("sonic" in ruta)
	panel_pacman.visible = ("pacman" in ruta)
	panel_catch.visible = ("atrapar_quesos" in ruta)
	
	dir_tactil = Vector2.ZERO
	sonic_saltar = false
	sonic_rodar = false
	sonic_turbo = false
	sonic_frenar = false
	catch_izq = false
	catch_der = false
	catch_drag_x = -1.0

func _input(event: InputEvent) -> void:
	# Soporte de deslizamiento (Swipe) para Pac-Man y arrastre directo para Atrapar Quesos
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			inicio_swipe = st.position
			haciendo_swipe = true
			if panel_catch.visible:
				catch_drag_x = st.position.x
		else:
			haciendo_swipe = false
			catch_drag_x = -1.0
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if panel_catch.visible:
			catch_drag_x = sd.position.x
		elif panel_pacman.visible and haciendo_swipe:
			var delta_sw: Vector2 = sd.position - inicio_swipe
			if delta_sw.length() > 28.0:
				if absf(delta_sw.x) > absf(delta_sw.y):
					dir_tactil = Vector2.RIGHT if delta_sw.x > 0.0 else Vector2.LEFT
				else:
					dir_tactil = Vector2.DOWN if delta_sw.y > 0.0 else Vector2.UP
				inicio_swipe = sd.position
