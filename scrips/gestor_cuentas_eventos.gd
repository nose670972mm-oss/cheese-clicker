extends Node

class ConsolaOutputLogger extends Logger:
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var prefijo: String = "[ADVERTENCIA]" if error_type == ERROR_TYPE_WARNING else "[ERROR GODOT]"
		print(prefijo, " ", file, ":", line, " @ ", function, "() -> ", code, " | ", rationale)

var _logger_output: ConsolaOutputLogger

const SUPABASE_URL: String = "https://sfhieydlysbepspgitdd.supabase.co"
const SUPABASE_ANON_KEY: String = "sb_publishable_VOgQwV8huQtagh1XUS8QBQ_A7pkvC2Q"

const FUENTE_CHEESE: FontFile = preload("res://fonts/cheese/Cheese-Regular.otf")
const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")
const SHADER_BOTON: Shader = preload("res://shaders/botones.gdshader")

signal sesion_actualizada(conectado: bool, mensaje: String)
signal evento_recibido(evento: Dictionary)
signal canje_completado(exito: bool, mensaje: String)

var access_token: String = ""
var refresh_token: String = ""
var user_id: String = ""
var nombre_usuario: String = ""
var servidor_actual_id: String = ""

var skins_exclusivas: Array[String] = []
var eventos_canjeados: Array[int] = []
var eventos_activos_cache: Array[Dictionary] = []
var multiplicador_evento_activo: float = 1.0

var timer_polling: float = 0.0

var capa_ui: CanvasLayer
var btn_abrir_cuenta: Button
var lbl_sala_hud: Label
var btn_salir_sala_hud: Button
var modal_cuenta: PanelContainer
var input_usuario: LineEdit
var input_clave: LineEdit
var lbl_estado_cuenta: Label
var lbl_skins_cuenta: Label
var box_formulario: VBoxContainer
var box_perfil: VBoxContainer

var panel_evento: PanelContainer
var lbl_titulo_evento: Label
var lbl_desc_evento: Label
var btn_canjear_evento: Button
var evento_destacado_actual: Dictionary = {}
var nodo_evento_personalizado: Node = null
var id_evento_personalizado_activo: int = -1

func _exit_tree() -> void:
	if _logger_output != null:
		OS.remove_logger(_logger_output)
		_logger_output = null

func _ready() -> void:
	_logger_output = ConsolaOutputLogger.new()
	OS.add_logger(_logger_output)
	print("[CHEESE CLICKER] Consola de Output y diagnóstico de red activada.")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cargar_sesion_local()
	_construir_ui_cuenta_y_eventos()
	get_tree().tree_changed.connect(_al_cambiar_escena)
	call_deferred("_al_cambiar_escena")

	if not access_token.is_empty() and _token_esta_expirado(access_token):
		if not refresh_token.is_empty():
			renovar_sesion_automatica()
		else:
			print("[CHEESE CLOUD] Sesión anterior expirada. Inicia sesión de nuevo.")
			cerrar_sesion()
	elif not refresh_token.is_empty():
		renovar_sesion_automatica()
	elif not access_token.is_empty():
		sincronizar_perfil()
	consultar_eventos_servidor()

func _token_esta_expirado(jwt: String) -> bool:
	if jwt.is_empty():
		return true
	var partes: PackedStringArray = jwt.split(".")
	if partes.size() < 2:
		return true
	var b64: String = partes[1].replace("-", "+").replace("_", "/")
	while b64.length() % 4 != 0:
		b64 += "="
	var raw: String = Marshalls.base64_to_utf8(b64)
	var json_var: Variant = JSON.parse_string(raw)
	if typeof(json_var) == TYPE_DICTIONARY and (json_var as Dictionary).has("exp"):
		var exp_ts: int = int((json_var as Dictionary)["exp"])
		var ahora_ts: int = int(Time.get_unix_time_from_system())
		return ahora_ts >= (exp_ts - 30)
	return false

func _headers_auth() -> PackedStringArray:
	var h: PackedStringArray = PackedStringArray([
		"apikey: " + SUPABASE_ANON_KEY,
		"Content-Type: application/json",
		"Prefer: return=representation"
	])
	if not access_token.is_empty() and not _token_esta_expirado(access_token):
		h.append("Authorization: Bearer " + access_token)
	else:
		h.append("Authorization: Bearer " + SUPABASE_ANON_KEY)
	return h

