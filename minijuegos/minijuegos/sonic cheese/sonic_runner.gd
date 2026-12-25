extends Node2D

#const SHADER_ITEMS: Shader = preload("res://shaders/minijuegos_items.gdshader") errror
const SHADER_ITEMS: Shader = preload("res://minijuegos/shaders/minijuegos_items.gdshader")
const SHADER_ROCA: Shader = preload("res://minijuegos/shaders/roca_queso_pixel.gdshader")

@onready var sonic: CharacterBody2D = $player
@onready var contenedor_obstaculos: Node2D = $Obstaculos
@onready var lbl_puntos: Label = $CapaUI/HUD/LblPuntos
@onready var lbl_record: Label = $CapaUI/HUD/LblRecord
@onready var lbl_estado: Label = get_node_or_null("CapaUI/HUD/LblEstado") as Label
@onready var panel_gameover: PanelContainer = $CapaUI/PanelGameOver
@onready var lbl_resumen: Label = $CapaUI/PanelGameOver/Margen/VBox/LblResumen
@onready var btn_reintentar: Button = $CapaUI/PanelGameOver/Margen/VBox/Botones/BtnReintentar
@onready var btn_salir: Button = $CapaUI/PanelGameOver/Margen/VBox/Botones/BtnSalir

var velocidad_mundo: float = 470.0
var distancia_puntos: float = 0.0
var monedas_partida: int = 0
var diamantes_partida: int = 0

var monedas_totales_guardadas: int = 0
var diamantes_totales_guardados: int = 0
var record_maximo: int = 0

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

	btn_reintentar.pressed.connect(func() -> void: get_tree().reload_current_scene())
	btn_salir.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://esenas/minijuegos.tscn"))

func _process(delta: float) -> void:
	if juego_terminado:
		return

	sonic.position.x = 180.0
	velocidad_mundo = minf(velocidad_mundo + delta * 15.0, 1220.0)
	if "velocidad_actual_mundo" in sonic:
		sonic.set("velocidad_actual_mundo", velocidad_mundo)

	distancia_puntos += (velocidad_mundo * delta) * 0.05

	var total_monedas: int = monedas_totales_guardadas + monedas_partida
	var total_diamantes: int = diamantes_totales_guardados + diamantes_partida

	lbl_puntos.text = "PUNTOS: %d   |   MONEDAS DE QUESO: %d (Total: %d)   |   DIAMANTES: %d (Total: %d)" % [
		int(distancia_puntos),
		monedas_partida,
		total_monedas,
		diamantes_partida,
		total_diamantes
	]
	lbl_record.text = "RÉCORD: %d" % maxi(record_maximo, int(distancia_puntos))

	if lbl_estado != null:
		var rodando: bool = bool(sonic.get("is_rolling")) if "is_rolling" in sonic else false
		var en_suelo: bool = bool(sonic.get("en_suelo")) if "en_suelo" in sonic else sonic.is_on_floor()
		if not en_suelo:
			lbl_estado.text = "SALTANDO (BOLITA)"
		elif rodando:
			lbl_estado.text = "RODAR SPIN ACTIVO (ROMPE ROCAS PEQUEÑAS)"
		else:
			lbl_estado.text = "CORRIENDO: %d km/h  |  ESPACIO/ARRIBA: Saltar  |  ABAJO/S: Rodar" % int(velocidad_mundo * 0.25)

	timer_spawn -= delta
	if timer_spawn <= 0.0:
		_generar_elemento()
		timer_spawn = randf_range(0.85, 1.55) * (490.0 / velocidad_mundo)

	_mover_y_verificar_colisiones(delta)

func _generar_elemento() -> void:
	var suerte: int = randi() % 100
	var obj: Node2D = Node2D.new()
	var visual: ColorRect = ColorRect.new()
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER_ITEMS
	visual.material = mat

	var ancho_pantalla: float = get_viewport().get_visible_rect().size.x + 80.0

	if suerte < 48:
		# ROCA DE QUESO QUE SOBRESALE DEL SUELO
		var es_grande: bool = randf() > 0.55
		var ancho_roca: float = 54.0 if es_grande else 40.0
		var alto_roca: float = 64.0 if es_grande else 44.0
		obj.set_meta("tipo", "roca_grande" if es_grande else "roca_pequena")
		obj.set_meta("tamano", Vector2(ancho_roca * 0.72, alto_roca * 0.80))
		var mat_roca: ShaderMaterial = ShaderMaterial.new()
		mat_roca.shader = SHADER_ROCA
		mat_roca.set_shader_parameter("semilla", randf_range(0.0, 100.0))
		visual.material = mat_roca
		visual.size = Vector2(ancho_roca, alto_roca)
		visual.position = -visual.size * 0.5
		obj.position = Vector2(ancho_pantalla, suelo_y - (alto_roca * 0.48))
	elif suerte < 86:
		# MONEDA DE QUESO
		obj.set_meta("tipo", "moneda")
		obj.set_meta("tamano", Vector2(34.0, 34.0))
		mat.set_shader_parameter("tipo", 1)
		visual.size = Vector2(36.0, 36.0)
		visual.position = -visual.size * 0.5
		obj.position = Vector2(ancho_pantalla, suelo_y - randf_range(28.0, 145.0))
	else:
		# DIAMANTE DE QUESO (mas raro y valioso)
		obj.set_meta("tipo", "diamante")
		obj.set_meta("tamano", Vector2(36.0, 36.0))
		mat.set_shader_parameter("tipo", 2)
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
				obs.queue_free()
			elif tipo == "diamante":
				diamantes_partida += 1
				distancia_puntos += 150.0
				obs.queue_free()
			elif tipo == "roca_pequena" and rodando:
				# Si vas rodando en bola, destruyes las rocas pequenas de queso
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

	lbl_resumen.text = "PUNTUACIÓN: %d\nMONEDAS DE QUESO: +%d (Total: %d)\nDIAMANTES DE QUESO: +%d (Total: %d)\nQUESOS PARA TU PARTIDA: +%d" % [
		puntos_finales,
		monedas_partida,
		monedas_totales_guardadas,
		diamantes_partida,
		diamantes_totales_guardados,
		int(premio_quesos)
	]
	panel_gameover.visible = true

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
