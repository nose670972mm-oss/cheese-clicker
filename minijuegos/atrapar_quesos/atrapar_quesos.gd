extends Control

const TEX_QUESO: Texture2D = preload("res://texturas/queso_principal.png")
const SFX_MONEDA: AudioStream = preload("res://sonidos/sfx_minijuegos/moneda.wav")
const SFX_CHOQUE: AudioStream = preload("res://sonidos/sfx_minijuegos/choque.wav")
var sfx: AudioStreamPlayer
const FUENTE_CHEESE: FontFile = preload("res://fonts/cheese/Cheese-Regular.otf")
const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")

@onready var zona_juego: Control = $ZonaJuego
@onready var lbl_hud: Label = $HUD/LblInfo
@onready var panel_fin: PanelContainer = $PanelFin
@onready var lbl_detalle: Label = $PanelFin/Margen/VBox/LblDetalle
@onready var btn_reintentar: Button = $PanelFin/Margen/VBox/Botones/BtnReintentar
@onready var btn_volver: Button = $PanelFin/Margen/VBox/Botones/BtnVolver

var cesta_x: float = 640.0
var cesta_vel_x: float = 0.0
var cesta_rebote_y: float = 0.0
var ancho_cesta: float = 140.0
var alto_cesta: float = 34.0

var objetos_cayendo: Array[Dictionary] = []
var migas_fisicas: Array[Dictionary] = []
var vidas: int = 3
var puntos: int = 0
var combo: int = 0
var monedas_ganadas: int = 0
var gemas_ganadas: int = 0
var tiempo_jugado: float = 0.0
var timer_spawn: float = 0.65
var terminado: bool = false

func _ready() -> void:
	panel_fin.visible = false
	sfx = AudioStreamPlayer.new()
	add_child(sfx)
	btn_reintentar.pressed.connect(func() -> void: get_tree().reload_current_scene())
	btn_volver.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://esenas/minijuegos.tscn"))
	cesta_x = get_viewport_rect().size.x * 0.5
	zona_juego.draw.connect(_dibujar_juego)

func _soltar_migas(pos: Vector2, col: Color) -> void:
	for i: int in range(8):
		migas_fisicas.append({
			"pos": pos,
			"vel": Vector2(randf_range(-190.0, 190.0), randf_range(-260.0, -90.0)),
			"color": col,
			"vida": 0.55
		})

func _process(delta: float) -> void:
	cesta_rebote_y = lerpf(cesta_rebote_y, 0.0, minf(delta * 14.0, 1.0))

	for i: int in range(migas_fisicas.size() - 1, -1, -1):
		var m: Dictionary = migas_fisicas[i]
		m["vel"] = (m["vel"] as Vector2) + Vector2(0.0, 680.0) * delta
		m["pos"] = (m["pos"] as Vector2) + (m["vel"] as Vector2) * delta
		m["vida"] = float(m["vida"]) - delta
		if float(m["vida"]) <= 0.0:
			migas_fisicas.remove_at(i)

	if terminado:
		zona_juego.queue_redraw()
		return

	tiempo_jugado += delta
	var tam: Vector2 = get_viewport_rect().size
	var cesta_y: float = tam.y - 115.0

	var mov_x: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
		mov_x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
		mov_x += 1.0
	var joy_x: float = Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var gm_a: Node = get_node_or_null("/root/GestorMando")
	if gm_a != null:
		var vda: Vector2 = gm_a.get("vector_direccion")
		if absf(vda.x) > 0.25:
			joy_x = vda.x
	if absf(joy_x) > 0.25:
		mov_x = joy_x

	var cm: Node = get_node_or_null("/root/ControlesMoviles")
	if cm != null:
		if bool(cm.get("catch_izq")):
			mov_x -= 1.0
		if bool(cm.get("catch_der")):
			mov_x += 1.0
		var drag_x: float = float(cm.get("catch_drag_x"))
		if drag_x >= 0.0:
			cesta_x = lerpf(cesta_x, drag_x, minf(delta * 20.0, 1.0))

	# Aceleración e inercia suave de la cesta
	cesta_vel_x = lerpf(cesta_vel_x, mov_x * 740.0, minf(delta * 16.0, 1.0))
	cesta_x += cesta_vel_x * delta
	cesta_x = clampf(cesta_x, ancho_cesta * 0.5 + 16.0, tam.x - ancho_cesta * 0.5 - 16.0)

	timer_spawn -= delta
	if timer_spawn <= 0.0:
		_generar_objeto_lluvia(tam.x)
		var dificultad: float = 1.0 + (tiempo_jugado / 18.0)
		timer_spawn = maxf(0.24, 0.72 / dificultad)

	var rect_cesta: Rect2 = Rect2(cesta_x - ancho_cesta * 0.5, cesta_y - alto_cesta * 0.5, ancho_cesta, alto_cesta + 14.0)
	for i: int in range(objetos_cayendo.size() - 1, -1, -1):
		var obj: Dictionary = objetos_cayendo[i]
		var pos: Vector2 = obj["pos"] as Vector2
		pos.y += float(obj["vel"]) * delta
		obj["pos"] = pos
		obj["ang"] = float(obj["ang"]) + float(obj["vel_ang"]) * delta
		var tipo: String = obj["tipo"] as String

		if rect_cesta.has_point(pos):
			cesta_rebote_y = 11.0
			if tipo == "queso":
				combo += 1
				var mult: int = mini(1 + int(float(combo) / 5.0), 5)
				puntos += 25 * mult
				if combo % 4 == 0:
					monedas_ganadas += 1
				_soltar_migas(pos, Color(1.0, 0.88, 0.25))
				sfx.stream = SFX_MONEDA
				sfx.play()
			elif tipo == "moneda":
				combo += 1
				monedas_ganadas += 1
				puntos += 80
				_soltar_migas(pos, Color(1.0, 0.95, 0.45))
			elif tipo == "gema":
				combo += 1
				gemas_ganadas += 1
				puntos += 250
				_soltar_migas(pos, Color(0.25, 0.92, 1.0))
			elif tipo == "bomba":
				combo = 0
				vidas -= 1
				_soltar_migas(pos, Color(1.0, 0.30, 0.15))
				sfx.stream = SFX_CHOQUE
				sfx.play()
				if vidas <= 0:
					objetos_cayendo.remove_at(i)
					_finalizar_catch()
					return
			objetos_cayendo.remove_at(i)
			continue

		if pos.y > tam.y + 30.0:
			if tipo == "queso":
				combo = 0
			objetos_cayendo.remove_at(i)

	var mult_actual: int = mini(1 + int(float(combo) / 5.0), 5)
	lbl_hud.text = "VIDAS: %s  |  PUNTOS: %d (Combo x%d)  |  🪙 +%d  💎 +%d" % [
		"♥".repeat(vidas), puntos, mult_actual, monedas_ganadas, gemas_ganadas
	]
	zona_juego.queue_redraw()