# ==============================================================================
# 1. SISTEMA DE CUENTAS (SUPABASE AUTH + PERFILES_JUGADORES)
# ==============================================================================
func _formatear_email_supabase(usuario: String) -> String:
	var u: String = usuario.strip_edges().to_lower()
	if "@" in u and "." in u:
		return u
	var limpio: String = ""
	for i in range(u.length()):
		var c: String = u[i]
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			limpio += c
	return limpio + "@gmail.com"

func registrar_cuenta(usuario: String, clave: String) -> void:
	var user_limpio: String = usuario.strip_edges().to_lower()
	if user_limpio.length() < 3 or clave.length() < 6:
		_notificar_cuenta(false, "Usuario (mín 3) o clave (mín 6) muy cortos")
		return

	_notificar_cuenta(false, "Creando cuenta...")
	var email_interno: String = _formatear_email_supabase(user_limpio)
	var body: String = JSON.stringify({ "email": email_interno, "password": clave })
	var http: HTTPRequest = HTTPRequest.new()
	add_child(http)

	http.request_completed.connect(func(_res: int, code: int, _headers: PackedStringArray, resp_body: PackedByteArray) -> void:
		http.queue_free()
		var data: Variant = JSON.parse_string(resp_body.get_string_from_utf8())
		if code >= 200 and code < 300 and typeof(data) == TYPE_DICTIONARY and (data as Dictionary).has("access_token"):
			var d: Dictionary = data as Dictionary
			access_token = str(d["access_token"])
			refresh_token = str(d.get("refresh_token", ""))
			user_id = str((d["user"] as Dictionary)["id"])
			nombre_usuario = user_limpio
			_guardar_sesion_local()
			_crear_perfil_inicial()
			_notificar_cuenta(true, "¡Cuenta @" + nombre_usuario + " lista!")
		else:
			var err: String = str((data as Dictionary).get("msg", (data as Dictionary).get("error_description", "Error al registrar"))) if typeof(data) == TYPE_DICTIONARY else "Error de conexión"
			print("[SUPABASE AUTH ERROR] code=", code, " -> ", resp_body.get_string_from_utf8())
			_notificar_cuenta(false, err)
	)
	http.request(SUPABASE_URL + "/auth/v1/signup", _headers_auth(), HTTPClient.METHOD_POST, body)

func iniciar_sesion(usuario: String, clave: String) -> void:
	var user_limpio: String = usuario.strip_edges().to_lower()
	if user_limpio.is_empty() or clave.is_empty():
		_notificar_cuenta(false, "Escribe tu usuario y contraseña")
		return

	_notificar_cuenta(false, "Conectando...")
	var email_interno: String = _formatear_email_supabase(user_limpio)
	var body: String = JSON.stringify({ "email": email_interno, "password": clave })
	var http: HTTPRequest = HTTPRequest.new()
	add_child(http)

	http.request_completed.connect(func(_res: int, code: int, _headers: PackedStringArray, resp_body: PackedByteArray) -> void:
		http.queue_free()
		var data: Variant = JSON.parse_string(resp_body.get_string_from_utf8())
		if code >= 200 and code < 300 and typeof(data) == TYPE_DICTIONARY and (data as Dictionary).has("access_token"):
			var d: Dictionary = data as Dictionary
			access_token = str(d["access_token"])
			refresh_token = str(d.get("refresh_token", ""))
			user_id = str((d["user"] as Dictionary)["id"])
			nombre_usuario = user_limpio
			_guardar_sesion_local()
			sincronizar_perfil()
			_notificar_cuenta(true, "¡Bienvenido @" + nombre_usuario + "!")
		else:
			print("[SUPABASE LOGIN ERROR] code=", code, " -> ", resp_body.get_string_from_utf8())
			_notificar_cuenta(false, "Usuario o contraseña incorrectos")
	)
	http.request(SUPABASE_URL + "/auth/v1/token?grant_type=password", _headers_auth(), HTTPClient.METHOD_POST, body)

