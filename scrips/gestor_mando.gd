extends Node

var vibracion_activa: bool = true
var cooldown_nav: float = 0.0
var ultimo_mando_activo: int = -1

var vector_direccion: Vector2 = Vector2.ZERO
var boton_principal_presionado: bool = false
var boton_secundario_presionado: bool = false
var boton_l_presionado: bool = false
var boton_r_presionado: bool = false

var capa_selector: CanvasLayer
var marco_selector: Panel
var mostrar_selector: bool = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cargar_ajustes_mando()
	_asegurar_mapeo_ui_mando()
	_crear_marco_selector()

	var mandos: Array[int] = Input.get_connected_joypads()
	if not mandos.is_empty():
		ultimo_mando_activo = mandos[0]

	Input.joy_connection_changed.connect(func(id: int, conectado: bool) -> void:
		if conectado:
			ultimo_mando_activo = id
			mostrar_selector = true
		elif id == ultimo_mando_activo:
			var restantes: Array[int] = Input.get_connected_joypads()
			ultimo_mando_activo = restantes[0] if not restantes.is_empty() else -1
	)

func _crear_marco_selector() -> void:
	capa_selector = CanvasLayer.new()
	capa_selector.layer = 125
	add_child(capa_selector)

	marco_selector = Panel.new()
	marco_selector.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco_selector.visible = false

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.92, 0.25, 0.16)
	sb.border_width_left = 5
	sb.border_width_top = 5
	sb.border_width_right = 5
	sb.border_width_bottom = 5
	sb.border_color = Color(1.0, 0.95, 0.25, 1.0)
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	sb.shadow_color = Color(1.0, 0.78, 0.05, 0.85)
	sb.shadow_size = 12
	marco_selector.add_theme_stylebox_override("panel", sb)
	capa_selector.add_child(marco_selector)

func _cargar_ajustes_mando() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		vibracion_activa = bool(cfg.get_value("ajustes", "vibracion_mando", true))

func set_vibracion_activa(estado: bool) -> void:
	vibracion_activa = estado

func vibrar_suave(fuerte: float = 0.3, debil: float = 0.2, duracion: float = 0.1) -> void:
	if not vibracion_activa:
		return
	for id: int in Input.get_connected_joypads():
		Input.start_joy_vibration(id, debil, fuerte, duracion)

func _asegurar_mapeo_ui_mando() -> void:
	for dir_act: String in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		if InputMap.has_action(dir_act):
			InputMap.action_erase_events(dir_act)

	var mapas: Dictionary = {
		"ui_accept": [JOY_BUTTON_A],
		"ui_cancel": [JOY_BUTTON_B]
	}
	for accion_var: Variant in mapas.keys():
		var accion: String = str(accion_var)
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)
		var existentes: Array[int] = []
		for ev: InputEvent in InputMap.action_get_events(accion):
			if ev is InputEventJoypadButton:
				existentes.append((ev as InputEventJoypadButton).button_index)
		var lista_btns: Array = mapas[accion] as Array
		for btn_var: Variant in lista_btns:
			var btn_idx: int = int(btn_var)
			if not (btn_idx in existentes):
				var ev_btn: InputEventJoypadButton = InputEventJoypadButton.new()
				ev_btn.button_index = btn_idx as JoyButton
				ev_btn.device = -1
				InputMap.action_add_event(accion, ev_btn)

