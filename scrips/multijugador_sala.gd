extends Node

const SUPABASE_HOST: String = "sfhieydlysbepspgitdd.supabase.co"
const SUPABASE_KEY: String = "sb_publishable_VOgQwV8huQtagh1XUS8QBQ_A7pkvC2Q"
const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")

var ws: WebSocketPeer = WebSocketPeer.new()
var sala_conectada: String = ""
var canal_unido: bool = false
var ref_contador: int = 1
var timer_heartbeat: float = 0.0
var timer_sync_pos: float = 0.0
var timer_chat_poll: float = 0.0
var ultimo_id_chat: int = 0

# Diccionario de jugadores remotos: { "nombre_usuario": { "pos": Vector2, "target_pos": Vector2, "accion": String, "color": Color, "ultimo_ping": float, "clic_anim": float } }
var jugadores_remotos: Dictionary = {}

# UI de Cursores Remotos y Chat de Sala
var capa_multi: CanvasLayer
var lienzo_cursores: Control
var panel_chat: PanelContainer
var lbl_jugadores_online: Label
var historial_chat: RichTextLabel
var input_chat: LineEdit
var btn_enviar_chat: Button
var btn_toggle_chat: Button
var chat_minimizado: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir_ui_sala()

func _obtener_mi_nombre() -> String:
	var gce: Node = get_node_or_null("/root/GestorCuentasEventos")
	if gce != null:
		var u: String = str(gce.get("nombre_usuario"))
		if not u.is_empty():
			return "@" + u
	return "@Invitado_" + str(OS.get_process_id() % 900 + 100)

func _obtener_mi_accion_actual() -> String:
	if get_tree().paused:
		return "⏸ En Pausa"
	var escena: Node = get_tree().current_scene
	if escena == null:
		return "🧀 Jugando"
	var ruta: String = escena.scene_file_path.to_lower()
	if "pacman" in ruta: return "👾 Jugando Pac-Man"
	elif "sonic" in ruta: return "💨 Corriendo en Sonic"
	elif "flappy" in ruta: return "🐦 Volando en Flappy"
	elif "torre_quesos" in ruta: return "🧀 Apilando Torre"
	elif "atrapar_quesos" in ruta: return "🧺 Atrapando Quesos"
	elif "memoria_quesos" in ruta: return "🃏 Memoria de Quesos"
	elif "minijuegos.tscn" in ruta: return "🎮 Eligiendo Minijuego"
	elif "servidores.tscn" in ruta: return "🌐 Viendo Salas"
	return "🧀 Haciendo Clics"

func conectar_a_sala(id_sala: String) -> void:
	if sala_conectada == id_sala and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		return
	desconectar_de_sala()
	if id_sala.is_empty():
		return

	sala_conectada = id_sala
	canal_unido = false
	jugadores_remotos.clear()
	ultimo_id_chat = 0
	if historial_chat != null:
		historial_chat.clear()
		historial_chat.append_text("[color=#ffcf33]Conectado a la sala %s...[/color]\n" % id_sala)

	var url_ws: String = "wss://%s/realtime/v1/websocket?apikey=%s&vsn=1.0.0" % [SUPABASE_HOST, SUPABASE_KEY]
	ws.connect_to_url(url_ws)
	_actualizar_aforo_db(id_sala, 1)
	_cargar_mensajes_chat_inicial()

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
	if lienzo_cursores != null:
		lienzo_cursores.queue_redraw()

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

		# Heartbeat cada 25 segundos para mantener viva la conexión Realtime
		timer_heartbeat += delta
		if timer_heartbeat >= 25.0:
			timer_heartbeat = 0.0
			_enviar_trama_ws("phoenix", "heartbeat", {})

		# Enviar mi posición de ratón y qué estoy haciendo cada 0.08s (~12 veces por segundo)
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
				"accion": _obtener_mi_accion_actual()
			})

	# Suavizar movimiento de cursores remotos y limpiar inactivos (> 6.5 segundos sin señal)
	var ahora_s: float = Time.get_ticks_msec() * 0.001
	var nombres_activos: Array[String] = [_obtener_mi_nombre()]
	for u: Variant in jugadores_remotos.keys():
		var info: Dictionary = jugadores_remotos[u] as Dictionary
		if ahora_s - float(info.get("ultimo_ping", 0.0)) > 6.5:
			jugadores_remotos.erase(u)
			continue
		info["pos"] = (info["pos"] as Vector2).lerp(info["target_pos"] as Vector2, minf(delta * 16.0, 1.0))
		info["clic_anim"] = maxf(float(info.get("clic_anim", 0.0)) - delta * 3.0, 0.0)
		nombres_activos.append(str(u))

	if lbl_jugadores_online != null:
		lbl_jugadores_online.text = "👥 EN SALA (%d): %s" % [nombres_activos.size(), ", ".join(nombres_activos)]

	if lienzo_cursores != null:
		lienzo_cursores.queue_redraw()

