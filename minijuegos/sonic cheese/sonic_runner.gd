extends Node2D

const SHADER_ITEMS: Shader = preload("res://minijuegos/shaders/minijuegos_items.gdshader")
const SHADER_ROCA: Shader = preload("res://minijuegos/shaders/roca_queso_pixel.gdshader")

@onready var cielo: ColorRect = $CapaFondo/Cielo
@onready var visual_suelo: ColorRect = $SueloQueso/VisualQueso
@onready var sonic: CharacterBody2D = $player
@onready var contenedor_obstaculos: Node2D = $Obstaculos
@onready var lbl_puntos: Label = $CapaUI/HUD/LblPuntos
@onready var lbl_record: Label = $CapaUI/HUD/LblRecord
@onready var lbl_estado: Label = get_node_or_null("CapaUI/HUD/LblEstado") as Label
@onready var panel_gameover: PanelContainer = $CapaUI/PanelGameOver
@onready var lbl_resumen: Label = $CapaUI/PanelGameOver/Margen/VBox/LblResumen
@onready var btn_reintentar: Button = $CapaUI/PanelGameOver/Margen/VBox/Botones/BtnReintentar
@onready var btn_salir: Button = $CapaUI/PanelGameOver/Margen/VBox/Botones/BtnSalir

var velocidad_base: float = 470.0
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
	panel_gameover.visible = false

	if sonic.has_node("Camera2D"):
		var cam: Camera2D = sonic.get_node("Camera2D") as Camera2D
		if cam != null:
			cam.enabled = false

	sonic.position.x = 180.0
	if "velocidad_actual_mundo" in sonic:
		sonic.set("velocidad_actual_mundo", velocidad_mundo)

	btn_reintentar.pressed.connect(_on_btn_reintentar_pressed)
	btn_salir.pressed.connect(_on_btn_salir_pressed)

func _on_btn_reintentar_pressed() -> void:
	get_tree().reload_current_scene()

func _on_btn_salir_pressed() -> void:
	get_tree().change_scene_to_file("res://esenas/minijuegos.tscn")

func _obtener_id_mando_activo() -> int:
	var mandos := Input.get_connected_joypads()
	if mandos.is_empty():
		return 0
	var gm := get_node_or_null("/root/GestorMando")
	if gm != null:
		var uid = gm.get("ultimo_mando_activo")
		if typeof(uid) == TYPE_INT and uid >= 0 and (uid in mandos):
			return uid
	return mandos[0]