func _obtener_controles_navegables() -> Array[Control]:
	var resultado: Array[Control] = []
	var gp: Node = get_node_or_null("/root/GestorPausa")
	var esta_pausado: bool = get_tree().paused and gp != null
	var raiz: Node = gp if esta_pausado else get_tree().current_scene
	if raiz == null:
		return resultado

	var candidatos: Array[Node] = raiz.find_children("*", "Control", true, false)
	for c: Node in candidatos:
		var ctrl: Control = c as Control
		if ctrl == null or not ctrl.is_visible_in_tree():
			continue
		if ctrl.size.x < 10.0 or ctrl.size.y < 10.0:
			continue
		# El queso nunca entra en la selección del HUD
		if "queso" in ctrl.name.to_lower() and ctrl is TextureButton:
			ctrl.focus_mode = Control.FOCUS_NONE
			continue
		if ctrl.get_parent() != null and ctrl.get_parent().get_parent() != null and ctrl.get_parent().get_parent().name == "ControlesMoviles":
			continue
		if ctrl is BaseButton:
			if (ctrl as BaseButton).disabled:
				continue
			ctrl.focus_mode = Control.FOCUS_ALL
			resultado.append(ctrl)
		elif ctrl is Slider or ctrl is CheckBox or ctrl is CheckButton:
			ctrl.focus_mode = Control.FOCUS_ALL
			resultado.append(ctrl)

	resultado.sort_custom(func(a: Control, b: Control) -> bool:
		var ra: Vector2 = a.get_global_rect().position
		var rb: Vector2 = b.get_global_rect().position
		if absf(ra.y - rb.y) > 22.0:
			return ra.y < rb.y
		return ra.x < rb.x
	)
	return resultado

func _mover_foco_uno_a_uno(dir: Vector2) -> void:
	if cooldown_nav > 0.0:
		return
	cooldown_nav = 0.14
	mostrar_selector = true

	var lista: Array[Control] = _obtener_controles_navegables()
	if lista.is_empty():
		return

	var actual: Control = get_viewport().gui_get_focus_owner()
	if actual == null or not (actual in lista):
		lista[0].grab_focus()
		vibrar_suave(0.12, 0.08, 0.04)
		return

	if actual is Slider and absf(dir.x) > 0.5:
		var sl: Slider = actual as Slider
		var paso: float = maxf(sl.step, (sl.max_value - sl.min_value) * 0.05)
		sl.value = clampf(sl.value + (paso if dir.x > 0.0 else -paso), sl.min_value, sl.max_value)
		vibrar_suave(0.10, 0.06, 0.03)
		return

	var idx_actual: int = lista.find(actual)
	var siguiente_idx: int = idx_actual

	if dir == Vector2.DOWN or dir == Vector2.RIGHT:
		siguiente_idx = (idx_actual + 1) % lista.size()
	elif dir == Vector2.UP or dir == Vector2.LEFT:
		siguiente_idx = (idx_actual - 1 + lista.size()) % lista.size()

	lista[siguiente_idx].grab_focus()
	vibrar_suave(0.12, 0.08, 0.04)

func _actualizar_marco_visual() -> void:
	if marco_selector == null:
		return
	var enfocado: Control = get_viewport().gui_get_focus_owner()
	if not mostrar_selector or enfocado == null or not is_instance_valid(enfocado) or not enfocado.is_visible_in_tree():
		marco_selector.visible = false
		return

	var r: Rect2 = enfocado.get_global_rect()
	var pulso: float = 4.0 + sin(float(Time.get_ticks_msec()) * 0.012) * 2.5
	marco_selector.visible = true
	marco_selector.position = r.position - Vector2(pulso, pulso)
	marco_selector.size = r.size + Vector2(pulso * 2.0, pulso * 2.0)

func _golpear_queso_principal(escena: Node) -> void:
	var queso_nodo: Node = escena.find_child("QuesoCentral", true, false)
	if queso_nodo == null:
		for n: Node in escena.find_children("*", "TextureButton", true, false):
			if "queso" in n.name.to_lower():
				queso_nodo = n
				break
	if queso_nodo != null and queso_nodo.has_signal("pressed"):
		queso_nodo.emit_signal("pressed")
		vibrar_suave(0.28, 0.16, 0.06)
	elif escena.has_method("_on_queso_clicked"):
		escena.call("_on_queso_clicked")
		vibrar_suave(0.28, 0.16, 0.06)