func renovar_sesion_automatica() -> void:
	if refresh_token.is_empty():
		return
	var body: String = JSON.stringify({ "refresh_token": refresh_token })
	var h: PackedStringArray = PackedStringArray(["apikey: " + SUPABASE_ANON_KEY, "Content-Type: application/json"])
	var http: HTTPRequest = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, resp_body: PackedByteArray) -> void:
		http.queue_free()
		var data: Variant = JSON.parse_string(resp_body.get_string_from_utf8())
		if code >= 200 and code < 300 and typeof(data) == TYPE_DICTIONARY and (data as Dictionary).has("access_token"):
			var d: Dictionary = data as Dictionary
			access_token = str(d["access_token"])
			refresh_token = str(d.get("refresh_token", refresh_token))
			_guardar_sesion_local()
			sincronizar_perfil()
		else:
			cerrar_sesion()
	)
	http.request(SUPABASE_URL + "/auth/v1/token?grant_type=refresh_token", h, HTTPClient.METHOD_POST, body)

func cerrar_sesion() -> void:
	access_token = ""
	refresh_token = ""
	user_id = ""
	nombre_usuario = ""
	_guardar_sesion_local()
	_notificar_cuenta(false, "Sesión cerrada")

func _notificar_cuenta(conectado: bool, msg: String) -> void:
	if lbl_estado_cuenta != null:
		lbl_estado_cuenta.text = msg
	_actualizar_estado_ui_cuenta()
	emit_signal("sesion_actualizada", conectado, msg)

func _crear_perfil_inicial() -> void:
	if user_id.is_empty():
		return
	var body: String = JSON.stringify({
		"id": user_id,
		"nombre_usuario": nombre_usuario,
		"skins_exclusivas": skins_exclusivas,
		"eventos_canjeados": eventos_canjeados
	})
	var http: HTTPRequest = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r: int, _c: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		http.queue_free()
	)
	http.request(SUPABASE_URL + "/rest/v1/perfiles_jugadores", _headers_auth(), HTTPClient.METHOD_POST, body)

func sincronizar_perfil() -> void:
	if user_id.is_empty() or access_token.is_empty():
		return
	var http: HTTPRequest = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, resp_body: PackedByteArray) -> void:
		http.queue_free()
		var arr: Variant = JSON.parse_string(resp_body.get_string_from_utf8())
		if code >= 200 and code < 300 and typeof(arr) == TYPE_ARRAY and not (arr as Array).is_empty():
			var perfil: Dictionary = (arr as Array)[0] as Dictionary
			var skins_remotas: Array = perfil.get("skins_exclusivas", []) as Array
			for s: Variant in skins_remotas:
				var sk: String = str(s)
				if not (sk in skins_exclusivas):
					skins_exclusivas.append(sk)
			var eventos_remotos: Array = perfil.get("eventos_canjeados", []) as Array
			for ev_id: Variant in eventos_remotos:
				var id_int: int = int(ev_id)
				if not (id_int in eventos_canjeados):
					eventos_canjeados.append(id_int)
			_guardar_sesion_local()
			_actualizar_estado_ui_cuenta()
	)
	var url: String = SUPABASE_URL + "/rest/v1/perfiles_jugadores?id=eq." + user_id + "&select=*"
	http.request(url, _headers_auth(), HTTPClient.METHOD_GET)

func tiene_skin_exclusiva(skin_id: String) -> bool:
	return skin_id in skins_exclusivas

# ==============================================================================
# 2. EVENTOS DEL SERVIDOR Y CANJE SEGURO (RPC canjear_evento_servidor)
# ==============================================================================
func _process(delta: float) -> void:
	timer_polling += delta
	if timer_polling >= 15.0:
		timer_polling = 0.0
		consultar_eventos_servidor()

func consultar_eventos_servidor() -> void:
	var ahora_iso: String = Time.get_datetime_string_from_system(true) + "Z"
	var filtro_srv: String = "(servidor_id.is.null)" if servidor_actual_id.is_empty() else ("(servidor_id.is.null,servidor_id.eq." + servidor_actual_id + ")")
	var url: String = SUPABASE_URL + "/rest/v1/eventos_servidor?activo=eq.true&termina_en=gt." + ahora_iso + "&or=" + filtro_srv + "&order=id.desc"

	var http: HTTPRequest = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, resp_body: PackedByteArray) -> void:
		http.queue_free()
		var data: Variant = JSON.parse_string(resp_body.get_string_from_utf8())
		if code >= 200 and code < 300 and typeof(data) == TYPE_ARRAY:
			eventos_activos_cache.clear()
			for item: Variant in (data as Array):
				if typeof(item) == TYPE_DICTIONARY:
					eventos_activos_cache.append(item as Dictionary)
			_procesar_eventos_recibidos()
	)
	http.request(url, _headers_auth(), HTTPClient.METHOD_GET)

