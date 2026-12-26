extends Node

const SUPABASE_HOST: String = "sfhieydlysbepspgitdd.supabase.co"
const SUPABASE_KEY: String = "sb_publishable_VOgQwV8huQtagh1XUS8QBQ_A7pkvC2Q"
const TEX_QUESO: Texture2D = preload("res://texturas/queso_principal.png")
const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")

const MAX_JUGADORES_SALA: int = 4
const PALABRAS_PROHIBIDAS: Array[String] = [
	"puto", "puta", "mierda", "cabron", "pendejo", "idiota", "estupido",
	"imbecil", "verga", "culo", "marica", "maricon", "joder", "coño",
	"hijueputa", "malparido", "zorra", "perra", "bitch", "fuck", "shit", "asshole"
]

var ws: WebSocketPeer = WebSocketPeer.new()
var sala_conectada: String = ""
var canal_unido: bool = false
var ref_contador: int = 1
var timer_heartbeat: float = 0.0
var timer_sync_pos: float = 0.0
var timer_sanciones: float = 0.0

var es_admin_local: bool = false
var silenciado_hasta: String = ""
var motivo_silencio: String = ""

# { "@usuario": { "pos": Vector2, "target_pos": Vector2, "accion": String, "quesos": float, "color": Color, "ultimo_ping": float, "clic_anim": float } }
var jugadores_remotos: Dictionary = {}

var capa_multi: CanvasLayer
var lienzo_sala: Control
var panel_chat: PanelContainer
var lbl_jugadores_online: Label
var historial_chat: RichTextLabel
var input_chat: LineEdit
var btn_enviar_chat: Button
var btn_toggle_chat: Button
var chat_minimizado: bool = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if not sala_conectada.is_empty():
			desconectar_de_sala()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir_ui_sala()

func _obtener_mi_usuario_crudo() -> String:
	var gce: Node = get_node_or_null("/root/GestorCuentasEventos")
	if gce != null:
		var u: String = str(gce.get("nombre_usuario")).strip_edges().to_lower()
		if not u.is_empty():
			return u
	return "invitado" + str(OS.get_process_id() % 900 + 100)

func _obtener_mi_nombre() -> String:
	return "@" + _obtener_mi_usuario_crudo()

func _obtener_mis_quesos_locales() -> float:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		return float(cfg.get_value("progreso", "quesos", 0.0))
	return 0.0

func _obtener_mi_accion_actual() -> String:
	if get_tree().paused:
		return "En Pausa"
	var escena: Node = get_tree().current_scene
	if escena == null:
		return "Jugando"
	var ruta: String = escena.scene_file_path.to_lower()
	if "pacman" in ruta: return "Pac-Man"
	elif "sonic" in ruta: return "Sonic"
	elif "flappy" in ruta: return "Flappy"
	elif "torre_quesos" in ruta: return "Torre"
	elif "atrapar_quesos" in ruta: return "Atrapar"
	elif "memoria_quesos" in ruta: return "Memoria"
	elif "minijuegos.tscn" in ruta: return "Minijuegos"
	elif "servidores.tscn" in ruta: return "Salas"
	return "Clics"

func conectar_a_sala(id_sala: String) -> void:
	if sala_conectada == id_sala and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		return
	desconectar_de_sala()
	if id_sala.is_empty():
		return

	sala_conectada = id_sala
	canal_unido = false
	jugadores_remotos.clear()
	if historial_chat != null:
		historial_chat.clear()
		historial_chat.append_text("[color=#ffcf33]Conectado a sala %s (Max. 4 jugadores)[/color]\n" % id_sala)

	var url_ws: String = "wss://%s/realtime/v1/websocket?apikey=%s&vsn=1.0.0" % [SUPABASE_HOST, SUPABASE_KEY]
	ws.connect_to_url(url_ws)
	_actualizar_aforo_db(id_sala, 1)
	_cargar_mensajes_chat_inicial()
	_verificar_rol_y_sanciones()