func _generar_objeto_lluvia(ancho_pantalla: float) -> void:
	var suerte: int = randi() % 100
	var tipo: String = "queso"
	if suerte < 55:
		tipo = "queso"
	elif suerte < 76:
		tipo = "moneda"
	elif suerte < 85:
		tipo = "gema"
	else:
		tipo = "bomba"

	var vel_extra: float = tiempo_jugado * 5.5
	objetos_cayendo.append({
		"tipo": tipo,
		"pos": Vector2(randf_range(50.0, ancho_pantalla - 50.0), -25.0),
		"vel": randf_range(260.0, 390.0) + vel_extra,
		"ang": randf_range(0.0, TAU),
		"vel_ang": randf_range(-3.5, 3.5)
	})

func _dibujar_juego() -> void:
	var tam: Vector2 = get_viewport_rect().size
	var cesta_y: float = tam.y - 115.0 + cesta_rebote_y

	var rect_cesta: Rect2 = Rect2(cesta_x - ancho_cesta * 0.5, cesta_y - alto_cesta * 0.5, ancho_cesta, alto_cesta)
	zona_juego.draw_rect(rect_cesta, Color(0.55, 0.30, 0.10))
	zona_juego.draw_rect(rect_cesta.grow(-4.0), Color(0.76, 0.45, 0.16))
	zona_juego.draw_rect(Rect2(rect_cesta.position.x - 6.0, rect_cesta.position.y - 4.0, ancho_cesta + 12.0, 10.0), Color(0.98, 0.80, 0.20))

	for m: Dictionary in migas_fisicas:
		zona_juego.draw_circle(m["pos"] as Vector2, 5.5 * (float(m["vida"]) / 0.55), m["color"] as Color)

	for obj: Dictionary in objetos_cayendo:
		var pos: Vector2 = obj["pos"] as Vector2
		var tipo: String = obj["tipo"] as String
		var ang: float = float(obj["ang"])
		zona_juego.draw_set_transform(pos, ang, Vector2.ONE)
		if tipo == "queso":
			zona_juego.draw_texture_rect(TEX_QUESO, Rect2(-24.0, -24.0, 48.0, 48.0), false)
		elif tipo == "moneda":
			zona_juego.draw_circle(Vector2.ZERO, 18.0, Color(1.0, 0.84, 0.12))
			zona_juego.draw_arc(Vector2.ZERO, 18.0, 0.0, TAU, 20, Color(0.75, 0.48, 0.02), 3.0)
		elif tipo == "gema":
			var pts: PackedVector2Array = PackedVector2Array([Vector2(0.0, -20.0), Vector2(18.0, 0.0), Vector2(0.0, 20.0), Vector2(-18.0, 0.0)])
			zona_juego.draw_colored_polygon(pts, Color(0.20, 0.92, 1.0))
		elif tipo == "bomba":
			zona_juego.draw_circle(Vector2.ZERO, 20.0, Color(0.15, 0.15, 0.18))
			zona_juego.draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 20, Color(1.0, 0.25, 0.15), 3.0)
			zona_juego.draw_circle(Vector2(8.0, -16.0), 5.0, Color(1.0, 0.65, 0.10))
		zona_juego.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _finalizar_catch() -> void:
	terminado = true
	var premio_quesos: float = float(puntos * 22)
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")
	cfg.set_value("minijuegos", "monedas_queso", int(cfg.get_value("minijuegos", "monedas_queso", 0)) + monedas_ganadas)
	cfg.set_value("minijuegos", "diamantes_queso", int(cfg.get_value("minijuegos", "diamantes_queso", 0)) + gemas_ganadas)
	cfg.set_value("progreso", "quesos", float(cfg.get_value("progreso", "quesos", 0.0)) + premio_quesos)
	cfg.set_value("estadisticas", "quesos_historicos", float(cfg.get_value("estadisticas", "quesos_historicos", 0.0)) + premio_quesos)
	cfg.save("user://partida.cfg")

	lbl_detalle.text = "PUNTUACIÓN: %d\n🪙 MONEDAS GANADAS: +%d\n💎 GEMAS GANADAS: +%d\n🧀 QUESOS GANADOS: +%d" % [
		puntos, monedas_ganadas, gemas_ganadas, int(premio_quesos)
	]
	panel_fin.visible = true