func _process(delta: float) -> void:
	if juego_terminado:
		return

	var dt: float = minf(delta, 0.05)

	# Aceleracion progresiva base
	velocidad_base = minf(velocidad_base + dt * 14.0, 1150.0)

	# Control del jugador sobre la velocidad: D/Derecha/R1 acelera, A/Izquierda/L1 frena
	var dev: int = _obtener_id_mando_activo()
	var joy_turbo: bool = dev >= 0 and Input.is_joy_button_pressed(dev, JOY_BUTTON_RIGHT_SHOULDER)
	var joy_freno: bool = dev >= 0 and Input.is_joy_button_pressed(dev, JOY_BUTTON_LEFT_SHOULDER)
	var cm_s: Node = get_node_or_null("/root/ControlesMoviles")
	var acelerando: bool = (cm_s != null and bool(cm_s.get("sonic_turbo"))) or (get_node_or_null("/root/GestorMando") != null and bool(get_node("/root/GestorMando").get("boton_r_presionado"))) or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or joy_turbo
	var frenando: bool = (cm_s != null and bool(cm_s.get("sonic_frenar"))) or (get_node_or_null("/root/GestorMando") != null and bool(get_node("/root/GestorMando").get("boton_l_presionado"))) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or joy_freno

	var factor_velocidad: float = 1.0
	var target_x: float = 180.0
	var modo_txt: String = "NORMAL"
	if acelerando and not frenando:
		factor_velocidad = 1.42
		target_x = 245.0
		modo_txt = "TURBO x1.4"
	elif frenando and not acelerando:
		factor_velocidad = 0.62
		target_x = 135.0
		modo_txt = "FRENO x0.6"

	velocidad_mundo = lerpf(velocidad_mundo, velocidad_base * factor_velocidad, minf(dt * 8.0, 1.0))
	sonic.position.x = lerpf(sonic.position.x, target_x, minf(dt * 7.0, 1.0))

	if "velocidad_actual_mundo" in sonic:
		sonic.set("velocidad_actual_mundo", velocidad_mundo)

	# Sincronizar velocidad de shaders (Suelo de queso y Nubes del cielo)
	var ratio_shader: float = velocidad_mundo / 470.0
	if visual_suelo != null and visual_suelo.material is ShaderMaterial:
		(visual_suelo.material as ShaderMaterial).set_shader_parameter("velocidad_movimiento", 0.45 * ratio_shader)

	tiempo_carrera += dt
	if cielo != null and cielo.material is ShaderMaterial:
		var mat_cielo: ShaderMaterial = cielo.material as ShaderMaterial
		var fase: float = (tiempo_carrera / duracion_ciclo_dia) * TAU
		mat_cielo.set_shader_parameter("hora_dia", 0.5 - 0.5 * cos(fase))
		mat_cielo.set_shader_parameter("velocidad_nubes", 0.35 * ratio_shader)

	distancia_puntos += (velocidad_mundo * dt) * 0.055
	var pts_int: int = int(distancia_puntos)
	if pts_int > record_maximo:
		record_superado_en_partida = true

	var total_monedas: int = monedas_totales_guardadas + monedas_partida
	var total_diamantes: int = diamantes_totales_guardados + diamantes_partida

	lbl_puntos.text = "PUNTOS: %d   |   MONEDAS: %d (Total: %d)   |   GEMAS: %d (Total: %d)" % [
		pts_int, monedas_partida, total_monedas, diamantes_partida, total_diamantes
	]
	lbl_record.text = "RECORD: %d" % maxi(record_maximo, pts_int)

	if lbl_estado != null:
		lbl_estado.text = "%s (%d km/h) | A/D: Frenar/Turbo | ESPACIO: Saltar | S: Rodar" % [modo_txt, int(velocidad_mundo * 0.25)]

	timer_spawn -= dt
	if timer_spawn <= 0.0:
		_generar_elemento()
		timer_spawn = randf_range(0.85, 1.55) * (490.0 / maxf(velocidad_mundo, 1.0))

	_mover_y_verificar_colisiones(dt)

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
		var mat_roca: ShaderMaterial = ShaderMaterial.new()
		mat_roca.shader = SHADER_ROCA
		mat_roca.set_shader_parameter("semilla", randf_range(0.0, 100.0))
		visual.material = mat_roca
		visual.size = Vector2(ancho_roca, alto_roca)
		visual.position = -visual.size * 0.5
		obj.position = Vector2(ancho_pantalla, suelo_y - (alto_roca * 0.5) + 6.0)
	elif suerte < 86:
		obj.set_meta("tipo", "moneda")
		obj.set_meta("tamano", Vector2(34.0, 34.0))
		var mat_item: ShaderMaterial = ShaderMaterial.new()
		mat_item.shader = SHADER_ITEMS
		mat_item.set_shader_parameter("tipo", 1)
		visual.material = mat_item
		visual.size = Vector2(36.0, 36.0)
		visual.position = -visual.size * 0.5
		obj.position = Vector2(ancho_pantalla, suelo_y - randf_range(28.0, 145.0))
	else:
		obj.set_meta("tipo", "diamante")
		obj.set_meta("tamano", Vector2(36.0, 36.0))
		var mat_diam: ShaderMaterial = ShaderMaterial.new()
		mat_diam.shader = SHADER_ITEMS
		mat_diam.set_shader_parameter("tipo", 2)
		visual.material = mat_diam
		visual.size = Vector2(40.0, 40.0)
		visual.position = -visual.size * 0.5
		obj.position = Vector2(ancho_pantalla, suelo_y - randf_range(55.0, 165.0))

	obj.add_child(visual)
	contenedor_obstaculos.add_child(obj)

func _mover_y_verificar_colisiones(dt: float) -> void:
	var rodando: bool = bool(sonic.get("is_rolling")) if "is_rolling" in sonic else false
	var alto_sonic: float = 42.0 if rodando else 72.0
	var rect_sonic: Rect2 = Rect2(sonic.global_position - Vector2(16.0, alto_sonic * 0.5), Vector2(32.0, alto_sonic))

	for obs_node: Node in contenedor_obstaculos.get_children():
		var obs: Node2D = obs_node as Node2D
		if obs == null:
			continue
		obs.position.x -= velocidad_mundo * dt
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
				obs.queue_free()
			elif tipo == "diamante":
				diamantes_partida += 1
				distancia_puntos += 150.0
				obs.queue_free()
			elif tipo == "roca_pequena" and rodando:
				distancia_puntos += 50.0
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

	var aviso_record: String = " (NUEVO RECORD)" if record_superado_en_partida else ""
	lbl_resumen.text = "PUNTUACION: %d%s\nMONEDAS DE QUESO: +%d (Total: %d)\nGEMAS DE QUESO: +%d (Total: %d)\nQUESOS PARA TU PARTIDA: +%d" % [
		puntos_finales, aviso_record, monedas_partida, monedas_totales_guardadas, diamantes_partida, diamantes_totales_guardados, int(premio_quesos)
	]
	panel_gameover.visible = true
	btn_reintentar.grab_focus()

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

	var hud: Node = get_node_or_null("/root/HUDDivisas")
	if hud != null and hud.has_method("recargar_desde_disco"):
		hud.call("recargar_desde_disco")
