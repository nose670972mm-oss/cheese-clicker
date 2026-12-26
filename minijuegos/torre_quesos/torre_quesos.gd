extends Control

const SHADER_BLOQUE: Shader = preload("res://minijuegos/shaders/bloque_queso_torre.gdshader")
const SFX_CLIC: AudioStream = preload("res://sonidos/sfx_minijuegos/clic_juego.wav")
const SFX_CHOQUE: AudioStream = preload("res://sonidos/sfx_minijuegos/choque.wav")
const FUENTE_CHEESE: FontFile = preload("res://fonts/cheese/Cheese-Regular.otf")
const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")

@onready var lienzo: Control = $Lienzo
@onready var lbl_hud: Label = $HUD/LblInfo
@onready var panel_fin: PanelContainer = $PanelFin
@onready var lbl_detalle: Label = $PanelFin/Margen/VBox/LblDetalle
@onready var btn_reintentar: Button = $PanelFin/Margen/VBox/Botones/BtnReintentar
@onready var btn_volver: Button = $PanelFin/Margen/VBox/Botones/BtnVolver

var sfx: AudioStreamPlayer
var contenedor_torre: Control
var bloque_movil_rect: ColorRect
var bloques: Array[Dictionary] = []
var escombros_fisicos: Array[RigidBody2D] = []

var actual_x: float = 0.0
var actual_ancho: float = 260.0
var semilla_actual: float = 1.0
var dir_mov: float = 1.0
var pisos: int = 0
var monedas: int = 0
var gemas: int = 0
var sacudida: float = 0.0
var terminado: bool = false

func _ready() -> void:
	panel_fin.visible = false
	sfx = AudioStreamPlayer.new()
	add_child(sfx)

	contenedor_torre = Control.new()
	contenedor_torre.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenedor_torre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo.add_child(contenedor_torre)

	btn_reintentar.pressed.connect(func() -> void: get_tree().reload_current_scene())
	btn_volver.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://esenas/minijuegos.tscn"))

	var cx: float = get_viewport_rect().size.x * 0.5
	var col_base: Color = Color(0.98, 0.78, 0.16)
	var rect_base: ColorRect = _crear_visual_queso(260.0, 34.0, col_base, 0.5)
	contenedor_torre.add_child(rect_base)
	bloques.append({ "x": cx - 130.0, "w": 260.0, "color": col_base, "nodo": rect_base })

	actual_x = cx - 130.0
	semilla_actual = randf_range(1.0, 99.0)
	bloque_movil_rect = _crear_visual_queso(actual_ancho, 34.0, Color(1.0, 0.84, 0.20), semilla_actual)
	contenedor_torre.add_child(bloque_movil_rect)

func _crear_visual_queso(ancho: float, alto: float, col: Color, sem: float) -> ColorRect:
	var cr: ColorRect = ColorRect.new()
	cr.size = Vector2(ancho, alto)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER_BLOQUE
	mat.set_shader_parameter("color_base", col)
	mat.set_shader_parameter("color_corteza", col.lightened(0.32))
	mat.set_shader_parameter("color_sombra", col.darkened(0.35))
	mat.set_shader_parameter("semilla", sem)
	mat.set_shader_parameter("destello_perfecto", 0.0)
	cr.material = mat
	return cr

func _input(event: InputEvent) -> void:
	if terminado:
		return
	var soltar: bool = false
	if event is InputEventKey:
		var ek: InputEventKey = event as InputEventKey
		if ek.pressed and not ek.echo and (ek.keycode == KEY_SPACE or ek.keycode == KEY_DOWN or ek.keycode == KEY_ENTER):
			soltar = true
	elif event is InputEventMouseButton:
		var em: InputEventMouseButton = event as InputEventMouseButton
		if em.pressed and em.button_index == MOUSE_BUTTON_LEFT:
			soltar = true
	elif event is InputEventScreenTouch:
		var es: InputEventScreenTouch = event as InputEventScreenTouch
		if es.pressed:
			soltar = true
	elif event is InputEventJoypadButton:
		var ej: InputEventJoypadButton = event as InputEventJoypadButton
		if ej.pressed and ej.button_index == JOY_BUTTON_A:
			soltar = true

	if soltar:
		_colocar_bloque()