func desconectar_de_sala() -> void:
	if not sala_conectada.is_empty():
		_actualizar_aforo_db(sala_conectada, -1)
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN or ws.get_ready_state() == WebSocketPeer.STATE_CONNECTING:
		ws.close()
	sala_conectada = ""
	canal_unido = false
	jugadores_remotos.clear()
	if panel_chat != null:
		panel_chat.visible = false
	if lienzo_sala != null:
		lienzo_sala.queue_redraw()

func _actualizar_aforo_db(id_sala: String, delta_jug: int) -> void:
	var gce: Node = get_node_or_null("/root/GestorCuentasEventos")
	if gce == null:
		return
	var http: HTTPRequest = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r: int, _c: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		http.queue_free()
	)
	var body: String = JSON.stringify({ "p_servidor_id": id_sala, "p_delta": delta_jug })
	http.request("https://%s/rest/v1/rpc/cambiar_aforo_servidor" % SUPABASE_HOST, gce.call("_headers_auth"), HTTPClient.METHOD_POST, body)

func _verificar_rol_y_sanciones() -> void:
	var gce: Node = get_node_or_null("/root/GestorCuentasEventos")
	if gce == null:
		return
	var u_crudo: String = _obtener_mi_usuario_crudo()
	var uid: String = str(gce.get("user_id"))

	# 1. Verificar si soy Admin
	if not uid.is_empty():
		var http_adm: HTTPRequest = HTTPRequest.new()
		add_child(http_adm)
		http_adm.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, resp_body: PackedByteArray) -> void:
			http_adm.queue_free()
			var arr_var: Variant = JSON.parse_string(resp_body.get_string_from_utf8())
			if code >= 200 and code < 300 and typeof(arr_var) == TYPE_ARRAY:
				var arr: Array = arr_var as Array
				if not arr.is_empty() and typeof(arr[0]) == TYPE_DICTIONARY:
					es_admin_local = bool((arr[0] as Dictionary).get("es_admin", false))
		)
		http_adm.request("https://%s/rest/v1/perfiles_jugadores?id=eq.%s&select=es_admin" % [SUPABASE_HOST, uid], gce.call("_headers_auth"), HTTPClient.METHOD_GET)

	# 2. Verificar si tengo Baneo o Silencio activo
	var ahora_iso: String = Time.get_datetime_string_from_system(true) + "Z"
	var http_san: HTTPRequest = HTTPRequest.new()
	add_child(http_san)
	http_san.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, resp_body: PackedByteArray) -> void:
		http_san.queue_free()
		var arr_var: Variant = JSON.parse_string(resp_body.get_string_from_utf8())
		silenciado_hasta = ""
		motivo_silencio = ""
		if code >= 200 and code < 300 and typeof(arr_var) == TYPE_ARRAY:
			var arr: Array = arr_var as Array
			for s: Variant in arr:
				if typeof(s) != TYPE_DICTIONARY:
					continue
				var sd: Dictionary = s as Dictionary
				var tipo_s: String = str(sd.get("tipo", ""))
				if tipo_s == "ban":
					gce.set("servidor_actual_id", "")
					desconectar_de_sala()
					get_tree().change_scene_to_file("res://esenas/servidores.tscn")
					return
				elif tipo_s == "mute":
					silenciado_hasta = str(sd.get("expira_en", ""))
					motivo_silencio = str(sd.get("motivo", "Silenciado por Admin"))
	)
	var url_s: String = "https://%s/rest/v1/sanciones_usuarios?usuario_objetivo=eq.%s&activa=eq.true&expira_en=gt.%s&order=id.desc" % [
		SUPABASE_HOST, u_crudo, ahora_iso
	]
	http_san.request(url_s, gce.call("_headers_auth"), HTTPClient.METHOD_GET)