func _procesar_eventos_recibidos() -> void:
	multiplicador_evento_activo = 1.0
	if eventos_activos_cache.is_empty():
		if panel_evento != null:
			panel_evento.visible = false
		_limpiar_evento_personalizado()
		return

	var ev: Dictionary = eventos_activos_cache[0]
	var ev_id: int = int(ev.get("id", 0))
	var inst: Dictionary = ev.get("instruccion_json", {}) as Dictionary if typeof(ev.get("instruccion_json")) == TYPE_DICTIONARY else {}
	var accion: String = str(inst.get("accion", ""))

	if inst.has("multiplicador"):
		multiplicador_evento_activo = float(inst["multiplicador"])

	emit_signal("evento_recibido", ev)

	if accion == "cambiar_escena" and inst.has("escena"):
		var ruta_escena: String = str(inst["escena"])
		if ResourceLoader.exists(ruta_escena) and get_tree().current_scene != null and get_tree().current_scene.scene_file_path != ruta_escena:
			get_tree().change_scene_to_file(ruta_escena)
			return

	evento_destacado_actual = ev
	if panel_evento != null:
		lbl_titulo_evento.text = "⚡ " + str(ev.get("titulo", "EVENTO EN VIVO"))
		lbl_desc_evento.text = str(inst.get("mensaje", "¡Canjea antes de que termine el evento!"))
		var ya_canjeado: bool = ev_id in eventos_canjeados
		btn_canjear_evento.visible = (accion == "canje_exclusivo")
		btn_canjear_evento.disabled = ya_canjeado
		btn_canjear_evento.text = "✓ GUARDADO EN TU CUENTA" if ya_canjeado else "🎁 CANJEAR RECOMPENSA"
		panel_evento.visible = true

func canjear_evento_actual() -> void:
	if evento_destacado_actual.is_empty():
		return
	if access_token.is_empty() or user_id.is_empty():
		lbl_desc_evento.text = "⚠ ABRE 'MI CUENTA' E INICIA SESIÓN PARA CANJEAR"
		modal_cuenta.visible = true
		return

	var ev_id: int = int(evento_destacado_actual.get("id", 0))
	btn_canjear_evento.disabled = true
	btn_canjear_evento.text = "VERIFICANDO EN SERVIDOR..."

	var body: String = JSON.stringify({ "p_evento_id": ev_id })
	var http: HTTPRequest = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, resp_body: PackedByteArray) -> void:
		http.queue_free()
		var resp: Variant = JSON.parse_string(resp_body.get_string_from_utf8())
		if code >= 200 and code < 300 and typeof(resp) == TYPE_DICTIONARY and bool((resp as Dictionary).get("ok", false)):
			var d_resp: Dictionary = resp as Dictionary
			var skin_nueva: String = str(d_resp.get("skin_exclusiva", ""))
			var monedas_extra: int = int(d_resp.get("monedas", 0))
			var gemas_extra: int = int(d_resp.get("gemas", 0))

			if not (ev_id in eventos_canjeados):
				eventos_canjeados.append(ev_id)
			if not skin_nueva.is_empty() and not (skin_nueva in skins_exclusivas):
				skins_exclusivas.append(skin_nueva)

			var cfg: ConfigFile = ConfigFile.new()
			if FileAccess.file_exists("user://partida.cfg"):
				cfg.load("user://partida.cfg")
			cfg.set_value("minijuegos", "monedas_queso", int(cfg.get_value("minijuegos", "monedas_queso", 0)) + monedas_extra)
			cfg.set_value("minijuegos", "diamantes_queso", int(cfg.get_value("minijuegos", "diamantes_queso", 0)) + gemas_extra)
			cfg.set_value("cuenta", "skins_exclusivas", skins_exclusivas)
			cfg.save("user://partida.cfg")

			_guardar_sesion_local()
			_actualizar_estado_ui_cuenta()
			btn_canjear_evento.text = "✓ GUARDADO PARA SIEMPRE"
			lbl_desc_evento.text = str(d_resp.get("mensaje", "¡Canjeado!"))
			emit_signal("canje_completado", true, lbl_desc_evento.text)
		else:
			var err_msg: String = str((resp as Dictionary).get("mensaje", "No se pudo canjear")) if typeof(resp) == TYPE_DICTIONARY else "Error de red"
			btn_canjear_evento.disabled = false
			btn_canjear_evento.text = "🎁 CANJEAR RECOMPENSA"
			lbl_desc_evento.text = "⚠ " + err_msg
			emit_signal("canje_completado", false, err_msg)
	)
	http.request(SUPABASE_URL + "/rest/v1/rpc/canjear_evento_servidor", _headers_auth(), HTTPClient.METHOD_POST, body)

