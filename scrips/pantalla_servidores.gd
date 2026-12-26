extends Control

const FUENTE_CHEESE: FontFile = preload("res://fonts/cheese/Cheese-Regular.otf")
const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")
const SHADER_BOTON: Shader = preload("res://shaders/botones.gdshader")

@onready var lbl_estado: Label = $Margen/VBox/LblEstado
@onready var input_nombre_sala: LineEdit = $Margen/VBox/BoxCrear/InputNombre
@onready var input_codigo_sala: LineEdit = $Margen/VBox/BoxCrear/InputCodigo
@onready var btn_crear_sala: Button = $Margen/VBox/BoxCrear/BtnCrear
@onready var btn_refrescar: Button = $Margen/VBox/HTop/BtnRefrescar
@onready var btn_salir_sala: Button = $Margen/VBox/HTop/BtnSalirSala
@onready var lista_salas: VBoxContainer = $Margen/VBox/Scroll/ListaSalas
@onready var btn_volver: Button = $Margen/VBox/BtnVolver

func _ready() -> void:
	_estilizar_botones()
	btn_crear_sala.pressed.connect(_on_crear_sala)
	btn_refrescar.pressed.connect(_cargar_servidores)
	btn_salir_sala.pressed.connect(_on_salir_sala)
	btn_volver.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://esenas/MenuPrincipal.tscn")
	)
	_actualizar_estado_actual()
	_cargar_servidores()

func _estilizar_botones() -> void:
	var botones: Array[Button] = [btn_crear_sala, btn_refrescar, btn_salir_sala, btn_volver]
	for btn: Button in botones:
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = SHADER_BOTON
		mat.set_shader_parameter("calidad", 2)
		mat.set_shader_parameter("oscuridad_de_colores_seleccionados", 1.0)
		btn.material = mat
		btn.add_theme_font_override("font", FUENTE_LILITA)

func _actualizar_estado_actual() -> void:
	var gce: Node = get_node_or_null("/root/GestorCuentasEventos")
	var sala_act: String = str(gce.get("servidor_actual_id")) if gce != null else ""
	if sala_act.is_empty():
		lbl_estado.text = "MODO GLOBAL — Salas de hasta 4 jugadores con quesos visibles, cursores y chat en vivo"
		btn_salir_sala.visible = false
	else:
		lbl_estado.text = "CONECTADO AL SERVIDOR: [%s] (Max. 4 jugadores)" % sala_act
		btn_salir_sala.visible = true

func _cargar_servidores() -> void:
	for h: Node in lista_salas.get_children():
		h.queue_free()

	var gce: Node = get_node_or_null("/root/GestorCuentasEventos")
	if gce == null:
		return

	var url: String = str(gce.get("SUPABASE_URL")) + "/rest/v1/servidores?abierto=eq.true&order=creado_en.desc"
	var http: HTTPRequest = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, resp_body: PackedByteArray) -> void:
		http.queue_free()
		var data: Variant = JSON.parse_string(resp_body.get_string_from_utf8())
		if code >= 200 and code < 300 and typeof(data) == TYPE_ARRAY:
			var arr: Array = data as Array
			if arr.is_empty():
				var lbl_vacio: Label = Label.new()
				lbl_vacio.text = "No hay servidores creados aun. Crea el primero arriba."
				lbl_vacio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				lbl_vacio.add_theme_font_override("font", FUENTE_LILITA)
				lbl_vacio.add_theme_font_size_override("font_size", 18)
				lista_salas.add_child(lbl_vacio)
				return

			for srv: Variant in arr:
				if typeof(srv) == TYPE_DICTIONARY:
					_agregar_fila_servidor(srv as Dictionary)
		else:
			print("[SERVIDORES LISTAR ERROR] code=", code, " -> ", resp_body.get_string_from_utf8())
			lbl_estado.text = "ERROR cargando servidores (Revisa la conexion con Supabase)"
	)
	http.request(url, gce.call("_headers_auth"), HTTPClient.METHOD_GET)

func _agregar_fila_servidor(srv: Dictionary) -> void:
	var panel: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.20, 0.11, 0.03, 0.88)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(1.0, 0.82, 0.20, 0.85)
	sb.corner_radius_top_left = 12
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12
	sb.corner_radius_bottom_right = 12
	panel.add_theme_stylebox_override("panel", sb)
	lista_salas.add_child(panel)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	panel.add_child(hbox)

	var id_sala: String = str(srv.get("id", ""))
	var nombre_sala: String = str(srv.get("nombre", "Servidor"))
	var jugadores: int = int(srv.get("jugadores_activos", 0))
	var max_jug: int = int(srv.get("max_jugadores", 4))
	var llena: bool = jugadores >= max_jug

	var lbl: Label = Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.text = "  %s   |   ID: %s   |   %d / %d jugadores" % [nombre_sala, id_sala, jugadores, max_jug]
	lbl.add_theme_font_override("font", FUENTE_LILITA)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.50, 0.40) if llena else Color(1.0, 0.96, 0.82))
	hbox.add_child(lbl)

	var btn_unirse: Button = Button.new()
	btn_unirse.text = "SALA LLENA (4/4)" if llena else "ENTRAR A SALA"
	btn_unirse.disabled = llena
	btn_unirse.custom_minimum_size = Vector2(180.0, 44.0)
	btn_unirse.add_theme_font_override("font", FUENTE_LILITA)
	btn_unirse.add_theme_font_size_override("font_size", 17)
	btn_unirse.pressed.connect(func() -> void: _intentar_entrar_servidor(id_sala))
	hbox.add_child(btn_unirse)