func _process(delta: float) -> void:
	var gce: Node = get_node_or_null("/root/GestorCuentasEventos")
	var sala_objetivo: String = str(gce.get("servidor_actual_id")) if gce != null else ""

	if sala_objetivo != sala_conectada:
		if sala_objetivo.is_empty():
			desconectar_de_sala()
		else:
			conectar_a_sala(sala_objetivo)

	if sala_conectada.is_empty():
		return

	if panel_chat != null:
		panel_chat.visible = true

	timer_sanciones += delta
	if timer_sanciones >= 12.0:
		timer_sanciones = 0.0
		_verificar_rol_y_sanciones()

	ws.poll()
	var estado: WebSocketPeer.State = ws.get_ready_state()

	if estado == WebSocketPeer.STATE_OPEN:
		if not canal_unido:
			canal_unido = true
			_enviar_trama_ws("realtime:sala_" + sala_conectada, "phx_join", {
				"config": { "broadcast": { "self": false } }
			})

		while ws.get_available_packet_count() > 0:
			var pkt: String = ws.get_packet().get_string_from_utf8()
			_procesar_mensaje_ws(pkt)

		timer_heartbeat += delta
		if timer_heartbeat >= 25.0:
			timer_heartbeat = 0.0
			_enviar_trama_ws("phoenix", "heartbeat", {})

		timer_sync_pos += delta
		if timer_sync_pos >= 0.08:
			timer_sync_pos = 0.0
			var vp_size: Vector2 = get_viewport().get_visible_rect().size
			var mpos: Vector2 = get_viewport().get_mouse_position()
			var norm_pos: Vector2 = Vector2(
				clampf(mpos.x / maxf(vp_size.x, 1.0), 0.0, 1.0),
				clampf(mpos.y / maxf(vp_size.y, 1.0), 0.0, 1.0)
			)
			_enviar_broadcast("cursor_estado", {
				"usuario": _obtener_mi_nombre(),
				"nx": norm_pos.x,
				"ny": norm_pos.y,
				"accion": _obtener_mi_accion_actual(),
				"quesos": _obtener_mis_quesos_locales()
			})

	var ahora_s: float = Time.get_ticks_msec() * 0.001
	var nombres_activos: Array[String] = [_obtener_mi_nombre() + (" [ADMIN]" if es_admin_local else "")]
	for u: Variant in jugadores_remotos.keys():
		var info: Dictionary = jugadores_remotos[u] as Dictionary
		if ahora_s - float(info.get("ultimo_ping", 0.0)) > 6.5:
			jugadores_remotos.erase(u)
			continue
		info["pos"] = (info["pos"] as Vector2).lerp(info["target_pos"] as Vector2, minf(delta * 16.0, 1.0))
		info["clic_anim"] = maxf(float(info.get("clic_anim", 0.0)) - delta * 3.0, 0.0)
		nombres_activos.append(str(u))

	if lbl_jugadores_online != null:
		lbl_jugadores_online.text = "SALA (%d/%d): %s" % [nombres_activos.size(), MAX_JUGADORES_SALA, ", ".join(nombres_activos)]

	if lienzo_sala != null:
		lienzo_sala.queue_redraw()

func _input(event: InputEvent) -> void:
	if sala_conectada.is_empty() or not canal_unido:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_enviar_broadcast("clic_queso", {
				"usuario": _obtener_mi_nombre(),
				"quesos": _obtener_mis_quesos_locales()
			})

func _enviar_trama_ws(topic: String, event_name: String, payload: Dictionary) -> void:
	if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	ref_contador += 1
	var msg: String = JSON.stringify({
		"topic": topic,
		"event": event_name,
		"payload": payload,
		"ref": str(ref_contador)
	})
	ws.send_text(msg)

func _enviar_broadcast(evento_usuario: String, datos: Dictionary) -> void:
	_enviar_trama_ws("realtime:sala_" + sala_conectada, "broadcast", {
		"type": "broadcast",
		"event": evento_usuario,
		"payload": datos
	})