# ==============================================================================
# 3. INTERFAZ VISUAL DE CUENTA Y BANNER DE EVENTOS EN VIVO
# ==============================================================================
func _construir_ui_cuenta_y_eventos() -> void:
	capa_ui = CanvasLayer.new()
	capa_ui.layer = 70
	add_child(capa_ui)

	btn_abrir_cuenta = Button.new()
	btn_abrir_cuenta.position = Vector2(18.0, 16.0)
	btn_abrir_cuenta.custom_minimum_size = Vector2(215.0, 46.0)
	btn_abrir_cuenta.add_theme_font_override("font", FUENTE_LILITA)
	btn_abrir_cuenta.add_theme_font_size_override("font_size", 18)
	btn_abrir_cuenta.add_theme_color_override("font_color", Color(0.20, 0.09, 0.01))
	var mat_b: ShaderMaterial = ShaderMaterial.new()
	mat_b.shader = SHADER_BOTON
	mat_b.set_shader_parameter("calidad", 2)
	btn_abrir_cuenta.material = mat_b
	btn_abrir_cuenta.pressed.connect(func() -> void:
		modal_cuenta.visible = not modal_cuenta.visible
		_actualizar_estado_ui_cuenta()
	)
	capa_ui.add_child(btn_abrir_cuenta)
	lbl_sala_hud = Label.new()
	lbl_sala_hud.anchor_left = 1.0
	lbl_sala_hud.anchor_right = 1.0
	lbl_sala_hud.offset_left = -280.0
	lbl_sala_hud.offset_top = 18.0
	lbl_sala_hud.offset_right = -18.0
	lbl_sala_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_sala_hud.add_theme_font_override("font", FUENTE_LILITA)
	lbl_sala_hud.add_theme_font_size_override("font_size", 16)
	lbl_sala_hud.add_theme_color_override("font_color", Color(0.45, 0.98, 0.65))
	capa_ui.add_child(lbl_sala_hud)
	btn_salir_sala_hud = Button.new()
	btn_salir_sala_hud.anchor_left = 1.0
	btn_salir_sala_hud.anchor_right = 1.0
	btn_salir_sala_hud.offset_left = -135.0
	btn_salir_sala_hud.offset_top = 44.0
	btn_salir_sala_hud.offset_right = -18.0
	btn_salir_sala_hud.offset_bottom = 72.0
	btn_salir_sala_hud.text = "SALIR SALA"
	btn_salir_sala_hud.visible = false
	btn_salir_sala_hud.add_theme_font_override("font", FUENTE_LILITA)
	btn_salir_sala_hud.add_theme_font_size_override("font_size", 13)
	btn_salir_sala_hud.pressed.connect(func() -> void:
		servidor_actual_id = ""
		_limpiar_evento_personalizado()
		consultar_eventos_servidor()
		_actualizar_estado_ui_cuenta()
	)
	capa_ui.add_child(btn_salir_sala_hud)



	panel_evento = PanelContainer.new()
	panel_evento.anchor_left = 0.5
	panel_evento.anchor_right = 0.5
	panel_evento.offset_left = -255.0
	panel_evento.offset_top = 12.0
	panel_evento.offset_right = 255.0
	panel_evento.offset_bottom = 102.0
	panel_evento.visible = false
	var sb_ev: StyleBoxFlat = StyleBoxFlat.new()
	sb_ev.bg_color = Color(0.18, 0.06, 0.28, 0.94)
	sb_ev.border_width_left = 3
	sb_ev.border_width_top = 3
	sb_ev.border_width_right = 3
	sb_ev.border_width_bottom = 3
	sb_ev.border_color = Color(1.0, 0.84, 0.18, 1.0)
	sb_ev.corner_radius_top_left = 14
	sb_ev.corner_radius_top_right = 14
	sb_ev.corner_radius_bottom_left = 14
	sb_ev.corner_radius_bottom_right = 14
	panel_evento.add_theme_stylebox_override("panel", sb_ev)
	capa_ui.add_child(panel_evento)

	var vbox_ev: VBoxContainer = VBoxContainer.new()
	vbox_ev.alignment = BoxContainer.ALIGNMENT_CENTER
	panel_evento.add_child(vbox_ev)

	lbl_titulo_evento = Label.new()
	lbl_titulo_evento.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo_evento.add_theme_font_override("font", FUENTE_CHEESE)
	lbl_titulo_evento.add_theme_font_size_override("font_size", 18)
	lbl_titulo_evento.add_theme_color_override("font_color", Color(1.0, 0.90, 0.22))
	vbox_ev.add_child(lbl_titulo_evento)

	lbl_desc_evento = Label.new()
	lbl_desc_evento.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_desc_evento.add_theme_font_override("font", FUENTE_LILITA)
	lbl_desc_evento.add_theme_font_size_override("font_size", 14)
	lbl_desc_evento.add_theme_color_override("font_color", Color(1.0, 0.96, 0.90))
	vbox_ev.add_child(lbl_desc_evento)

	btn_canjear_evento = Button.new()
	btn_canjear_evento.text = "🎁 CANJEAR RECOMPENSA"
	btn_canjear_evento.add_theme_font_override("font", FUENTE_LILITA)
	btn_canjear_evento.pressed.connect(canjear_evento_actual)
	vbox_ev.add_child(btn_canjear_evento)

	modal_cuenta = PanelContainer.new()
	modal_cuenta.anchor_left = 0.5
	modal_cuenta.anchor_top = 0.5
	modal_cuenta.anchor_right = 0.5
	modal_cuenta.anchor_bottom = 0.5
	modal_cuenta.offset_left = -240.0
	modal_cuenta.offset_top = -195.0
	modal_cuenta.offset_right = 240.0
	modal_cuenta.offset_bottom = 195.0
	modal_cuenta.visible = false
	var sb_m: StyleBoxFlat = StyleBoxFlat.new()
	sb_m.bg_color = Color(0.20, 0.10, 0.02, 0.97)
	sb_m.border_width_left = 4
	sb_m.border_width_top = 4
	sb_m.border_width_right = 4
	sb_m.border_width_bottom = 4
	sb_m.border_color = Color(1.0, 0.84, 0.18, 1.0)
	sb_m.corner_radius_top_left = 18
	sb_m.corner_radius_top_right = 18
	sb_m.corner_radius_bottom_left = 18
	sb_m.corner_radius_bottom_right = 18
	modal_cuenta.add_theme_stylebox_override("panel", sb_m)
	capa_ui.add_child(modal_cuenta)

	var margen: MarginContainer = MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 20)
	margen.add_theme_constant_override("margin_top", 16)
	margen.add_theme_constant_override("margin_right", 20)
	margen.add_theme_constant_override("margin_bottom", 16)
	modal_cuenta.add_child(margen)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margen.add_child(vbox)

	var lbl_tit: Label = Label.new()
	lbl_tit.text = "CUENTA CHEESE CLOUD"
	lbl_tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_tit.add_theme_font_override("font", FUENTE_CHEESE)
	lbl_tit.add_theme_font_size_override("font_size", 26)
	lbl_tit.add_theme_color_override("font_color", Color(1.0, 0.90, 0.22))
	vbox.add_child(lbl_tit)

	lbl_estado_cuenta = Label.new()
	lbl_estado_cuenta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_estado_cuenta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_estado_cuenta.add_theme_font_override("font", FUENTE_LILITA)
	lbl_estado_cuenta.add_theme_font_size_override("font_size", 15)
	lbl_estado_cuenta.add_theme_color_override("font_color", Color(0.55, 0.98, 0.65))
	vbox.add_child(lbl_estado_cuenta)

	box_formulario = VBoxContainer.new()
	box_formulario.add_theme_constant_override("separation", 8)
	vbox.add_child(box_formulario)

	input_usuario = LineEdit.new()
	input_usuario.placeholder_text = "Nombre de usuario (ej: omega_queso)"
	input_usuario.add_theme_font_override("font", FUENTE_LILITA)
	box_formulario.add_child(input_usuario)

	input_clave = LineEdit.new()
	input_clave.placeholder_text = "Contraseña (mínimo 6 caracteres)"
	input_clave.secret = true
	input_clave.add_theme_font_override("font", FUENTE_LILITA)
	box_formulario.add_child(input_clave)

	var h_auth: HBoxContainer = HBoxContainer.new()
	h_auth.add_theme_constant_override("separation", 10)
	h_auth.alignment = BoxContainer.ALIGNMENT_CENTER
	box_formulario.add_child(h_auth)

	var btn_login: Button = Button.new()
	btn_login.text = "ENTRAR"
	btn_login.custom_minimum_size = Vector2(140.0, 42.0)
	btn_login.add_theme_font_override("font", FUENTE_LILITA)
	btn_login.pressed.connect(func() -> void: iniciar_sesion(input_usuario.text, input_clave.text))
	h_auth.add_child(btn_login)

	var btn_reg: Button = Button.new()
	btn_reg.text = "CREAR CUENTA"
	btn_reg.custom_minimum_size = Vector2(150.0, 42.0)
	btn_reg.add_theme_font_override("font", FUENTE_LILITA)
	btn_reg.pressed.connect(func() -> void: registrar_cuenta(input_usuario.text, input_clave.text))
	h_auth.add_child(btn_reg)

	box_perfil = VBoxContainer.new()
	box_perfil.add_theme_constant_override("separation", 8)
	box_perfil.visible = false
	vbox.add_child(box_perfil)

	lbl_skins_cuenta = Label.new()
	lbl_skins_cuenta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_skins_cuenta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_skins_cuenta.add_theme_font_override("font", FUENTE_LILITA)
	lbl_skins_cuenta.add_theme_font_size_override("font_size", 15)
	lbl_skins_cuenta.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	box_perfil.add_child(lbl_skins_cuenta)

	var btn_sync: Button = Button.new()
	btn_sync.text = "🔄 SINCRONIZAR NUBE"
	btn_sync.add_theme_font_override("font", FUENTE_LILITA)
	btn_sync.pressed.connect(func() -> void:
		sincronizar_perfil()
		consultar_eventos_servidor()
	)
	box_perfil.add_child(btn_sync)

	var btn_logout: Button = Button.new()
	btn_logout.text = "CERRAR SESIÓN"
	btn_logout.add_theme_font_override("font", FUENTE_LILITA)
	btn_logout.pressed.connect(cerrar_sesion)
	box_perfil.add_child(btn_logout)

	var btn_cerrar_m: Button = Button.new()
	btn_cerrar_m.text = "CERRAR VENTANA"
	btn_cerrar_m.add_theme_font_override("font", FUENTE_LILITA)
	btn_cerrar_m.pressed.connect(func() -> void: modal_cuenta.visible = false)
	vbox.add_child(btn_cerrar_m)

	_actualizar_estado_ui_cuenta()

