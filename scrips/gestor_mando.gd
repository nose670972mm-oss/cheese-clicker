extends Node

const COLOR_CHEESE_LED: Color = Color(1.0, 0.76, 0.05, 1.0)
const COLOR_DESTELLO_LED: Color = Color(1.0, 0.96, 0.55, 1.0)
const RUTA_MENU: String = "res://esenas/MenuPrincipal.tscn"
const RUTA_MAIN: String = "res://esenas/main.tscn"

var mando_activo: int = -1
var habilitado: bool = true
var tween_led: Tween = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		habilitado = bool(cfg.get_value("ajustes", "mando_led_vibracion", true))
	Input.joy_connection_changed.connect(_on_mando_conectado)
	_inicializar_mandos_conectados()

func set_habilitado(estado: bool) -> void:
	habilitado = estado
	if not habilitado:
		if tween_led != null and tween_led.is_valid():
			tween_led.kill()
		if mando_activo >= 0:
			Input.stop_joy_vibration(mando_activo)
			if Input.has_joy_light(mando_activo):
				Input.set_joy_light(mando_activo, Color.BLACK)
	else:
		_inicializar_mandos_conectados()

func _inicializar_mandos_conectados() -> void:
	var mandos: Array[int] = Input.get_connected_joypads()
	if mandos.size() > 0:
		mando_activo = mandos[0]
		aplicar_luz_cheese(mando_activo)

func _on_mando_conectado(device: int, connected: bool) -> void:
	if connected:
		mando_activo = device
		aplicar_luz_cheese(device)
	elif device == mando_activo:
		var restantes: Array[int] = Input.get_connected_joypads()
		mando_activo = restantes[0] if restantes.size() > 0 else -1
		if mando_activo >= 0:
			aplicar_luz_cheese(mando_activo)

func aplicar_luz_cheese(device: int) -> void:
	if device < 0 or not habilitado:
		return
	if Input.has_joy_light(device):
		Input.set_joy_light(device, COLOR_CHEESE_LED)

func vibrar_suave(fuerza_debil: float = 0.25, fuerza_fuerte: float = 0.0, duracion: float = 0.08) -> void:
	if mando_activo < 0 or not habilitado:
		return
	Input.start_joy_vibration(mando_activo, fuerza_debil, fuerza_fuerte, duracion)
	if Input.has_joy_light(mando_activo):
		Input.set_joy_light(mando_activo, COLOR_DESTELLO_LED)
		if tween_led != null and tween_led.is_valid():
			tween_led.kill()
		tween_led = create_tween()
		tween_led.tween_interval(0.09)
		tween_led.tween_callback(_restaurar_luz_cheese)

func _restaurar_luz_cheese() -> void:
	if habilitado and mando_activo >= 0 and Input.has_joy_light(mando_activo):
		Input.set_joy_light(mando_activo, COLOR_CHEESE_LED)

func _input(event: InputEvent) -> void:
	if not (event is InputEventJoypadButton):
		return
	var jb: InputEventJoypadButton = event as InputEventJoypadButton
	if not jb.pressed:
		return

	if mando_activo != jb.device:
		mando_activo = jb.device
		aplicar_luz_cheese(mando_activo)

	# Boton B / Circulo vuelve atras o cierra ajustes (excepto en minijuegos y tutorial)
	if jb.button_index == JOY_BUTTON_B:
		var escena: Node = get_tree().current_scene
		if escena == null:
			return
		var ajustes: Control = escena.get_node_or_null("MenuAjustes") as Control
		if ajustes != null and ajustes.visible:
			ajustes.hide()
			return
		var ruta: String = escena.scene_file_path
		var ruta_baja: String = ruta.to_lower()
		if ruta == "" or ruta == RUTA_MENU or ruta == RUTA_MAIN:
			return
		if ruta_baja.contains("/minijuegos/") or ruta_baja.ends_with("tutorial_inicio.tscn"):
			return
		get_tree().change_scene_to_file(RUTA_MENU)
