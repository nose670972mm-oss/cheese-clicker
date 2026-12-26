extends Control

const TEX_BIRD: Texture2D = preload("res://texturas/Flappy Bird Assets/Player/StyleBird1/Bird queso.png")
const TEX_PIPE: Texture2D = preload("res://texturas/Flappy Bird Assets/PipeStyle1.png")

const TEX_SKY: Texture2D = preload("res://texturas/MountainDuskGodot/MountainDuskGodot/MountainsLayers/sky.png")
const TEX_FAR_CLOUDS: Texture2D = preload("res://texturas/MountainDuskGodot/MountainDuskGodot/MountainsLayers/far-clouds.png")
const TEX_FAR_MTN: Texture2D = preload("res://texturas/MountainDuskGodot/MountainDuskGodot/MountainsLayers/far-mountains.png")
const TEX_NEAR_CLOUDS: Texture2D = preload("res://texturas/MountainDuskGodot/MountainDuskGodot/MountainsLayers/near-clouds.png")
const TEX_MTN: Texture2D = preload("res://texturas/MountainDuskGodot/MountainDuskGodot/MountainsLayers/mountains.png")
const TEX_TREES: Texture2D = preload("res://texturas/MountainDuskGodot/MountainDuskGodot/MountainsLayers/trees.png")

const SFX_SALTO: AudioStream = preload("res://sonidos/sfx_minijuegos/salto.wav")
const SFX_PUNTO: AudioStream = preload("res://sonidos/sfx_minijuegos/punto.wav")
const SFX_CHOQUE: AudioStream = preload("res://sonidos/sfx_minijuegos/choque.wav")

@onready var lienzo: Control = $Lienzo
@onready var lbl_hud: Label = $HUD/LblInfo
@onready var panel_fin: PanelContainer = $PanelFin
@onready var lbl_detalle: Label = $PanelFin/Margen/VBox/LblDetalle
@onready var btn_reintentar: Button = $PanelFin/Margen/VBox/Botones/BtnReintentar
@onready var btn_volver: Button = $PanelFin/Margen/VBox/Botones/BtnVolver

var sfx: AudioStreamPlayer
var distancia_parallax: float = 0.0
var queso_y: float = 300.0
var vel_y: float = 0.0
var rotacion_queso: float = 0.0
var tuberias: Array[Dictionary] = []
var particulas: Array[Dictionary] = []
var puntos: int = 0
var monedas: int = 0
var gemas: int = 0
var timer_tuberia: float = 1.4
var iniciado: bool = false
var terminado: bool = false

var rect_pipe_tapa: Rect2
var rect_pipe_cuerpo: Rect2

func _ready() -> void:
	panel_fin.visible = false
	lienzo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sfx = AudioStreamPlayer.new()
	add_child(sfx)

	_configurar_recorte_tubo_naranja()

	btn_reintentar.pressed.connect(func() -> void: get_tree().reload_current_scene())
	btn_volver.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://esenas/minijuegos.tscn"))
	queso_y = get_viewport_rect().size.y * 0.45
	lienzo.draw.connect(_dibujar)

func _configurar_recorte_tubo_naranja() -> void:
	# PipeStyle1.png es una cuadrícula de 4 columnas x 2 filas.
	# El tubo naranja está en la columna 3 (índice 3, cuarta columna) y fila 1 (abajo).
	var cel_w: float = float(TEX_PIPE.get_width()) / 4.0
	var cel_h: float = float(TEX_PIPE.get_height()) / 2.0
	var x0: float = 3.0 * cel_w
	var y0: float = 1.0 * cel_h

	# La boca del tubo ocupa aproximadamente el 20% superior de su celda, y el cuerpo liso el centro
	var alto_boca: float = cel_h * 0.20
	rect_pipe_tapa = Rect2(x0, y0, cel_w, alto_boca)
	rect_pipe_cuerpo = Rect2(x0, y0 + alto_boca + 2.0, cel_w, cel_h * 0.55)

func _tocar_sfx(sonido: AudioStream) -> void:
	if sfx != null and sonido != null:
		sfx.stream = sonido
		sfx.play()