func _calcular_rango_queso() -> String:
	var cfg: ConfigFile = ConfigFile.new()
	var hist: float = 0.0
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		hist = float(cfg.get_value("estadisticas", "quesos_historicos", 0.0))
	if hist >= 1000000.0: return "Dios del Cheddar"
	elif hist >= 100000.0: return "Magnate Lacteo"
	elif hist >= 10000.0: return "Maestro Quesero"
	return "Aprendiz del Queso"

func _actualizar_estado_ui_cuenta() -> void:
	var conectado: bool = not access_token.is_empty() and not nombre_usuario.is_empty()
	if lbl_sala_hud != null:
		lbl_sala_hud.visible = not servidor_actual_id.is_empty()
		if btn_salir_sala_hud != null:
			btn_salir_sala_hud.visible = not servidor_actual_id.is_empty()
		lbl_sala_hud.text = "🌐 SALA: " + servidor_actual_id
	if btn_abrir_cuenta != null:
		btn_abrir_cuenta.text = ("👤 @" + nombre_usuario) if conectado else "👤 INICIAR SESIÓN"
	if box_formulario != null:
		box_formulario.visible = not conectado
	if box_perfil != null:
		box_perfil.visible = conectado
	if lbl_skins_cuenta != null and conectado:
		var lista_txt: String = ", ".join(skins_exclusivas) if not skins_exclusivas.is_empty() else "Ninguna todavía (¡canjea en eventos!)"
		lbl_skins_cuenta.text = "Conectado como @%s (%s)\nSkins Exclusivas permanentes:\n%s" % [nombre_usuario, _calcular_rango_queso(), lista_txt]