func _input(event: InputEvent) -> void:
	if sala_conectada.is_empty() or not canal_unido:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_enviar_broadcast("clic_queso", { "usuario": _obtener_mi_nombre() })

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
		var dest: Vector2 = Vector2(float(datos.get("nx", 0.5)) * vp_size.x, float(datos.get("ny", 0.5)) * vp_size.y)
		if not jugadores_remotos.has(usuario):
			var hue: float = fmod(float(abs(usuario.hash())) * 0.17, 1.0)
			jugadores_remotos[usuario] = {
				"pos": dest,
				"target_pos": dest,
				"accion": str(datos.get("accion", "🧀 Jugando")),
				"color": Color.from_hsv(hue, 0.78, 1.0),
				"ultimo_ping": Time.get_ticks_msec() * 0.001,
				"clic_anim": 0.0
			}
		else:
			var info: Dictionary = jugadores_remotos[usuario] as Dictionary
			info["target_pos"] = dest
			info["accion"] = str(datos.get("accion", "🧀 Jugando"))
			info["ultimo_ping"] = Time.get_ticks_msec() * 0.001
	elif ev_tipo == "clic_queso":
		if jugadores_remotos.has(usuario):
			(jugadores_remotos[usuario] as Dictionary)["clic_anim"] = 1.0
	elif ev_tipo == "chat_mensaje":
		var texto: String = str(datos.get("mensaje", ""))
		_agregar_linea_chat(usuario, texto)

# ==============================================================================
# CHAT EN VIVO DE LA SALA (REALTIME + RESPALDO EN TABLA chat_salas)
# ==============================================================================
func enviar_mensaje_chat(texto_raw: String) -> void:
	var txt: String = texto_raw.strip_edges()
	if txt.is_empty() or sala_conectada.is_empty():
		return
	var yo: String = _obtener_mi_nombre()
	_agregar_linea_chat(yo, txt)
	_enviar_broadcast("chat_mensaje", { "usuario": yo, "mensaje": txt })

	if input_chat != null:
		input_chat.text = ""

	# Guardar también en Supabase chat_salas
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
			"mensaje": txt
		})
		http.request("https://%s/rest/v1/chat_salas" % SUPABASE_HOST, gce.call("_headers_auth"), HTTPClient.METHOD_POST, body)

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
					_agregar_linea_chat(str(md.get("usuario", "")), str(md.get("mensaje", "")))
	)
	var url: String = "https://%s/rest/v1/chat_salas?servidor_id=eq.%s&order=id.desc&limit=12" % [SUPABASE_HOST, sala_conectada]
	http.request(url, gce.call("_headers_auth"), HTTPClient.METHOD_GET)

func _agregar_linea_chat(usuario: String, mensaje: String) -> void:
	if historial_chat == null:
		return
	var msg_seguro: String = mensaje.replace("[", "(").replace("]", ")")
	historial_chat.append_text("[color=#ffe066][b]%s:[/b][/color] %s\n" % [usuario, msg_seguro])