func _procesar_mensaje_ws(raw: String) -> void:
	var data: Variant = JSON.parse_string(raw)
	if typeof(data) != TYPE_DICTIONARY:
		return
	var d: Dictionary = data as Dictionary
	if str(d.get("event", "")) != "broadcast":
		return
	var payload: Dictionary = d.get("payload", {}) as Dictionary if typeof(d.get("payload")) == TYPE_DICTIONARY else {}
	var ev_tipo: String = str(payload.get("event", ""))
	var datos: Dictionary = payload.get("payload", {}) as Dictionary if typeof(payload.get("payload")) == TYPE_DICTIONARY else {}
	var usuario: String = str(datos.get("usuario", ""))
	if usuario.is_empty() or usuario == _obtener_mi_nombre():
		return

	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	if ev_tipo == "cursor_estado":
		if not jugadores_remotos.has(usuario) and jugadores_remotos.size() >= (MAX_JUGADORES_SALA - 1):
			return
		var dest: Vector2 = Vector2(float(datos.get("nx", 0.5)) * vp_size.x, float(datos.get("ny", 0.5)) * vp_size.y)
		if not jugadores_remotos.has(usuario):
			var hue: float = fmod(float(abs(usuario.hash())) * 0.17, 1.0)
			jugadores_remotos[usuario] = {
				"pos": dest,
				"target_pos": dest,
				"accion": str(datos.get("accion", "Jugando")),
				"quesos": float(datos.get("quesos", 0.0)),
				"color": Color.from_hsv(hue, 0.78, 1.0),
				"ultimo_ping": Time.get_ticks_msec() * 0.001,
				"clic_anim": 0.0
			}
		else:
			var info: Dictionary = jugadores_remotos[usuario] as Dictionary
			info["target_pos"] = dest
			info["accion"] = str(datos.get("accion", "Jugando"))
			info["quesos"] = float(datos.get("quesos", info.get("quesos", 0.0)))
			info["ultimo_ping"] = Time.get_ticks_msec() * 0.001
	elif ev_tipo == "clic_queso":
		if jugadores_remotos.has(usuario):
			var info_c: Dictionary = jugadores_remotos[usuario] as Dictionary
			info_c["clic_anim"] = 1.0
			info_c["quesos"] = float(datos.get("quesos", info_c.get("quesos", 0.0)))
	elif ev_tipo == "chat_mensaje":
		var texto: String = _moderar_texto(str(datos.get("mensaje", "")))
		_agregar_linea_chat(usuario, texto)
	elif ev_tipo == "sancion_aplicada":
		var obj: String = str(datos.get("objetivo", "")).to_lower()
		var tipo_s: String = str(datos.get("tipo", ""))
		var mins: int = int(datos.get("minutos", 5))
		var mot: String = str(datos.get("motivo", "Moderacion"))
		_agregar_linea_chat("[SISTEMA]", "@%s recibio %s por %d min (%s)" % [obj, tipo_s.to_upper(), mins, mot])
		if obj == _obtener_mi_usuario_crudo():
			_verificar_rol_y_sanciones()

# ==============================================================================
# MODERACION BASICA DE CHAT (NUMEROS Y MALAS PALABRAS) + COMANDOS ADMIN
# ==============================================================================
func _moderar_texto(texto: String) -> String:
	var resultado: String = texto
	var rx_num: RegEx = RegEx.new()
	rx_num.compile("\\d{4,}")
	resultado = rx_num.sub(resultado, "[###]", true)

	for palabra: String in PALABRAS_PROHIBIDAS:
		var rx_pal: RegEx = RegEx.new()
		rx_pal.compile("(?i)\\b" + palabra + "\\b")
		resultado = rx_pal.sub(resultado, "*".repeat(palabra.length()), true)
	return resultado