func _al_cambiar_escena() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var ruta: String = get_tree().current_scene.scene_file_path.to_lower()
	if lbl_sala_hud != null:
		lbl_sala_hud.visible = not servidor_actual_id.is_empty()
		if btn_salir_sala_hud != null:
			btn_salir_sala_hud.visible = not servidor_actual_id.is_empty()
		lbl_sala_hud.text = "🌐 SALA: " + servidor_actual_id
	if btn_abrir_cuenta != null:
		btn_abrir_cuenta.visible = ("menuprincipal.tscn" in ruta)
	if not ("menuprincipal.tscn" in ruta) and modal_cuenta != null:
		modal_cuenta.visible = false

func _guardar_sesion_local() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")
	cfg.set_value("cuenta", "access_token", access_token)
	cfg.set_value("cuenta", "refresh_token", refresh_token)
	cfg.set_value("cuenta", "user_id", user_id)
	cfg.set_value("cuenta", "nombre_usuario", nombre_usuario)
	cfg.set_value("cuenta", "skins_exclusivas", skins_exclusivas)
	cfg.set_value("cuenta", "eventos_canjeados", eventos_canjeados)
	cfg.save("user://partida.cfg")

func _cargar_sesion_local() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		access_token = str(cfg.get_value("cuenta", "access_token", ""))
		refresh_token = str(cfg.get_value("cuenta", "refresh_token", ""))
		user_id = str(cfg.get_value("cuenta", "user_id", ""))
		nombre_usuario = str(cfg.get_value("cuenta", "nombre_usuario", ""))
		var skins_local: Array = cfg.get_value("cuenta", "skins_exclusivas", []) as Array
		for s: Variant in skins_local:
			skins_exclusivas.append(str(s))
		var eventos_local: Array = cfg.get_value("cuenta", "eventos_canjeados", []) as Array
		for e: Variant in eventos_local:
			eventos_canjeados.append(int(e))

