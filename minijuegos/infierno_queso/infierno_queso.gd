extends Control

@onready var arena: Control = $Arena
@onready var lbl_hud: Label = $HUD/LblInfo
@onready var panel_fin: PanelContainer = $PanelFin
@onready var lbl_detalle: Label = $PanelFin/Margen/VBox/LblDetalle
@onready var btn_reintentar: Button = $PanelFin/Margen/VBox/Botones/BtnReintentar
@onready var btn_volver: Button = $PanelFin/Margen/VBox/Botones/BtnVolver

var pos_jugador: Vector2 = Vector2(512.0, 384.0)
var proyectiles: Array[Dictionary] = []
var laseres: Array[Dictionary] = []
var gemas_supremas: Array[Vector2] = []
var tiempo_vivo: float = 0.0
var monedas_ganadas: int = 0
var gemas_ganadas: int = 0
var timer_ataque: float = 0.8
var timer_gema: float = 3.0
var terminado: bool = false

func _ready() -> void:
	panel_fin.visible = false
	pos_jugador = get_viewport_rect().size * 0.5
	btn_reintentar.pressed.connect(_on_btn_reintentar_pressed)
	btn_volver.pressed.connect(_on_btn_volver_pressed)
	if not arena.draw.is_connected(_dibujar_arena):
		arena.draw.connect(_dibujar_arena)

func _on_btn_reintentar_pressed() -> void:
	get_tree().reload_current_scene()

func _on_btn_volver_pressed() -> void:
	get_tree().change_scene_to_file("res://esenas/minijuegos.tscn")

func _obtener_id_mando_activo() -> int:
	var gm: Node = get_node_or_null("/root/GestorMando")
	if gm != null and int(gm.get("mando_activo")) >= 0:
		return int(gm.get("mando_activo"))
	var lista: Array[int] = Input.get_connected_joypads()
	return lista[0] if lista.size() > 0 else -1