func enviar_mensaje_chat(texto_raw: String) -> void:
	var txt: String = texto_raw.strip_edges()
	if txt.is_empty() or sala_conectada.is_empty():
		return
	if input_chat != null:
		input_chat.text = ""

	if es_admin_local and (txt.begins_with("/ban ") or txt.begins_with("/mute ")):
		var partes: PackedStringArray = txt.split(" ", false, 3)
		if partes.size() >= 3:
			var tipo_cmd: String = "ban" if partes[0] == "/ban" else "mute"
			var objetivo: String = partes[1].replace("@", "").to_lower()
			var mins: int = maxi(1, int(partes[2]))
			var motivo: String = partes[3] if partes.size() >= 4 else "Moderacion Admin"
			_ejecutar_sancion_desde_chat(objetivo, tipo_cmd, mins, motivo)
		else:
			_agregar_linea_chat("[ADMIN]", "Uso: /ban @usuario minutos motivo  o  /mute @usuario minutos motivo")
		return

	if not silenciado_hasta.is_empty():
		_agregar_linea_chat("[SILENCIADO]", "No puedes hablar hasta %s (%s)" % [silenciado_hasta, motivo_silencio])
		return

	var texto_limpio: String = _moderar_texto(txt)
	var yo: String = _obtener_mi_nombre() + (" [ADMIN]" if es_admin_local else "")
	_agregar_linea_chat(yo, texto_limpio)
	_enviar_broadcast("chat_mensaje", { "usuario": yo, "mensaje": texto_limpio })

	var gce: Node = get_node_or_null("/root/GestorCuentasEventos")
	if gce != null:
		var http: HTTPRequest = HTTPRequest.new()
		add_child(http)
		http.request_completed.connect(func(_r: int, _c: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
			http.queue_free()
		)
		var body: String = JSON.stringify({
			"servidor_id": sala_conectada,
			"usuario": yo,
			"mensaje": texto_limpio
		})
		http.request("https://%s/rest/v1/chat_salas" % SUPABASE_HOST, gce.call("_headers_auth"), HTTPClient.METHOD_POST, body)

func _ejecutar_sancion_desde_chat(objetivo: String, tipo: String, minutos: int, motivo: String) -> void:
	var gce: Node = get_node_or_null("/root/GestorCuentasEventos")
	if gce == null:
		return
	var http: HTTPRequest = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, resp_body: PackedByteArray) -> void:
		http.queue_free()
		var resp_var: Variant = JSON.parse_string(resp_body.get_string_from_utf8())
		if code >= 200 and code < 300 and typeof(resp_var) == TYPE_DICTIONARY:
			var resp: Dictionary = resp_var as Dictionary
			if bool(resp.get("ok", false)):
				_agregar_linea_chat("[ADMIN]", str(resp.get("mensaje", "Sancion aplicada")))
				_enviar_broadcast("sancion_aplicada", {
					"usuario": _obtener_mi_nombre(),
					"objetivo": objetivo,
					"tipo": tipo,
					"minutos": minutos,
					"motivo": motivo
				})
				return
		_agregar_linea_chat("[ERROR]", "No se pudo aplicar la sancion.")
	)
	var body: String = JSON.stringify({
		"p_usuario": objetivo,
		"p_tipo": tipo,
		"p_minutos": minutos,
		"p_motivo": motivo
	})
	http.request("https://%s/rest/v1/rpc/aplicar_sancion_admin" % SUPABASE_HOST, gce.call("_headers_auth"), HTTPClient.METHOD_POST, body)

func _cargar_mensajes_chat_inicial() -> void:
	var gce: Node = get_node_or_null("/root/GestorCuentasEventos")
	if gce == null or sala_conectada.is_empty():
		return
	var http: HTTPRequest = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, resp_body: PackedByteArray) -> void:
		http.queue_free()
		var arr_var: Variant = JSON.parse_string(resp_body.get_string_from_utf8())
		if code >= 200 and code < 300 and typeof(arr_var) == TYPE_ARRAY:
			var arr: Array = arr_var as Array
			arr.reverse()
			for m: Variant in arr:
				if typeof(m) == TYPE_DICTIONARY:
					var md: Dictionary = m as Dictionary
					_agregar_linea_chat(str(md.get("usuario", "")), _moderar_texto(str(md.get("mensaje", ""))))
	)
	var url: String = "https://%s/rest/v1/chat_salas?servidor_id=eq.%s&order=id.desc&limit=12" % [SUPABASE_HOST, sala_conectada]
	http.request(url, gce.call("_headers_auth"), HTTPClient.METHOD_GET)