func _process(delta: float) -> void:
	if sacudida > 0.0:
		sacudida = maxf(sacudida - delta * 28.0, 0.0)

	for i: int in range(escombros_fisicos.size() - 1, -1, -1):
		var rb: RigidBody2D = escombros_fisicos[i]
		if not is_instance_valid(rb) or rb.global_position.y > get_viewport_rect().size.y + 150.0:
			if is_instance_valid(rb):
				rb.queue_free()
			escombros_fisicos.remove_at(i)

	var tam: Vector2 = get_viewport_rect().size
	var alto_b: float = 36.0
	var base_y: float = tam.y - 75.0
	var offset_cam: float = maxf(0.0, float(bloques.size() - 10) * alto_b)
	var shake_vec: Vector2 = Vector2(randf_range(-sacudida, sacudida), randf_range(-sacudida, sacudida))

	for i: int in range(bloques.size()):
		var b: Dictionary = bloques[i]
		var nodo: ColorRect = b["nodo"] as ColorRect
		if is_instance_valid(nodo):
			var y: float = base_y - float(i) * alto_b + offset_cam
			nodo.position = Vector2(float(b["x"]), y) + shake_vec

	if terminado:
		if is_instance_valid(bloque_movil_rect):
			bloque_movil_rect.visible = false
		return

	var vel: float = 330.0 + float(pisos) * 15.0
	actual_x += dir_mov * vel * delta
	if actual_x + actual_ancho >= tam.x - 60.0:
		dir_mov = -1.0
	elif actual_x <= 60.0:
		dir_mov = 1.0

	var y_act: float = base_y - float(bloques.size()) * alto_b + offset_cam
	bloque_movil_rect.size = Vector2(actual_ancho, alto_b - 2.0)
	bloque_movil_rect.position = Vector2(actual_x, y_act) + shake_vec

	lbl_hud.text = "PISOS: %d  |  🪙 +%d  💎 +%d  (TOCA O ESPACIO)" % [pisos, monedas, gemas]

func _crear_escombro_fisico(pos_x: float, pos_y: float, ancho: float, alto: float, col: Color, impulso_x: float) -> void:
	if ancho <= 2.0:
		return
	var rb: RigidBody2D = RigidBody2D.new()
	rb.global_position = Vector2(pos_x + ancho * 0.5, pos_y + alto * 0.5)
	rb.gravity_scale = 1.45
	rb.linear_velocity = Vector2(impulso_x, -110.0)
	rb.angular_velocity = randf_range(-6.0, 6.0)

	var rect_vis: ColorRect = _crear_visual_queso(ancho, alto, col, randf_range(1.0, 50.0))
	rect_vis.position = -rect_vis.size * 0.5
	rb.add_child(rect_vis)

	add_child(rb)
	escombros_fisicos.append(rb)