func _process(delta: float) -> void:
	if terminado:
		return

	var dt: float = minf(delta, 0.05)
	tiempo_vivo += dt
	var nivel_caos: float = 1.0 + (tiempo_vivo / 12.0)

	# Movimiento libre 360 grados con teclado o joystick
	var mov: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		mov.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		mov.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		mov.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		mov.x += 1.0

	var dev: int = _obtener_id_mando_activo()
	if dev >= 0:
		var joy_vec: Vector2 = Vector2(
			Input.get_joy_axis(dev, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
		)
		if joy_vec.length() > 0.2:
			mov = joy_vec

	if mov.length() > 1.0:
		mov = mov.normalized()

	var tam_vista: Vector2 = get_viewport_rect().size
	pos_jugador += mov * 440.0 * dt
	pos_jugador.x = clampf(pos_jugador.x, 40.0, maxf(41.0, tam_vista.x - 40.0))
	pos_jugador.y = clampf(pos_jugador.y, 80.0, maxf(81.0, tam_vista.y - 40.0))

	# Generar ataques extremos (orbes teledirigidos y laseres de plasma)
	timer_ataque -= dt
	if timer_ataque <= 0.0:
		_lanzar_ataque_infierno(tam_vista, nivel_caos)
		timer_ataque = maxf(0.22, 0.85 / nivel_caos)

	# Generar Gemas Supremas
	timer_gema -= dt
	if timer_gema <= 0.0 and gemas_supremas.size() < 3:
		gemas_supremas.append(Vector2(
			randf_range(90.0, maxf(91.0, tam_vista.x - 90.0)),
			randf_range(120.0, maxf(121.0, tam_vista.y - 90.0))
		))
		timer_gema = 3.2

	_actualizar_peligros(dt, tam_vista)

	lbl_hud.text = "INFIERNO DE FONDUE (EXTREMO)  |  TIEMPO: %.1fs  |  MONEDAS: +%d  |  GEMAS: +%d" % [
		tiempo_vivo, monedas_ganadas, gemas_ganadas
	]
	arena.queue_redraw()

func _lanzar_ataque_infierno(tam: Vector2, caos: float) -> void:
	if randf() > 0.35:
		var borde: int = randi() % 4
		var origen: Vector2 = Vector2.ZERO
		if borde == 0:
			origen = Vector2(randf_range(0.0, tam.x), 60.0)
		elif borde == 1:
			origen = Vector2(randf_range(0.0, tam.x), tam.y)
		elif borde == 2:
			origen = Vector2(0.0, randf_range(60.0, tam.y))
		else:
			origen = Vector2(tam.x, randf_range(60.0, tam.y))

		var dir: Vector2 = (pos_jugador - origen).normalized()
		proyectiles.append({
			"pos": origen,
			"vel": dir * (310.0 + caos * 55.0),
			"radio": randf_range(12.0, 18.0)
		})
	else:
		var horizontal: bool = randf() > 0.5
		var coord: float = randf_range(110.0, maxf(111.0, tam.y - 60.0)) if horizontal else randf_range(60.0, maxf(61.0, tam.x - 60.0))
		laseres.append({
			"horizontal": horizontal,
			"coord": coord,
			"aviso": 0.85,
			"activo": 0.35
		})

func _actualizar_peligros(dt: float, tam: Vector2) -> void:
	for i: int in range(gemas_supremas.size() - 1, -1, -1):
		if pos_jugador.distance_to(gemas_supremas[i]) < 32.0:
			gemas_ganadas += 2
			monedas_ganadas += 6
			gemas_supremas.remove_at(i)

	for i: int in range(proyectiles.size() - 1, -1, -1):
		var p: Dictionary = proyectiles[i]
		var ppos: Vector2 = (p["pos"] as Vector2) + (p["vel"] as Vector2) * dt
		p["pos"] = ppos
		if ppos.x < -50.0 or ppos.x > tam.x + 50.0 or ppos.y < 30.0 or ppos.y > tam.y + 50.0:
			proyectiles.remove_at(i)
			continue
		if pos_jugador.distance_to(ppos) < (14.0 + float(p["radio"])):
			_morir_infierno()
			return

	for i: int in range(laseres.size() - 1, -1, -1):
		var l: Dictionary = laseres[i]
		var aviso: float = float(l["aviso"])
		if aviso > 0.0:
			l["aviso"] = aviso - dt
		else:
			var activo: float = float(l["activo"]) - dt
			l["activo"] = activo
			var horiz: bool = bool(l["horizontal"])
			var coord: float = float(l["coord"])
			var dist_laser: float = absf(pos_jugador.y - coord) if horiz else absf(pos_jugador.x - coord)
			if dist_laser < 18.0:
				_morir_infierno()
				return
			if activo <= 0.0:
				laseres.remove_at(i)

func _dibujar_arena() -> void:
	var tam: Vector2 = get_viewport_rect().size
	arena.draw_line(Vector2(0.0, 60.0), Vector2(tam.x, 60.0), Color(1.0, 0.35, 0.15, 0.35), 2.0)

	for l: Dictionary in laseres:
		var horiz: bool = bool(l["horizontal"])
		var c: float = float(l["coord"])
		var p1: Vector2 = Vector2(0.0, c) if horiz else Vector2(c, 60.0)
		var p2: Vector2 = Vector2(tam.x, c) if horiz else Vector2(c, tam.y)
		if float(l["aviso"]) > 0.0:
			arena.draw_line(p1, p2, Color(1.0, 0.2, 0.1, 0.35), 4.0)
		else:
			arena.draw_line(p1, p2, Color(1.0, 0.85, 0.2, 1.0), 22.0)
			arena.draw_line(p1, p2, Color(1.0, 0.15, 0.05, 0.9), 10.0)

	for g: Vector2 in gemas_supremas:
		arena.draw_circle(g, 15.0, Color(0.2, 0.95, 1.0, 1.0))
		arena.draw_circle(g, 8.0, Color.WHITE)

	for p: Dictionary in proyectiles:
		var ppos: Vector2 = p["pos"] as Vector2
		var r: float = float(p["radio"])
		arena.draw_circle(ppos, r, Color(1.0, 0.28, 0.05, 1.0))
		arena.draw_circle(ppos, r * 0.55, Color(1.0, 0.92, 0.30, 1.0))

	arena.draw_circle(pos_jugador, 16.0, Color(1.0, 0.86, 0.15, 1.0))
	arena.draw_arc(pos_jugador, 17.0, 0.0, TAU, 24, Color.WHITE, 2.5)

func _morir_infierno() -> void:
	terminado = true
	var bono_tiempo_monedas: int = int(tiempo_vivo * 1.5)
	var bono_tiempo_gemas: int = int(tiempo_vivo / 6.0)
	monedas_ganadas += bono_tiempo_monedas
	gemas_ganadas += bono_tiempo_gemas
	var premio_quesos: float = float(int(tiempo_vivo * 850.0) + gemas_ganadas * 2500)

	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")
	cfg.set_value("minijuegos", "monedas_queso", int(cfg.get_value("minijuegos", "monedas_queso", 0)) + monedas_ganadas)
	cfg.set_value("minijuegos", "diamantes_queso", int(cfg.get_value("minijuegos", "diamantes_queso", 0)) + gemas_ganadas)
	cfg.set_value("progreso", "quesos", float(cfg.get_value("progreso", "quesos", 0.0)) + premio_quesos)
	cfg.set_value("estadisticas", "quesos_historicos", float(cfg.get_value("estadisticas", "quesos_historicos", 0.0)) + premio_quesos)
	cfg.save("user://partida.cfg")

	var hud: Node = get_node_or_null("/root/HUDDivisas")
	if hud != null and hud.has_method("recargar_desde_disco"):
		hud.call("recargar_desde_disco")

	lbl_detalle.text = "SOBREVIVISTE: %.1f SEGUNDOS\nMONEDAS EXTREMAS: +%d\nGEMAS SUPREMAS: +%d\nQUESOS GANADOS: +%d" % [
		tiempo_vivo, monedas_ganadas, gemas_ganadas, int(premio_quesos)
	]
	panel_fin.visible = true
	btn_reintentar.grab_focus()