func _comprar_o_activar_seleccionado() -> void:
	var enfocado: Control = get_viewport().gui_get_focus_owner()
	if enfocado != null and is_instance_valid(enfocado) and enfocado is BaseButton:
		var btn: BaseButton = enfocado as BaseButton
		if not btn.disabled:
			btn.emit_signal("pressed")
			vibrar_suave(0.32, 0.20, 0.08)

func _actualizar_estado_universal() -> void:
	vector_direccion = Vector2.ZERO
	boton_principal_presionado = false
	boton_secundario_presionado = false
	boton_l_presionado = false
	boton_r_presionado = false

	var mandos: Array[int] = Input.get_connected_joypads()
	if mandos.is_empty():
		return

	for id: int in mandos:
		if Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_UP):
			vector_direccion.y -= 1.0
		if Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_DOWN):
			vector_direccion.y += 1.0
		if Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_LEFT):
			vector_direccion.x -= 1.0
		if Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_RIGHT):
			vector_direccion.x += 1.0

		var lx: float = Input.get_joy_axis(id, JOY_AXIS_LEFT_X)
		var ly: float = Input.get_joy_axis(id, JOY_AXIS_LEFT_Y)
		var rx: float = Input.get_joy_axis(id, JOY_AXIS_RIGHT_X)
		var ry: float = Input.get_joy_axis(id, JOY_AXIS_RIGHT_Y)

		if absf(lx) > 0.28:
			vector_direccion.x += lx
		if absf(ly) > 0.28:
			vector_direccion.y += ly
		if absf(rx) > 0.35:
			vector_direccion.x += rx
		if absf(ry) > 0.35:
			vector_direccion.y += ry

		if Input.is_joy_button_pressed(id, 0 as JoyButton):
			boton_principal_presionado = true
		if Input.is_joy_button_pressed(id, 2 as JoyButton) or Input.is_joy_button_pressed(id, 3 as JoyButton):
			boton_secundario_presionado = true
		if Input.is_joy_button_pressed(id, 4 as JoyButton) or Input.is_joy_button_pressed(id, 6 as JoyButton) or Input.get_joy_axis(id, JOY_AXIS_TRIGGER_LEFT) > 0.35:
			boton_l_presionado = true
		if Input.is_joy_button_pressed(id, 5 as JoyButton) or Input.is_joy_button_pressed(id, 7 as JoyButton) or Input.get_joy_axis(id, JOY_AXIS_TRIGGER_RIGHT) > 0.35:
			boton_r_presionado = true

	vector_direccion = vector_direccion.limit_length(1.0)

