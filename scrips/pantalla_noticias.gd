extends Control

@export_group("Configuración Supabase")
@export var supabase_url: String = ""
@export var supabase_anon_key: String = ""

const FUENTE_CHEESE: FontFile = preload("res://fonts/cheese/Cheese-Regular.otf")
const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")

@onready var lista_noticias: VBoxContainer = $Contenedor/ScrollNoticias/ListaNoticias
@onready var lbl_estado: Label = $Contenedor/LblEstado
@onready var btn_recargar: Button = $Contenedor/BotonesInferiores/BtnRecargar
@onready var btn_volver: Button = $Contenedor/BotonesInferiores/BtnVolver

var http_noticias: HTTPRequest

func _ready() -> void:
	btn_volver.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://esenas/MenuPrincipal.tscn")
	)
	btn_recargar.pressed.connect(cargar_noticias)
	
	http_noticias = HTTPRequest.new()
	add_child(http_noticias)
	http_noticias.request_completed.connect(_on_noticias_recibidas)
	
	cargar_noticias()

func cargar_noticias() -> void:
	for hijo: Node in lista_noticias.get_children():
		hijo.queue_free()
	
	var url_limpia: String = supabase_url.strip_edges().trim_suffix("/")
	var key_limpia: String = supabase_anon_key.strip_edges()
	
	if url_limpia == "" or key_limpia == "":
		lbl_estado.text = "Configura Supabase Url y Supabase Anon Key en el Inspector."
		lbl_estado.visible = true
		return
	
	lbl_estado.text = "Conectando con Supabase..."
	lbl_estado.visible = true
	btn_recargar.disabled = true
	
	var endpoint: String = "%s/rest/v1/noticias?select=titulo,contenido,imagen_url,created_at&activa=eq.true&order=created_at.desc" % url_limpia
	var headers: PackedStringArray = [
		"apikey: " + key_limpia,
		"Authorization: Bearer " + key_limpia
	]
	
	var err: Error = http_noticias.request(endpoint, headers, HTTPClient.METHOD_GET)
	if err != OK:
		lbl_estado.text = "Error de red al intentar buscar noticias."
		btn_recargar.disabled = false

func _on_noticias_recibidas(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	btn_recargar.disabled = false
	
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		lbl_estado.text = "No se pudieron cargar las noticias (Código HTTP: %d)" % response_code
		return
	
	var texto_json: String = body.get_string_from_utf8()
	var datos: Variant = JSON.parse_string(texto_json)
	
	if not (datos is Array):
		lbl_estado.text = "Respuesta inválida: verifica que Supabase Url apunte a tu proyecto."
		return
	
	var lista: Array = datos as Array
	if lista.is_empty():
		lbl_estado.text = "No hay noticias publicadas todavía."
		return
	
	lbl_estado.visible = false
	for item_var: Variant in lista:
		if item_var is Dictionary:
			_crear_tarjeta_noticia(item_var as Dictionary)

func _formatear_fecha_legible(fecha_iso: String) -> String:
	if fecha_iso.length() < 10:
		return ""
	var partes: PackedStringArray = fecha_iso.substr(0, 10).split("-")
	if partes.size() != 3:
		return fecha_iso.substr(0, 10)
	
	var meses: Array[String] = [
		"Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio",
		"Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"
	]
	var anio: String = partes[0]
	var mes_idx: int = clampi(int(partes[1]) - 1, 0, 11)
	var dia: int = int(partes[2])
	
	var hora_txt: String = ""
	if fecha_iso.length() >= 16:
		hora_txt = " • " + fecha_iso.substr(11, 5) + " UTC"
	
	return "📅 %d de %s de %s%s" % [dia, meses[mes_idx], anio, hora_txt]

func _crear_tarjeta_noticia(noticia: Dictionary) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.22, 0.12, 0.03, 0.94)
	estilo.border_width_left = 4
	estilo.border_width_top = 4
	estilo.border_width_right = 4
	estilo.border_width_bottom = 4
	estilo.border_color = Color(0.98, 0.78, 0.20, 1.0)
	estilo.corner_radius_top_left = 14
	estilo.corner_radius_top_right = 14
	estilo.corner_radius_bottom_left = 14
	estilo.corner_radius_bottom_right = 14
	panel.add_theme_stylebox_override("panel", estilo)
	lista_noticias.add_child(panel)
	
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 22)
	margen.add_theme_constant_override("margin_right", 22)
	margen.add_theme_constant_override("margin_top", 18)
	margen.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margen)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margen.add_child(vbox)
	
	var fecha_raw: String = str(noticia.get("created_at", ""))
	var fecha_bonita: String = _formatear_fecha_legible(fecha_raw)
	if fecha_bonita != "":
		var lbl_fecha := Label.new()
		lbl_fecha.add_theme_font_override("font", FUENTE_LILITA)
		lbl_fecha.add_theme_font_size_override("font_size", 16)
		lbl_fecha.add_theme_color_override("font_color", Color(1.0, 0.80, 0.35))
		lbl_fecha.text = fecha_bonita
		vbox.add_child(lbl_fecha)
	
	var lbl_titulo := Label.new()
	lbl_titulo.add_theme_font_override("font", FUENTE_CHEESE)
	lbl_titulo.add_theme_font_size_override("font_size", 30)
	lbl_titulo.add_theme_color_override("font_color", Color(1.0, 0.94, 0.30))
	lbl_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_titulo.text = str(noticia.get("titulo", "Sin título"))
	vbox.add_child(lbl_titulo)
	
	var url_img: String = str(noticia.get("imagen_url", "")).strip_edges()
	if url_img != "" and url_img != "null":
		var tex_rect := TextureRect.new()
		tex_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tex_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		vbox.add_child(tex_rect)
		_descargar_imagen(url_img, tex_rect, vbox)
	
	var lbl_cuerpo := Label.new()
	lbl_cuerpo.add_theme_font_override("font", FUENTE_LILITA)
	lbl_cuerpo.add_theme_font_size_override("font_size", 19)
	lbl_cuerpo.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	lbl_cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_cuerpo.text = str(noticia.get("contenido", ""))
	vbox.add_child(lbl_cuerpo)

func _descargar_imagen(url: String, destino: TextureRect, contenedor_padre: Control) -> void:
	var req := HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(res: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		if res == HTTPRequest.RESULT_SUCCESS and code == 200 and is_instance_valid(destino):
			var img := Image.new()
			var err: Error = img.load_png_from_buffer(body)
			if err != OK:
				err = img.load_jpg_from_buffer(body)
			if err != OK:
				err = img.load_webp_from_buffer(body)
			if err == OK and img.get_width() > 0:
				var tex := ImageTexture.create_from_image(img)
				destino.texture = tex
				var ancho_disp: float = maxf(contenedor_padre.size.x, 600.0)
				var proporcion: float = float(img.get_height()) / float(img.get_width())
				destino.custom_minimum_size = Vector2(0.0, clampf(ancho_disp * proporcion, 180.0, 560.0))
		req.queue_free()
	)
	req.request(url)