func _on_crear_sala() -> void:
	var gce: Node = get_node_or_null("/root/GestorCuentasEventos")
	if gce == null:
		return
	var token: String = str(gce.get("access_token"))
	if token.is_empty():
		lbl_estado.text = "AVISO: Inicia sesion en 'MI CUENTA' en el Menu Principal para crear un servidor."
		return

	# Salir primero si ya estaba conectado a otra sala
	if not str(gce.get("servidor_actual_id")).is_empty():
		_on_salir_sala()

	var nombre: String = input_nombre_sala.text.strip_edges()
	var codigo: String = input_codigo_sala.text.strip_edges().to_upper().replace(" ", "_")
	if nombre.is_empty():
		nombre = "Sala de @" + str(gce.get("nombre_usuario"))
	if codigo.is_empty():
		codigo = "SALA_" + str(randi() % 89999 + 10000)

	lbl_estado.text = "Creando servidor " + codigo + "..."
	var body: String = JSON.stringify({
		"id": codigo,
		"nombre": nombre,
		"creado_por": str(gce.get("user_id")),
		"jugadores_activos": 0,
		"max_jugadores": 4,
		"abierto": true
	})

	var http: HTTPRequest = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, resp_body: PackedByteArray) -> void:
		http.queue_free()
		if code >= 200 and code < 300:
			input_nombre_sala.text = ""
			input_codigo_sala.text = ""
			_intentar_entrar_servidor(codigo)
		else:
			var err_txt: String = resp_body.get_string_from_utf8()
			print("[SERVIDORES CREAR ERROR] code=", code, " -> ", err_txt)
			lbl_estado.text = "ERROR (%d): %s" % [code, err_txt.left(90)]
	)
	http.request(str(gce.get("SUPABASE_URL")) + "/rest/v1/servidores", gce.call("_headers_auth"), HTTPClient.METHOD_POST, body)

func _intentar_entrar_servidor(id_sala: String) -> void:
	var gce: Node = get_node_or_null("/root/GestorCuentasEventos")
	if gce == null:
		return
	var user_norm: String = str(gce.get("nombre_usuario")).strip_edges().to_lower()
	if user_norm.is_empty():
		lbl_estado.text = "AVISO: Inicia sesion en 'MI CUENTA' en el Menu Principal antes de entrar a una sala."
		return

	lbl_estado.text = "Verificando acceso..."
	var ahora_iso: String = Time.get_datetime_string_from_system(true) + "Z"
	var url_ban: String = "%s/rest/v1/sanciones_usuarios?usuario_objetivo=eq.%s&tipo=eq.ban&activa=eq.true&expira_en=gt.%s&order=id.desc&limit=1" % [
		str(gce.get("SUPABASE_URL")), user_norm, ahora_iso
	]
	var http: HTTPRequest = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, resp_body: PackedByteArray) -> void:
		http.queue_free()
		var arr_var: Variant = JSON.parse_string(resp_body.get_string_from_utf8())
		if code >= 200 and code < 300 and typeof(arr_var) == TYPE_ARRAY:
			var arr: Array = arr_var as Array
			if not arr.is_empty() and typeof(arr[0]) == TYPE_DICTIONARY:
				var ban_info: Dictionary = arr[0] as Dictionary
				lbl_estado.text = "BANEADO DE LAS SALAS | Motivo: %s | Expira: %s" % [
					str(ban_info.get("motivo", "Moderacion")), str(ban_info.get("expira_en", ""))
				]
				return

		gce.set("servidor_actual_id", id_sala)
		if gce.has_method("_limpiar_evento_personalizado"):
			gce.call("_limpiar_evento_personalizado")
		gce.call("consultar_eventos_servidor")
		_actualizar_estado_actual()
		get_tree().change_scene_to_file("res://esenas/main.tscn")
	)
	http.request(url_ban, gce.call("_headers_auth"), HTTPClient.METHOD_GET)

func _on_salir_sala() -> void:
	var gce: Node = get_node_or_null("/root/GestorCuentasEventos")
	if gce != null:
		gce.set("servidor_actual_id", "")
		if gce.has_method("_limpiar_evento_personalizado"):
			gce.call("_limpiar_evento_personalizado")
		gce.call("consultar_eventos_servidor")
	_actualizar_estado_actual()