func _agregar_linea_chat(usuario: String, mensaje: String) -> void:
	if historial_chat == null:
		return
	var msg_seguro: String = mensaje.replace("[", "(").replace("]", ")")
	historial_chat.append_text("[color=#ffe066][b]%s:[/b][/color] %s\n" % [usuario, msg_seguro])

# ==============================================================================
# DIBUJO DE LOS QUESOS DE COMPAÑEROS DE SALA + CURSORES EN VIVO
# ==============================================================================
func _dibujar_sala_en_vivo() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var idx_queso: int = 0
	for u: Variant in jugadores_remotos.keys():
		var info: Dictionary = jugadores_remotos[u] as Dictionary
		var pos: Vector2 = info["pos"] as Vector2
		var col: Color = info["color"] as Color
		var accion: String = str(info.get("accion", ""))
		var quesos_otro: int = int(info.get("quesos", 0))
		var anim: float = float(info.get("clic_anim", 0.0))

		# 1. Dibujar el Queso en vivo del compañero en la columna derecha (hasta 3 compañeros)
		var q_centro: Vector2 = Vector2(vp.x - 86.0, 125.0 + float(idx_queso) * 128.0)
		var escala_q: float = 1.0 + anim * 0.28
		var tam_q: float = 64.0 * escala_q
		lienzo_sala.draw_circle(q_centro, 44.0, Color(0.14, 0.07, 0.02, 0.78))
		lienzo_sala.draw_arc(q_centro, 44.0, 0.0, TAU, 28, col, 3.0)
		lienzo_sala.draw_texture_rect(TEX_QUESO, Rect2(q_centro - Vector2(tam_q * 0.5, tam_q * 0.5), Vector2(tam_q, tam_q)), false)
		if anim > 0.05:
			lienzo_sala.draw_string(FUENTE_LILITA, q_centro + Vector2(-22.0, -36.0 - (1.0 - anim) * 18.0), "+1", HORIZONTAL_ALIGNMENT_CENTER, 50.0, 16, Color(1.0, 0.94, 0.25, anim))
		var lbl_q_user: String = "%s" % str(u)
		var lbl_q_cant: String = "Q: %d" % quesos_otro
		lienzo_sala.draw_string(FUENTE_LILITA, q_centro + Vector2(-55.0, 56.0), lbl_q_user, HORIZONTAL_ALIGNMENT_CENTER, 110.0, 13, col.lightened(0.25))
		lienzo_sala.draw_string(FUENTE_LILITA, q_centro + Vector2(-55.0, 72.0), lbl_q_cant, HORIZONTAL_ALIGNMENT_CENTER, 110.0, 13, Color(1.0, 0.95, 0.75))
		idx_queso += 1

		# 2. Dibujar el cursor y actividad del compañero en tiempo real
		if anim > 0.01:
			var radio_onda: float = 14.0 + (1.0 - anim) * 32.0
			lienzo_sala.draw_arc(pos, radio_onda, 0.0, TAU, 24, Color(1.0, 0.90, 0.20, anim), 3.0)
		var pts: PackedVector2Array = PackedVector2Array([
			pos,
			pos + Vector2(0.0, 22.0),
			pos + Vector2(6.0, 17.0),
			pos + Vector2(15.0, 16.0)
		])
		lienzo_sala.draw_colored_polygon(pts, col)
		var etiqueta: String = "%s - %s" % [str(u), accion]
		var pos_lbl: Vector2 = pos + Vector2(18.0, 22.0)
		var ancho_caja: float = float(etiqueta.length()) * 7.8 + 14.0
		lienzo_sala.draw_rect(Rect2(pos_lbl - Vector2(6.0, 15.0), Vector2(ancho_caja, 22.0)), Color(0.10, 0.05, 0.01, 0.82))
		lienzo_sala.draw_string(FUENTE_LILITA, pos_lbl, etiqueta, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col.lightened(0.25))