func _process(delta: float) -> void:
	_actualizar_estado_universal()
	_actualizar_marco_visual()

	if cooldown_nav > 0.0:
		cooldown_nav = maxf(cooldown_nav - delta, 0.0)
		return

	var escena: Node = get_tree().current_scene
	var ruta: String = escena.scene_file_path.to_lower() if escena != null else ""
	var es_minijuego_accion: bool = ("pacman" in ruta or "sonic" in ruta or "atrapar_quesos" in ruta or "flappy" in ruta or "torre_quesos" in ruta) and not get_tree().paused

	if not es_minijuego_accion and (absf(vector_direccion.x) > 0.50 or absf(vector_direccion.y) > 0.50):
		var dir: Vector2 = Vector2.ZERO
		if absf(vector_direccion.x) > absf(vector_direccion.y):
			dir = Vector2.RIGHT if vector_direccion.x > 0.0 else Vector2.LEFT
		else:
			dir = Vector2.DOWN if vector_direccion.y > 0.0 else Vector2.UP
		_mover_foco_uno_a_uno(dir)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mostrar_selector = false
		return

	var escena: Node = get_tree().current_scene
	var ruta: String = escena.scene_file_path.to_lower() if escena != null else ""
	var en_minijuego_accion: bool = ("pacman" in ruta or "sonic" in ruta or "atrapar_quesos" in ruta) and not get_tree().paused

	# Teclado: Flechas navegan el HUD, "B" golpea directo el Queso, "Enter" compra lo seleccionado
	if event is InputEventKey:
		var ek: InputEventKey = event as InputEventKey
		if ek.pressed and not ek.echo:
			if (ek.keycode == KEY_UP or ek.keycode == KEY_DOWN or ek.keycode == KEY_LEFT or ek.keycode == KEY_RIGHT) and not en_minijuego_accion:
				var dir_k: Vector2 = Vector2.ZERO
				if ek.keycode == KEY_UP:
					dir_k = Vector2.UP
				elif ek.keycode == KEY_DOWN:
					dir_k = Vector2.DOWN
				elif ek.keycode == KEY_LEFT:
					dir_k = Vector2.LEFT
				elif ek.keycode == KEY_RIGHT:
					dir_k = Vector2.RIGHT
				_mover_foco_uno_a_uno(dir_k)
				get_viewport().set_input_as_handled()
				return
			elif "main.tscn" in ruta and not get_tree().paused:
				if ek.keycode == KEY_B:
					_golpear_queso_principal(escena)
					get_viewport().set_input_as_handled()
					return
				elif ek.keycode == KEY_ENTER or ek.keycode == KEY_KP_ENTER:
					_comprar_o_activar_seleccionado()
					get_viewport().set_input_as_handled()
					return

	# Mando (PS, Xbox, Switch y genéricos USB)
	if event is InputEventJoypadMotion:
		var jm: InputEventJoypadMotion = event as InputEventJoypadMotion
		if absf(jm.axis_value) > 0.35:
			ultimo_mando_activo = jm.device
			mostrar_selector = true
		return

	if not (event is InputEventJoypadButton):
		return
	var jb: InputEventJoypadButton = event as InputEventJoypadButton
	if not jb.pressed:
		return

	ultimo_mando_activo = jb.device
	mostrar_selector = true

	if escena == null:
		return

	# Botones Start / Options (8, 9, 10) abren o cierran Pausa
	if jb.button_index in [8, 9, 10]:
		var gp: Node = get_node_or_null("/root/GestorPausa")
		if gp != null and gp.has_method("alternar_pausa"):
			gp.call("alternar_pausa")
		get_viewport().set_input_as_handled()
		return

	# Si el Menú de Pausa está abierto, B / Círculo (1) cierra la pausa
	if get_tree().paused:
		if jb.button_index == 1:
			var gp2: Node = get_node_or_null("/root/GestorPausa")
			if gp2 != null and gp2.has_method("alternar_pausa"):
				gp2.call("alternar_pausa")
			get_viewport().set_input_as_handled()
		return

	# En el juego principal (main.tscn):
	# - Botón B / Círculo (1) -> Clic directo en el Queso (sin seleccionarlo)
	# - Botón A / Cruz (0) -> Comprar o activar el botón seleccionado en el HUD
	# - Botón Y / Triángulo (3) -> Abrir Minijuegos
	if "main.tscn" in ruta:
		if jb.button_index == 1 or jb.button_index == JOY_BUTTON_B:
			_golpear_queso_principal(escena)
			get_viewport().set_input_as_handled()
		elif jb.button_index == 0 or jb.button_index == JOY_BUTTON_A:
			_comprar_o_activar_seleccionado()
			get_viewport().set_input_as_handled()
		elif jb.button_index == 3 or jb.button_index == JOY_BUTTON_Y:
			get_tree().change_scene_to_file("res://esenas/minijuegos.tscn")
	elif ("minijuegos.tscn" in ruta or "logros.tscn" in ruta or "estadisticas.tscn" in ruta or "noticias.tscn" in ruta or "tienda_skins.tscn" in ruta):
		if jb.button_index == 1 or jb.button_index == JOY_BUTTON_B:
			get_tree().change_scene_to_file("res://esenas/MenuPrincipal.tscn")