func _colocar_bloque() -> void:
	var anterior: Dictionary = bloques[bloques.size() - 1]
	var ant_x: float = float(anterior["x"])
	var ant_w: float = float(anterior["w"])

	var tam: Vector2 = get_viewport_rect().size
	var alto_b: float = 36.0
	var base_y: float = tam.y - 75.0
	var offset_cam: float = maxf(0.0, float(bloques.size() - 10) * alto_b)
	var y_act: float = base_y - float(bloques.size()) * alto_b + offset_cam

	var solape_izq: float = maxf(actual_x, ant_x)
	var solape_der: float = minf(actual_x + actual_ancho, ant_x + ant_w)
	var nuevo_ancho: float = solape_der - solape_izq
	var tono: float = fmod(float(pisos + 1) * 0.045, 1.0)
	var color_bloque: Color = Color.from_hsv(0.11 + tono * 0.06, 0.86, 0.98)

	if nuevo_ancho <= 8.0:
		_crear_escombro_fisico(actual_x, y_act, actual_ancho, alto_b - 2.0, color_bloque, dir_mov * 160.0)
		sacudida = 14.0
		_finalizar_torre()
		return

	var fue_perfecto: bool = absf(actual_x - ant_x) < 11.0
	if not fue_perfecto:
		if actual_x < ant_x:
			_crear_escombro_fisico(actual_x, y_act, ant_x - actual_x, alto_b - 2.0, color_bloque, -145.0)
		if (actual_x + actual_ancho) > (ant_x + ant_w):
			_crear_escombro_fisico(ant_x + ant_w, y_act, (actual_x + actual_ancho) - (ant_x + ant_w), alto_b - 2.0, color_bloque, 145.0)
		sacudida = 5.0
	else:
		solape_izq = ant_x
		nuevo_ancho = ant_w
		if get_node_or_null("/root/GestorMando") != null:
			get_node("/root/GestorMando").call("vibrar_suave", 0.35, 0.2, 0.08)

	pisos += 1
	sfx.stream = SFX_CLIC
	sfx.play()
	if pisos % 2 == 0:
		monedas += 1
	if pisos % 6 == 0:
		gemas += 1

	var nuevo_nodo: ColorRect = _crear_visual_queso(nuevo_ancho, alto_b - 2.0, color_bloque, semilla_actual)
	contenedor_torre.add_child(nuevo_nodo)
	if fue_perfecto and nuevo_nodo.material is ShaderMaterial:
		var mat: ShaderMaterial = nuevo_nodo.material as ShaderMaterial
		mat.set_shader_parameter("destello_perfecto", 1.0)
		var tw: Tween = create_tween()
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("destello_perfecto", v), 1.0, 0.0, 0.45)

	bloques.append({
		"x": solape_izq,
		"w": nuevo_ancho,
		"color": color_bloque,
		"nodo": nuevo_nodo
	})

	actual_ancho = nuevo_ancho
	actual_x = 70.0 if dir_mov > 0.0 else (tam.x - 70.0 - actual_ancho)
	semilla_actual = randf_range(1.0, 99.0)
	var tono_sig: float = fmod(float(pisos + 1) * 0.045, 1.0)
	var col_sig: Color = Color.from_hsv(0.11 + tono_sig * 0.06, 0.86, 0.98)
	if bloque_movil_rect.material is ShaderMaterial:
		var m_sig: ShaderMaterial = bloque_movil_rect.material as ShaderMaterial
		m_sig.set_shader_parameter("color_base", col_sig)
		m_sig.set_shader_parameter("color_corteza", col_sig.lightened(0.32))
		m_sig.set_shader_parameter("color_sombra", col_sig.darkened(0.35))
		m_sig.set_shader_parameter("semilla", semilla_actual)

func _finalizar_torre() -> void:
	terminado = true
	sfx.stream = SFX_CHOQUE
	sfx.play()
	var premio_quesos: float = float(pisos * 250)
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")
	cfg.set_value("minijuegos", "monedas_queso", int(cfg.get_value("minijuegos", "monedas_queso", 0)) + monedas)
	cfg.set_value("minijuegos", "diamantes_queso", int(cfg.get_value("minijuegos", "diamantes_queso", 0)) + gemas)
	cfg.set_value("progreso", "quesos", float(cfg.get_value("progreso", "quesos", 0.0)) + premio_quesos)
	cfg.set_value("estadisticas", "quesos_historicos", float(cfg.get_value("estadisticas", "quesos_historicos", 0.0)) + premio_quesos)
	cfg.save("user://partida.cfg")

	lbl_detalle.text = "ALTURA DE LA TORRE: %d PISOS\n🪙 MONEDAS: +%d\n💎 GEMAS: +%d\n🧀 QUESOS: +%d" % [
		pisos, monedas, gemas, int(premio_quesos)
	]
	panel_fin.visible = true