func _construir_ui_sala() -> void:
	capa_multi = CanvasLayer.new()
	capa_multi.layer = 62
	add_child(capa_multi)

	lienzo_sala = Control.new()
	lienzo_sala.set_anchors_preset(Control.PRESET_FULL_RECT)
	lienzo_sala.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo_sala.draw.connect(_dibujar_sala_en_vivo)
	capa_multi.add_child(lienzo_sala)

	panel_chat = PanelContainer.new()
	panel_chat.anchor_top = 1.0
	panel_chat.anchor_bottom = 1.0
	panel_chat.offset_left = 14.0
	panel_chat.offset_top = -250.0
	panel_chat.offset_right = 385.0
	panel_chat.offset_bottom = -56.0
	panel_chat.visible = false
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.07, 0.02, 0.86)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(1.0, 0.82, 0.20, 0.85)
	sb.corner_radius_top_left = 12
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12
	sb.corner_radius_bottom_right = 12
	panel_chat.add_theme_stylebox_override("panel", sb)
	capa_multi.add_child(panel_chat)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel_chat.add_child(vbox)

	var h_top: HBoxContainer = HBoxContainer.new()
	vbox.add_child(h_top)

	lbl_jugadores_online = Label.new()
	lbl_jugadores_online.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_jugadores_online.text = "SALA (1/4)"
	lbl_jugadores_online.add_theme_font_override("font", FUENTE_LILITA)
	lbl_jugadores_online.add_theme_font_size_override("font_size", 13)
	lbl_jugadores_online.add_theme_color_override("font_color", Color(0.45, 0.98, 0.65))
	h_top.add_child(lbl_jugadores_online)

	btn_toggle_chat = Button.new()
	btn_toggle_chat.text = "-"
	btn_toggle_chat.custom_minimum_size = Vector2(28.0, 22.0)
	btn_toggle_chat.focus_mode = Control.FOCUS_NONE
	btn_toggle_chat.pressed.connect(func() -> void:
		chat_minimizado = not chat_minimizado
		historial_chat.visible = not chat_minimizado
		(input_chat.get_parent() as CanvasItem).visible = not chat_minimizado
		btn_toggle_chat.text = "+" if chat_minimizado else "-"
		panel_chat.offset_top = -94.0 if chat_minimizado else -250.0
	)
	h_top.add_child(btn_toggle_chat)

	historial_chat = RichTextLabel.new()
	historial_chat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	historial_chat.bbcode_enabled = true
	historial_chat.scroll_following = true
	historial_chat.add_theme_font_override("normal_font", FUENTE_LILITA)
	historial_chat.add_theme_font_size_override("normal_font_size", 13)
	vbox.add_child(historial_chat)

	var h_input: HBoxContainer = HBoxContainer.new()
	h_input.add_theme_constant_override("separation", 4)
	vbox.add_child(h_input)

	input_chat = LineEdit.new()
	input_chat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_chat.placeholder_text = "Chat (o /ban @user min)..."
	input_chat.add_theme_font_override("font", FUENTE_LILITA)
	input_chat.add_theme_font_size_override("font_size", 13)
	input_chat.text_submitted.connect(enviar_mensaje_chat)
	h_input.add_child(input_chat)

	btn_enviar_chat = Button.new()
	btn_enviar_chat.text = "Enviar"
	btn_enviar_chat.focus_mode = Control.FOCUS_NONE
	btn_enviar_chat.pressed.connect(func() -> void: enviar_mensaje_chat(input_chat.text))
	h_input.add_child(btn_enviar_chat)