func _input(event: InputEvent) -> void:
	if terminado:
		return
	var saltar: bool = false
	if event is InputEventKey:
		var ek: InputEventKey = event as InputEventKey
		if ek.pressed and not ek.echo and (ek.keycode == KEY_SPACE or ek.keycode == KEY_UP or ek.keycode == KEY_W):
			saltar = true
	elif event is InputEventMouseButton:
		var em: InputEventMouseButton = event as InputEventMouseButton
		if em.pressed and em.button_index == MOUSE_BUTTON_LEFT:
			saltar = true
	elif event is InputEventScreenTouch:
		var es: InputEventScreenTouch = event as InputEventScreenTouch
		if es.pressed:
			saltar = true
	elif event is InputEventJoypadButton:
		var ej: InputEventJoypadButton = event as InputEventJoypadButton
		if ej.pressed and ej.button_index == JOY_BUTTON_A:
			saltar = true

	if saltar:
		iniciado = true
		vel_y = -440.0
		_tocar_sfx(SFX_SALTO)
		var qx: float = get_viewport_rect().size.x * 0.25
		for i: int in range(6):
			particulas.append({
				"pos": Vector2(qx - 10.0, queso_y + 12.0),
				"vel": Vector2(randf_range(-160.0, -40.0), randf_range(40.0, 190.0)),
				"vida": 0.45
			})

func _process(delta: float) -> void:
	for i: int in range(particulas.size() - 1, -1, -1):
		var p: Dictionary = particulas[i]
		p["vel"] = (p["vel"] as Vector2) + Vector2(0.0, 520.0) * delta
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
		p["vida"] = float(p["vida"]) - delta
		if float(p["vida"]) <= 0.0:
			particulas.remove_at(i)

	if terminado:
		lienzo.queue_redraw()
		return

	var tam: Vector2 = get_viewport_rect().size
	if not iniciado:
		distancia_parallax += 65.0 * delta
		queso_y = tam.y * 0.45 + sin(float(Time.get_ticks_msec()) * 0.006) * 14.0
		rotacion_queso = sin(float(Time.get_ticks_msec()) * 0.006) * 0.12
		lbl_hud.text = "TOCA LA PANTALLA O PULSA ESPACIO PARA VOLAR"
		lienzo.queue_redraw()
		return

	vel_y += 1200.0 * delta
	queso_y += vel_y * delta
	rotacion_queso = clampf(vel_y / 720.0, -0.55, 1.15)

	if queso_y < 24.0 or queso_y > tam.y - 24.0:
		_terminar()
		return

	var vel_avance: float = 295.0 + float(puntos) * 4.5
	distancia_parallax += vel_avance * delta

	timer_tuberia -= delta
	if timer_tuberia <= 0.0:
		var hueco_y: float = randf_range(155.0, tam.y - 155.0)
		tuberias.append({ "x": tam.x + 60.0, "hueco_y": hueco_y, "pasada": false })
		timer_tuberia = maxf(1.15, 1.75 - float(puntos) * 0.015)

	var queso_x: float = tam.x * 0.25
	var rect_queso: Rect2 = Rect2(queso_x - 19.0, queso_y - 19.0, 38.0, 38.0)

	for i: int in range(tuberias.size() - 1, -1, -1):
		var t: Dictionary = tuberias[i]
		t["x"] = float(t["x"]) - vel_avance * delta
		var tx: float = float(t["x"])
		var hy: float = float(t["hueco_y"])
		var apertura: float = 95.0

		var rect_arriba: Rect2 = Rect2(tx - 36.0, 0.0, 72.0, hy - apertura)
		var rect_abajo: Rect2 = Rect2(tx - 36.0, hy + apertura, 72.0, tam.y - (hy + apertura))

		if rect_queso.intersects(rect_arriba) or rect_queso.intersects(rect_abajo):
			_terminar()
			return

		if not bool(t["pasada"]) and tx < queso_x:
			t["pasada"] = true
			puntos += 1
			_tocar_sfx(SFX_PUNTO)
			if puntos % 3 == 0:
				monedas += 1
			if puntos % 10 == 0:
				gemas += 1

		if tx < -90.0:
			tuberias.remove_at(i)

	lbl_hud.text = "TUBERÍAS: %d  |  🪙 +%d  💎 +%d" % [puntos, monedas, gemas]
	lienzo.queue_redraw()

func _dibujar_capa_parallax(tex: Texture2D, factor_velocidad: float, tam_pantalla: Vector2) -> void:
	if tex == null or tex.get_height() <= 0:
		return
	# Escalar el alto de la textura al 100% del alto de la pantalla para que nunca salga cortada
	var escala: float = tam_pantalla.y / float(tex.get_height())
	var ancho_mosaico: float = float(tex.get_width()) * escala
	if ancho_mosaico <= 1.0:
		return

	var desplazamiento: float = fmod(distancia_parallax * factor_velocidad, ancho_mosaico)
	var x_actual: float = -desplazamiento
	while x_actual < tam_pantalla.x:
		lienzo.draw_texture_rect(tex, Rect2(x_actual, 0.0, ancho_mosaico + 1.0, tam_pantalla.y), false)
		x_actual += ancho_mosaico

