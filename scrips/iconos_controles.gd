extends Node

const TEX_KEYBOARD: Texture2D = preload("res://texturas/gdb-gamepad-2(all)/gdb-keyboard-2.png")
const TEX_PS: Texture2D = preload("res://texturas/gdb-gamepad-2(all)/gdb-playstation-2.png")
const TEX_SWITCH: Texture2D = preload("res://texturas/gdb-gamepad-2(all)/gdb-switch-2.png")
const TEX_XBOX: Texture2D = preload("res://texturas/gdb-gamepad-2(all)/gdb-xbox-2.png")

enum TipoDispositivo { TECLADO, PLAYSTATION, XBOX, SWITCH }
var dispositivo_actual: TipoDispositivo = TipoDispositivo.TECLADO

var capa_guia: CanvasLayer
var panel_guia: PanelContainer
var iconos_guia: Array[TextureRect] = []
var textos_guia: Array[Label] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_detectar_mando_conectado()
	Input.joy_connection_changed.connect(func(_id: int, _con: bool) -> void:
		_detectar_mando_conectado()
		_actualizar_guia_hud()
	)
	_construir_barra_guia()
	get_tree().tree_changed.connect(_verificar_escena_guia)
	call_deferred("_verificar_escena_guia")

func _detectar_mando_conectado() -> void:
	var mandos: Array[int] = Input.get_connected_joypads()
	if mandos.is_empty():
		dispositivo_actual = TipoDispositivo.TECLADO
		return
	var nombre: String = Input.get_joy_name(mandos[0]).to_lower()
	if "ps4" in nombre or "ps5" in nombre or "dualshock" in nombre or "dualsense" in nombre or "sony" in nombre or "playstation" in nombre:
		dispositivo_actual = TipoDispositivo.PLAYSTATION
	elif "switch" in nombre or "nintendo" in nombre or "joy-con" in nombre or "pro controller" in nombre:
		dispositivo_actual = TipoDispositivo.SWITCH
	else:
		dispositivo_actual = TipoDispositivo.XBOX

func _input(event: InputEvent) -> void:
	var previo: TipoDispositivo = dispositivo_actual
	if event is InputEventKey or event is InputEventMouseButton:
		dispositivo_actual = TipoDispositivo.TECLADO
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if dispositivo_actual == TipoDispositivo.TECLADO:
			_detectar_mando_conectado()
			if dispositivo_actual == TipoDispositivo.TECLADO:
				dispositivo_actual = TipoDispositivo.XBOX
	if previo != dispositivo_actual:
		_actualizar_guia_hud()

func obtener_icono_accion(accion: String) -> AtlasTexture:
	# Recorta con precisión el sprite pixel-art de 16x16 desde las hojas gdb-*-2.png
	var atlas := AtlasTexture.new()
	atlas.filter_clip = true
	
	match dispositivo_actual:
		TipoDispositivo.PLAYSTATION:
			atlas.atlas = TEX_PS
			match accion:
				"confirmar": atlas.region = Rect2(16, 64, 16, 16) # Cruz (X)
				"cancelar":  atlas.region = Rect2(16, 48, 16, 16) # Círculo (O)
				"accion2":   atlas.region = Rect2(16, 80, 16, 16) # Cuadrado
				"accion3":   atlas.region = Rect2(16, 32, 16, 16) # Triángulo
				"l1":        atlas.region = Rect2(336, 96, 16, 16)
				"r1":        atlas.region = Rect2(336, 112, 16, 16)
				_:           atlas.region = Rect2(16, 64, 16, 16)
		TipoDispositivo.SWITCH:
			atlas.atlas = TEX_SWITCH
			match accion:
				"confirmar": atlas.region = Rect2(16, 48, 16, 16) # A
				"cancelar":  atlas.region = Rect2(16, 32, 16, 16) # B
				"accion2":   atlas.region = Rect2(16, 64, 16, 16) # Y
				"accion3":   atlas.region = Rect2(16, 80, 16, 16) # X
				"l1":        atlas.region = Rect2(320, 64, 16, 16)
				"r1":        atlas.region = Rect2(320, 80, 16, 16)
				_:           atlas.region = Rect2(16, 48, 16, 16)
		TipoDispositivo.XBOX:
			atlas.atlas = TEX_XBOX
			match accion:
				"confirmar": atlas.region = Rect2(16, 32, 16, 16) # A
				"cancelar":  atlas.region = Rect2(16, 48, 16, 16) # B
				"accion2":   atlas.region = Rect2(16, 64, 16, 16) # X
				"accion3":   atlas.region = Rect2(16, 80, 16, 16) # Y
				"l1":        atlas.region = Rect2(352, 64, 16, 16)
				"r1":        atlas.region = Rect2(352, 80, 16, 16)
				_:           atlas.region = Rect2(16, 32, 16, 16)
		_:
			atlas.atlas = TEX_KEYBOARD
			match accion:
				"confirmar": atlas.region = Rect2(112, 112, 48, 16) # Barra Espaciadora
				"cancelar":  atlas.region = Rect2(32, 16, 16, 16)   # ESC
				"accion2":   atlas.region = Rect2(64, 64, 16, 16)   # S
				"accion3":   atlas.region = Rect2(64, 48, 16, 16)   # W
				"l1":        atlas.region = Rect2(48, 64, 16, 16)   # A
				"r1":        atlas.region = Rect2(80, 64, 16, 16)   # D
				_:           atlas.region = Rect2(432, 16, 16, 16)  # Clic Ratón
	return atlas

func _construir_barra_guia() -> void:
	capa_guia = CanvasLayer.new()
	capa_guia.layer = 20
	add_child(capa_guia)

	panel_guia = PanelContainer.new()
	panel_guia.anchor_top = 1.0
	panel_guia.anchor_bottom = 1.0
	panel_guia.offset_left = 14.0
	panel_guia.offset_top = -48.0
	panel_guia.offset_right = 430.0
	panel_guia.offset_bottom = -10.0
	panel_guia.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.06, 0.02, 0.72)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.98, 0.78, 0.20, 0.75)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	panel_guia.add_theme_stylebox_override("panel", sb)
	capa_guia.add_child(panel_guia)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel_guia.add_child(hbox)

	var etiquetas: Array[String] = ["Clic Queso", "Minijuegos", "Pausa"]
	for texto in etiquetas:
		var tr_ico := TextureRect.new()
		tr_ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr_ico.custom_minimum_size = Vector2(24, 24)
		tr_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hbox.add_child(tr_ico)
		iconos_guia.append(tr_ico)

		var lbl := Label.new()
		lbl.text = texto
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
		hbox.add_child(lbl)
		textos_guia.append(lbl)

	_actualizar_guia_hud()

func _actualizar_guia_hud() -> void:
	if iconos_guia.size() < 3:
		return
	iconos_guia[0].texture = obtener_icono_accion("confirmar")
	iconos_guia[1].texture = obtener_icono_accion("accion3")
	iconos_guia[2].texture = obtener_icono_accion("cancelar")

func _verificar_escena_guia() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var ruta: String = get_tree().current_scene.scene_file_path
	panel_guia.visible = (ruta == "res://esenas/main.tscn")
	_actualizar_guia_hud()