# ==============================================================================
# DIBUJO DE CURSORES REMOTOS Y PANEL DE CHAT EN PANTALLA
# ==============================================================================
func _dibujar_cursores() -> void:
	for u: Variant in jugadores_remotos.keys():
		var info: Dictionary = jugadores_remotos[u] as Dictionary
		var pos: Vector2 = info["pos"] as Vector2
		var col: Color = info["color"] as Color
		var accion: String = str(info.get("accion", ""))
		var anim: float = float(info.get("clic_anim", 0.0))

		# Onda dorada cuando el otro jugador hace clic
		if anim > 0.01:
			var radio_onda: float = 14.0 + (1.0 - anim) * 32.0
			lienzo_cursores.draw_arc(pos, radio_onda, 0.0, TAU, 24, Color(1.0, 0.90, 0.20, anim), 3.0)
			lienzo_cursores.draw_string(FUENTE_LILITA, pos + Vector2(18.0, -14.0 - (1.0 - anim) * 18.0), "+1 🧀", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.92, 0.25, anim))

		# Flecha del cursor del otro jugador
		var pts: PackedVector2Array = PackedVector2Array([
			pos,
			pos + Vector2(0.0, 22.0),
			pos + Vector2(6.0, 17.0),
			pos + Vector2(15.0, 16.0)
		])
		lienzo_cursores.draw_colored_polygon(pts, col)
		lienzo_cursores.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color.BLACK, 2.0)

		# Etiqueta con su nombre y qué está haciendo ahora mismo
		var etiqueta: String = "%s • %s" % [str(u), accion]
		var pos_lbl: Vector2 = pos + Vector2(18.0, 22.0)
		var ancho_caja: float = float(etiqueta.length()) * 7.8 + 14.0
		lienzo_cursores.draw_rect(Rect2(pos_lbl - Vector2(6.0, 15.0), Vector2(ancho_caja, 22.0)), Color(0.10, 0.05, 0.01, 0.82))
		lienzo_cursores.draw_string(FUENTE_LILITA, pos_lbl, etiqueta, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col.lightened(0.25))

func _construir_ui_sala() -> void:
	capa_multi = CanvasLayer.new()
	capa_multi.layer = 62
	add_child(capa_multi)

	lienzo_cursores = Control.new()
	lienzo_cursores.set_anchors_preset(Control.PRESET_FULL_RECT)
	lienzo_cursores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo_cursores.draw.connect(_dibujar_cursores)
	capa_multi.add_child(lienzo_cursores)

	panel_chat = PanelContainer.new()
	panel_chat.anchor_top = 1.0
	panel_chat.anchor_bottom = 1.0
	panel_chat.offset_left = 14.0
	panel_chat.offset_top = -250.0
	panel_chat.offset_right = 375.0
	panel_chat.offset_bottom = -56.0
	panel_chat.visible = false
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.07, 0.02, 0.84)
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
	lbl_jugadores_online.text = "👥 EN SALA (1)"
	lbl_jugadores_online.add_theme_font_override("font", FUENTE_LILITA)
	lbl_jugadores_online.add_theme_font_size_override("font_size", 13)
	lbl_jugadores_online.add_theme_color_override("font_color", Color(0.45, 0.98, 0.65))
	h_top.add_child(lbl_jugadores_online)

	btn_toggle_chat = Button.new()
	btn_toggle_chat.text = "—"
	btn_toggle_chat.custom_minimum_size = Vector2(28.0, 22.0)
	btn_toggle_chat.focus_mode = Control.FOCUS_NONE
	btn_toggle_chat.pressed.connect(func() -> void:
		chat_minimizado = not chat_minimizado
		historial_chat.visible = not chat_minimizado
		(input_chat.get_parent() as CanvasItem).visible = not chat_minimizado
		btn_toggle_chat.text = "+" if chat_minimizado else "—"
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
	input_chat.placeholder_text = "Escribe en el chat..."
	input_chat.add_theme_font_override("font", FUENTE_LILITA)
	input_chat.add_theme_font_size_override("font_size", 13)
	input_chat.text_submitted.connect(enviar_mensaje_chat)
	h_input.add_child(input_chat)

	var emojis: Array[String] = ["🧀", "🔥"]
	for emoji: String in emojis:
		var b_em: Button = Button.new()
		b_em.text = emoji
		b_em.focus_mode = Control.FOCUS_NONE
		var em_txt: String = emoji
		b_em.pressed.connect(func() -> void: enviar_mensaje_chat(em_txt))
		h_input.add_child(b_em)

	btn_enviar_chat = Button.new()
	btn_enviar_chat.text = "➤"
	btn_enviar_chat.focus_mode = Control.FOCUS_NONE
	btn_enviar_chat.pressed.connect(func() -> void: enviar_mensaje_chat(input_chat.text))
	h_input.add_child(btn_enviar_chat)