func _limpiar_evento_personalizado() -> void:
	if nodo_evento_personalizado != null and is_instance_valid(nodo_evento_personalizado):
		nodo_evento_personalizado.queue_free()
	nodo_evento_personalizado = null
	id_evento_personalizado_activo = -1

func _ejecutar_evento_personalizable(ev_id: int, codigo_fuente: String) -> void:
	if id_evento_personalizado_activo == ev_id and is_instance_valid(nodo_evento_personalizado):
		return
	_limpiar_evento_personalizado()
	if codigo_fuente.strip_edges().is_empty():
		return

	var script_dinamico := GDScript.new()
	script_dinamico.source_code = codigo_fuente
	var err: Error = script_dinamico.reload()
	if err != OK:
		print("[ERROR EVENTO PERSONALIZABLE #", ev_id, "] Error de compilación GDScript: ", err)
		push_warning("Error compilando Evento Personalizable #" + str(ev_id))
		return

	var instancia := Node.new()
	instancia.name = "EventoPersonalizable_%d" % ev_id
	instancia.set_script(script_dinamico)
	add_child(instancia)
	nodo_evento_personalizado = instancia
	id_evento_personalizado_activo = ev_id

	if instancia.has_method("iniciar_evento"):
		instancia.call("iniciar_evento", get_tree().current_scene, self)
