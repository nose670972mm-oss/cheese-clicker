extends Node2D

const SHADER_ITEMS: Shader = preload("res://minijuegos/shaders/minijuegos_items.gdshader")
const SHADER_ROCA: Shader = preload("res://minijuegos/shaders/roca_queso_pixel.gdshader")

@onready var cielo: ColorRect = $CapaFondo/Cielo
@onready var sonic: CharacterBody2D = $player
@onready var contenedor_obstaculos: Node2D = $Obstaculos
@onready var hud_contenedor: Control = $CapaUI/HUD
@onready var lbl_puntos: Label = $CapaUI/HUD/LblPuntos
@onready var lbl_record: Label = $CapaUI/HUD/LblRecord
@onready var lbl_estado: Label = get_node_or_null("CapaUI/HUD/LblEstado") as Label
@onready var panel_gameover: PanelContainer = $CapaUI/PanelGameOver
@onready var lbl_resumen: Label = $CapaUI/PanelGameOver/Margen/VBox/LblResumen
@onready var btn_reintentar: Button = $CapaUI/PanelGameOver/Margen/VBox/Botones/BtnReintentar
@onready var btn_salir: Button = $CapaUI/PanelGameOver/Margen/VBox/Botones/BtnSalir

var mat_cielo: ShaderMaterial = null
var mat_moneda: ShaderMaterial = null
var mat_diamante: ShaderMaterial = null
var mats_roca: Array[ShaderMaterial] = []
var tw_puntos: Tween = null

var velocidad_mundo: float = 470.0
var distancia_puntos: float = 0.0
var monedas_partida: int = 0
var diamantes_partida: int = 0

var monedas_totales_guardadas: int = 0
var diamantes_totales_guardados: int = 0
var record_maximo: int = 0
var record_superado_en_partida: bool = false

var tiempo_carrera: float = 0.0
var duracion_ciclo_dia: float = 75.0

var juego_terminado: bool = false
var timer_spawn: float = 1.15
var suelo_y: float = 470.0

func _ready() -> void:
	_cargar_datos_minijuego()
	_preparar_materiales()
	panel_gameover.visible = false

	if sonic.has_node("Camera2D"):
		var cam: Camera2D = sonic.get_node("Camera2D") as Camera2D
		if cam != null:
			cam.enabled = false

	sonic.position.x = 180.0
	if "velocidad_actual_mundo" in sonic:
		sonic.set("velocidad_actual_mundo", velocidad_mundo)

	btn_reintentar.pressed.connect(func() -> void: get_tree().reload_current_scene())
	btn_salir.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://minijuegos/esenas/minijuegos.tscn"))

	_preparar_animaciones_hud()

func _preparar_materiales() -> void:
	if cielo != null and cielo.material is ShaderMaterial:
		mat_cielo = cielo.material as ShaderMaterial
		_actualizar_tamano_cielo()
		cielo.resized.connect(_actualizar_tamano_cielo)

	mat_moneda = ShaderMaterial.new()
	mat_moneda.shader = SHADER_ITEMS
	mat_moneda.set_shader_parameter("tipo", 1)

	mat_diamante = ShaderMaterial.new()
	mat_diamante.shader = SHADER_ITEMS
	mat_diamante.set_shader_parameter("tipo", 2)

	mats_roca.clear()
	for i: int in range(8):
		var mr: ShaderMaterial = ShaderMaterial.new()
		mr.shader = SHADER_ROCA
		mr.set_shader_parameter("semilla", float(i) * 12.7 + randf_range(0.0, 5.0))
		mats_roca.append(mr)

func _actualizar_tamano_cielo() -> void:
	if mat_cielo != null and cielo != null and cielo.size.x > 1.0 and cielo.size.y > 1.0:
		mat_cielo.set_shader_parameter("tamano_nodo", cielo.size)