func _dibujar_tubo_naranja(x_centro: float, y_boca: float, alto_total: float, es_superior: bool) -> void:
	var ancho_tubo: float = 82.0
	var alto_tapa: float = 34.0
	var alto_cuerpo: float = maxf(alto_total - alto_tapa, 0.0)

	if es_superior:
		if alto_cuerpo > 0.0:
			lienzo.draw_texture_rect_region(TEX_PIPE, Rect2(x_centro - ancho_tubo * 0.5, 0.0, ancho_tubo, alto_cuerpo), rect_pipe_cuerpo)
		lienzo.draw_set_transform(Vector2(x_centro, y_boca), 0.0, Vector2(1.0, -1.0))
		lienzo.draw_texture_rect_region(TEX_PIPE, Rect2(-ancho_tubo * 0.5, 0.0, ancho_tubo, alto_tapa), rect_pipe_tapa)
		lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		lienzo.draw_texture_rect_region(TEX_PIPE, Rect2(x_centro - ancho_tubo * 0.5, y_boca, ancho_tubo, alto_tapa), rect_pipe_tapa)
		if alto_cuerpo > 0.0:
			lienzo.draw_texture_rect_region(TEX_PIPE, Rect2(x_centro - ancho_tubo * 0.5, y_boca + alto_tapa, ancho_tubo, alto_cuerpo), rect_pipe_cuerpo)

func _dibujar() -> void:
	var tam: Vector2 = get_viewport_rect().size
	var queso_x: float = tam.x * 0.25

	# 1. Dibujar las 6 capas de Mountain Dusk completas y con parallax real
	_dibujar_capa_parallax(TEX_SKY, 0.02, tam)
	_dibujar_capa_parallax(TEX_FAR_CLOUDS, 0.10, tam)
	_dibujar_capa_parallax(TEX_FAR_MTN, 0.20, tam)
	_dibujar_capa_parallax(TEX_NEAR_CLOUDS, 0.32, tam)
	_dibujar_capa_parallax(TEX_MTN, 0.48, tam)
	_dibujar_capa_parallax(TEX_TREES, 0.78, tam)

	# 2. Dibujar tubos naranjas
	for t: Dictionary in tuberias:
		var tx: float = float(t["x"])
		var hy: float = float(t["hueco_y"])
		var ap: float = 95.0
		var alto_sup: float = maxf(hy - ap, 10.0)
		var alto_inf: float = maxf(tam.y - (hy + ap), 10.0)
		_dibujar_tubo_naranja(tx, alto_sup, alto_sup, true)
		_dibujar_tubo_naranja(tx, hy + ap, alto_inf, false)

	# 3. Partículas y Bird Queso
	for p: Dictionary in particulas:
		lienzo.draw_circle(p["pos"] as Vector2, 5.0 * (float(p["vida"]) / 0.45), Color(1.0, 0.92, 0.35))

	var bw: float = float(TEX_BIRD.get_width())
	var bh: float = float(TEX_BIRD.get_height())
	var cols_b: int = maxi(1, int(roundf(bw / maxf(bh, 1.0))))
	var frame_w: float = bw / float(cols_b)
	var idx_frame: int = int(float(Time.get_ticks_msec()) * 0.015) % cols_b
	var src_bird: Rect2 = Rect2(float(idx_frame) * frame_w, 0.0, frame_w, bh)

	lienzo.draw_set_transform(Vector2(queso_x, queso_y), rotacion_queso, Vector2.ONE)
	lienzo.draw_texture_rect_region(TEX_BIRD, Rect2(-26.0, -26.0, 52.0, 52.0), src_bird)
	lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _terminar() -> void:
	terminado = true
	_tocar_sfx(SFX_CHOQUE)
	var premio_quesos: float = float(puntos * 180)
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")
	cfg.set_value("minijuegos", "monedas_queso", int(cfg.get_value("minijuegos", "monedas_queso", 0)) + monedas)
	cfg.set_value("minijuegos", "diamantes_queso", int(cfg.get_value("minijuegos", "diamantes_queso", 0)) + gemas)
	cfg.set_value("progreso", "quesos", float(cfg.get_value("progreso", "quesos", 0.0)) + premio_quesos)
	cfg.set_value("estadisticas", "quesos_historicos", float(cfg.get_value("estadisticas", "quesos_historicos", 0.0)) + premio_quesos)
	cfg.save("user://partida.cfg")

	lbl_detalle.text = "TUBERÍAS CRUZADAS: %d\n🪙 MONEDAS: +%d\n💎 GEMAS: +%d\n🧀 QUESOS: +%d" % [
		puntos, monedas, gemas, int(premio_quesos)
	]
	panel_fin.visible = true