func _preparar_animaciones_hud() -> void:
	# Entrada suave del HUD superior
	if hud_contenedor != null:
		var pos_final: Vector2 = hud_contenedor.position
		hud_contenedor.position.y = pos_final.y - 60.0
		hud_contenedor.modulate.a = 0.0
		var tw_hud: Tween = create_tween().set_parallel(true)
		tw_hud.tween_property(hud_contenedor, "position:y", pos_final.y, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_hud.tween_property(hud_contenedor, "modulate:a", 1.0, 0.35)

	# Ajustar pivotes de los textos para pulsos limpios
	lbl_puntos.resized.connect(func() -> void: lbl_puntos.pivot_offset = Vector2(0.0, lbl_puntos.size.y * 0.5))
	lbl_record.resized.connect(func() -> void: lbl_record.pivot_offset = Vector2(0.0, lbl_record.size.y * 0.5))

	# Animar botones del Game Over
	for btn: Button in [btn_reintentar, btn_salir]:
		if btn == null:
			continue
		btn.pivot_offset = btn.size * 0.5
		btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
		btn.mouse_entered.connect(func() -> void:
			btn.create_tween().tween_property(btn, "scale", Vector2(1.07, 1.07), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		)
		btn.mouse_exited.connect(func() -> void:
			btn.create_tween().tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		)
		btn.button_down.connect(func() -> void:
			btn.create_tween().tween_property(btn, "scale", Vector2(0.92, 0.92), 0.06)
		)
		btn.button_up.connect(func() -> void:
			var escala_final: Vector2 = Vector2(1.07, 1.07) if btn.is_hovered() else Vector2.ONE
			btn.create_tween().tween_property(btn, "scale", escala_final, 0.06)
		)

func _animar_pulso_puntos(color_destello: Color) -> void:
	if tw_puntos != null and tw_puntos.is_running():
		tw_puntos.kill()
	lbl_puntos.pivot_offset = Vector2(0.0, lbl_puntos.size.y * 0.5)
	tw_puntos = lbl_puntos.create_tween().set_parallel(true)
	tw_puntos.tween_property(lbl_puntos, "scale", Vector2(1.14, 1.14), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_puntos.tween_property(lbl_puntos, "modulate", color_destello, 0.08)
	tw_puntos.chain().tween_property(lbl_puntos, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD)
	tw_puntos.parallel().tween_property(lbl_puntos, "modulate", Color.WHITE, 0.14)

func _animar_nuevo_record() -> void:
	if record_superado_en_partida:
		return
	record_superado_en_partida = true
	lbl_record.pivot_offset = Vector2(0.0, lbl_record.size.y * 0.5)
	var tw: Tween = lbl_record.create_tween().set_loops()
	tw.tween_property(lbl_record, "scale", Vector2(1.10, 1.10), 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(lbl_record, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)

func _process(delta: float) -> void:
	if juego_terminado:
		return

	tiempo_carrera += delta
	if mat_cielo != null:
		var fase: float = (tiempo_carrera / duracion_ciclo_dia) * TAU
		var hora: float = 0.5 - 0.5 * cos(fase)
		mat_cielo.set_shader_parameter("hora_dia", hora)

	sonic.position.x = 180.0
	velocidad_mundo = minf(velocidad_mundo + delta * 15.0, 1220.0)
	if "velocidad_actual_mundo" in sonic:
		sonic.set("velocidad_actual_mundo", velocidad_mundo)

	distancia_puntos += (velocidad_mundo * delta) * 0.05
	var pts_int: int = int(distancia_puntos)

	if record_maximo > 0 and pts_int > record_maximo:
		_animar_nuevo_record()

	var total_monedas: int = monedas_totales_guardadas + monedas_partida
	var total_diamantes: int = diamantes_totales_guardados + diamantes_partida

	lbl_puntos.text = "PUNTOS: %d   |   MONEDAS: %d (Total: %d)   |   DIAMANTES: %d (Total: %d)" % [
		pts_int,
		monedas_partida,
		total_monedas,
		diamantes_partida,
		total_diamantes
	]
	lbl_record.text = ("¡NUEVO RÉCORD!: %d" if record_superado_en_partida else "RÉCORD: %d") % maxi(record_maximo, pts_int)

	if lbl_estado != null:
		var rodando: bool = bool(sonic.get("is_rolling")) if "is_rolling" in sonic else false
		var en_suelo: bool = bool(sonic.get("en_suelo")) if "en_suelo" in sonic else sonic.is_on_floor()
		if not en_suelo:
			lbl_estado.text = "SALTANDO"
		elif rodando:
			lbl_estado.text = "RODAR SPIN ACTIVO (ROMPE ROCAS PEQUEÑAS)"
		else:
			lbl_estado.text = "VELOCIDAD: %d km/h  |  ESPACIO/ARRIBA: Saltar  |  ABAJO/S: Rodar" % int(velocidad_mundo * 0.25)

	timer_spawn -= delta
	if timer_spawn <= 0.0:
		_generar_elemento()
		timer_spawn = randf_range(0.85, 1.55) * (490.0 / velocidad_mundo)

	_mover_y_verificar_colisiones(delta)

func _generar_elemento() -> void:
	var suerte: int = randi() % 100
	var obj: Node2D = Node2D.new()
	var visual: ColorRect = ColorRect.new()
	var ancho_pantalla: float = get_viewport().get_visible_rect().size.x + 80.0

	if suerte < 48:
		var es_grande: bool = randf() > 0.55
		var ancho_roca: float = 58.0 if es_grande else 42.0
		var alto_roca: float = 68.0 if es_grande else 46.0
		obj.set_meta("tipo", "roca_grande" if es_grande else "roca_pequena")
		obj.set_meta("tamano", Vector2(ancho_roca * 0.68, alto_roca * 0.78))
		visual.material = mats_roca[randi() % mats_roca.size()]
		visual.size = Vector2(ancho_roca, alto_roca)
		visual.position = -visual.size * 0.5
		obj.position = Vector2(ancho_pantalla, suelo_y - (alto_roca * 0.5) + 6.0)
	elif suerte < 86:
		obj.set_meta("tipo", "moneda")
		obj.set_meta("tamano", Vector2(34.0, 34.0))
		visual.material = mat_moneda
		visual.size = Vector2(36.0, 36.0)
		visual.position = -visual.size * 0.5
		obj.position = Vector2(ancho_pantalla, suelo_y - randf_range(28.0, 145.0))
	else:
		obj.set_meta("tipo", "diamante")
		obj.set_meta("tamano", Vector2(36.0, 36.0))
		visual.material = mat_diamante
		visual.size = Vector2(40.0, 40.0)
		visual.position = -visual.size * 0.5
		obj.position = Vector2(ancho_pantalla, suelo_y - randf_range(55.0, 165.0))

	obj.add_child(visual)
	contenedor_obstaculos.add_child(obj)

func _mover_y_verificar_colisiones(delta: float) -> void:
	var rodando: bool = bool(sonic.get("is_rolling")) if "is_rolling" in sonic else false
	var alto_sonic: float = 42.0 if rodando else 72.0
	var rect_sonic: Rect2 = Rect2(sonic.global_position - Vector2(16.0, alto_sonic * 0.5), Vector2(32.0, alto_sonic))

	for obs_node: Node in contenedor_obstaculos.get_children():
		var obs: Node2D = obs_node as Node2D
		if obs == null:
			continue
		obs.position.x -= velocidad_mundo * delta
		if obs.position.x < -100.0:
			obs.queue_free()
			continue

		var tipo: String = String(obs.get_meta("tipo", "roca_pequena"))
		var tam_obs: Vector2 = obs.get_meta("tamano", Vector2(32.0, 36.0)) as Vector2
		var rect_obs: Rect2 = Rect2(obs.global_position - tam_obs * 0.5, tam_obs)

		if rect_sonic.intersects(rect_obs):
			if tipo == "moneda":
				monedas_partida += 1
				distancia_puntos += 30.0
				_animar_pulso_puntos(Color(1.0, 0.90, 0.25))
				obs.queue_free()
			elif tipo == "diamante":
				diamantes_partida += 1
				distancia_puntos += 150.0
				_animar_pulso_puntos(Color(0.35, 0.95, 1.0))
				obs.queue_free()
			elif tipo == "roca_pequena" and rodando:
				distancia_puntos += 50.0
				_animar_pulso_puntos(Color(1.0, 0.65, 0.20))
				obs.queue_free()
			else:
				_terminar_partida()
				break

func _terminar_partida() -> void:
	juego_terminado = true
	if sonic.has_method("morir"):
		sonic.call("morir")

	var puntos_finales: int = int(distancia_puntos)
	var premio_quesos: float = float(puntos_finales * 15 + monedas_partida * 100 + diamantes_partida * 750)
	_guardar_datos_minijuego(puntos_finales, premio_quesos)

	lbl_resumen.text = "PUNTUACIÓN: %d\nMONEDAS DE QUESO: +%d (Total: %d)\nDIAMANTES DE QUESO: +%d (Total: %d)\nQUESOS PARA TU PARTIDA: +%d" % [
		puntos_finales,
		monedas_partida,
		monedas_totales_guardadas,
		diamantes_partida,
		diamantes_totales_guardados,
		int(premio_quesos)
	]

	# Animación elástica de entrada del Panel Game Over
	panel_gameover.pivot_offset = panel_gameover.size * 0.5
	panel_gameover.scale = Vector2(0.5, 0.5)
	panel_gameover.modulate.a = 0.0
	panel_gameover.visible = true
	var tw_go: Tween = panel_gameover.create_tween().set_parallel(true)
	tw_go.tween_property(panel_gameover, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_go.tween_property(panel_gameover, "modulate:a", 1.0, 0.25)

func _cargar_datos_minijuego() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		record_maximo = int(cfg.get_value("minijuegos", "record_sonic", 0))
		monedas_totales_guardadas = int(cfg.get_value("minijuegos", "monedas_queso", 0))
		diamantes_totales_guardados = int(cfg.get_value("minijuegos", "diamantes_queso", 0))

func _guardar_datos_minijuego(pts: int, premio_quesos: float) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")

	if pts > record_maximo:
		record_maximo = pts
		cfg.set_value("minijuegos", "record_sonic", record_maximo)

	monedas_totales_guardadas += monedas_partida
	diamantes_totales_guardados += diamantes_partida
	cfg.set_value("minijuegos", "monedas_queso", monedas_totales_guardadas)
	cfg.set_value("minijuegos", "diamantes_queso", diamantes_totales_guardados)

	var actuales: float = float(cfg.get_value("progreso", "quesos", 0.0))
	var hist: float = float(cfg.get_value("estadisticas", "quesos_historicos", 0.0))
	cfg.set_value("progreso", "quesos", actuales + premio_quesos)
	cfg.set_value("estadisticas", "quesos_historicos", hist + premio_quesos)
	cfg.save("user://partida.cfg")
