extends Control

const TEX_MAPA: Texture2D = preload("res://texturas/MAPA PACMAN.png")
const TEX_PACMAN: Texture2D = preload("res://texturas/pacman sprites echos por omega xd.png")
const TEX_MUERTE: Texture2D = preload("res://texturas/pacman srpites muriendose.png")

const TEX_GHOST_ABAJO: Texture2D = preload("res://texturas/ghosts/fantasma.png")
const TEX_GHOST_ARRIBA: Texture2D = preload("res://texturas/ghosts/fantasma arriba.png")
const TEX_GHOST_DER: Texture2D = preload("res://texturas/ghosts/fantasma derecha.png")
const TEX_GHOST_IZQ: Texture2D = preload("res://texturas/ghosts/fantasma isquierda.png")
const TEX_GHOST_BLUE1: Texture2D = preload("res://texturas/ghosts/blue_ghost.png")
const TEX_GHOST_BLUE2: Texture2D = preload("res://texturas/ghosts/blue_ghost frame dos de parpadeo.png")

const SHADER_FANTASMA: Shader = preload("res://minijuegos/shaders/fantasma_pacman.gdshader")
const FUENTE_CHEESE: FontFile = preload("res://fonts/cheese/Cheese-Regular.otf")
const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")

const RUTA_QUESOS_PWR: String = "res://texturas/99_ingredients/ingredients_png/cheese_png/"
const LISTA_POWERUPS: Array[Dictionary] = [
	{ "archivo": "cheddar.png",             "nombre": "CHEDDAR TURBO",        "efecto": "velocidad",    "color": Color(1.0, 0.75, 0.10) },
	{ "archivo": "goudse.png",              "nombre": "GOUDA VELOZ",          "efecto": "velocidad",    "color": Color(1.0, 0.82, 0.20) },
	{ "archivo": "maasdam.png",             "nombre": "MAASDAM SÓNICO",       "efecto": "velocidad",    "color": Color(1.0, 0.88, 0.30) },
	{ "archivo": "mozzarella.png",          "nombre": "MOZZARELLA GLACIAL",   "efecto": "congelar",     "color": Color(0.45, 0.90, 1.0) },
	{ "archivo": "cottage.png",             "nombre": "COTTAGE ÁRTICO",       "efecto": "congelar",     "color": Color(0.60, 0.95, 1.0) },
	{ "archivo": "mascarpone.png",          "nombre": "MASCARPONE HELADO",    "efecto": "congelar",     "color": Color(0.75, 0.98, 1.0) },
	{ "archivo": "parmigiano_reggiano.png", "nombre": "IMÁN PARMIGIANO",      "efecto": "iman",         "color": Color(0.95, 0.45, 1.0) },
	{ "archivo": "camembert.png",           "nombre": "IMÁN CAMEMBERT",       "efecto": "iman",         "color": Color(0.85, 0.35, 1.0) },
	{ "archivo": "maroilles.png",           "nombre": "IMÁN MAROILLES",       "efecto": "iman",         "color": Color(1.0, 0.40, 0.85) },
	{ "archivo": "aaruul.png",              "nombre": "ESCUDO AARUUL",        "efecto": "escudo",       "color": Color(0.35, 1.0, 0.55) },
	{ "archivo": "qurut.png",               "nombre": "ESCUDO QURUT",         "efecto": "escudo",       "color": Color(0.25, 0.95, 0.45) },
	{ "archivo": "panir.png",               "nombre": "ESCUDO PANIR",         "efecto": "escudo",       "color": Color(0.50, 1.0, 0.65) },
	{ "archivo": "mizithra.png",            "nombre": "FIEBRE MIZITHRA x3",   "efecto": "fiebre",       "color": Color(1.0, 0.30, 0.25) },
	{ "archivo": "rubing.png",              "nombre": "FIEBRE RUBING x3",     "efecto": "fiebre",       "color": Color(1.0, 0.25, 0.40) },
	{ "archivo": "valencay.png",            "nombre": "FIEBRE VALENÇAY x3",   "efecto": "fiebre",       "color": Color(1.0, 0.50, 0.15) }
]

const MAPA_ARCADE: Array[String] = [
	"############################",
	"#............##............#",
	"#.####.#####.##.#####.####.#",
	"#o####.#####.##.#####.####o#",
	"#.####.#####.##.#####.####.#",
	"#..........................#",
	"#.####.##.########.##.####.#",
	"#.####.##.########.##.####.#",
	"#......##....##....##......#",
	"######.##### ## #####.######",
	"     #.##### ## #####.#     ",
	"     #.##          ##.#     ",
	"     #.## ###--### ##.#     ",
	"######.## # G  G # ##.######",
	"      .   # G  G #   .      ",
	"######.## #      # ##.######",
	"     #.## ######## ##.#     ",
	"     #.##          ##.#     ",
	"     #.## ######## ##.#     ",
	"######.## ######## ##.######",
	"#............##............#",
	"#.####.#####.##.#####.####.#",
	"#.####.#####.##.#####.####.#",
	"#o..##.......P........##..o#",
	"###.##.##.########.##.##.###",
	"###.##.##.########.##.##.###",
	"#......##....##....##......#",
	"#.##########.##.##########.#",
	"#.##########.##.##########.#",
	"#..........................#",
	"############################"
]

@onready var carcasa: Control = $CarcasaMaquina
@onready var tablero: Control = $CarcasaMaquina/LayoutCabina/BiselMonitor/CentroTablero/Tablero
@onready var panel_mandos: Control = $CarcasaMaquina/LayoutCabina/PanelMandosArcade
@onready var lbl_hud: Label = $CarcasaMaquina/LayoutCabina/HUD/LblInfo
@onready var panel_fin: PanelContainer = $PanelFin
@onready var lbl_fin_titulo: Label = $PanelFin/Margen/VBox/LblTitulo
@onready var lbl_fin_detalle: Label = $PanelFin/Margen/VBox/LblDetalle
@onready var btn_reintentar: Button = $PanelFin/Margen/VBox/Botones/BtnReintentar
@onready var btn_volver: Button = $PanelFin/Margen/VBox/Botones/BtnVolver

var texturas_quesos: Dictionary = {}
var grilla: Array[String] = []
var pos_jugador: Vector2 = Vector2(13.0, 23.0)
var pos_inicial_jugador: Vector2 = Vector2(13.0, 23.0)
var dir_actual: Vector2 = Vector2.ZERO
var dir_deseada: Vector2 = Vector2.ZERO
var fantasmas: Array[Dictionary] = []

var nivel_actual: int = 1
var vidas: int = 3
var transicion_nivel: float = 0.0

var powerup_mapa: Dictionary = {}
var timer_spawn_powerup: float = 5.0

var tiempo_ready: float = 1.8
var tiempo_ciclo_ia: float = 0.0
var combo_fantasmas: int = 0

var tiempo_poder: float = 0.0
var tiempo_velocidad: float = 0.0
var tiempo_congelar: float = 0.0
var tiempo_iman: float = 0.0
var tiene_escudo: bool = false
var tiempo_fiebre: float = 0.0
var texto_ultimo_powerup: String = ""
var timer_banner_pwr: float = 0.0

var puntos: int = 0
var record_pacman: int = 0
var monedas_ganadas: int = 0
var gemas_ganadas: int = 0
var bolitas_restantes: int = 0

var muriendo: bool = false
var timer_muerte: float = 0.0
var terminado: bool = false

var celda_w: float = 18.0
var celda_h: float = 18.0

var sfx_player: AudioStreamPlayer
var sfx_playback: AudioStreamGeneratorPlayback
var waka_alternar: bool = false

func _ready() -> void:
	panel_fin.visible = false
	btn_reintentar.pressed.connect(func() -> void: get_tree().reload_current_scene())
	btn_volver.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://esenas/minijuegos.tscn"))
	tablero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	
	_cargar_record()
	_iniciar_audio_retro()
	
	for item: Dictionary in LISTA_POWERUPS:
		var arch: String = item["archivo"] as String
		var ruta_completa: String = RUTA_QUESOS_PWR + arch
		if ResourceLoader.exists(ruta_completa):
			texturas_quesos[arch] = load(ruta_completa)
	
	get_viewport().size_changed.connect(_ajustar_tamano_mapa_completo)
	panel_mandos.draw.connect(_dibujar_panel_arcade)
	nivel_actual = 1
	vidas = 3
	_iniciar_nivel(nivel_actual)

func _poner_celda(cx: int, cy: int, ch: String) -> void:
	var fila: String = grilla[cy]
	grilla[cy] = fila.substr(0, cx) + ch + fila.substr(cx + 1)

func _iniciar_audio_retro() -> void:
	sfx_player = AudioStreamPlayer.new()
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.25
	sfx_player.stream = gen
	sfx_player.volume_db = -12.0
	add_child(sfx_player)
	sfx_player.play()
	sfx_playback = sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _tocar_tono_retro(freq_ini: float, freq_fin: float, duracion: float) -> void:
	if sfx_playback == null:
		return
	var rate: float = 22050.0
	var muestras: int = mini(int(rate * duracion), sfx_playback.get_frames_available())
	var fase: float = 0.0
	for i: int in range(muestras):
		var t: float = float(i) / float(maxi(muestras, 1))
		var freq: float = lerpf(freq_ini, freq_fin, t)
		fase += freq / rate
		var onda: float = 0.35 if fmod(fase, 1.0) < 0.5 else -0.35
		sfx_playback.push_frame(Vector2(onda, onda))

func _cargar_record() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		record_pacman = int(cfg.get_value("minijuegos", "record_pacman", 0))

func _ajustar_tamano_mapa_completo() -> void:
	if grilla.is_empty():
		return
	var tam_ventana: Vector2 = get_viewport_rect().size
	var ancho_cabina: float = clampf(tam_ventana.x * 0.62, 540.0, 820.0)
	carcasa.offset_left = -ancho_cabina * 0.5
	carcasa.offset_right = ancho_cabina * 0.5

	var alto_disponible_monitor: float = maxf(tam_ventana.y - 210.0, 320.0)
	var ancho_disponible_monitor: float = ancho_cabina - 64.0

	var prop_mapa: float = float(TEX_MAPA.get_width()) / float(max(TEX_MAPA.get_height(), 1))
	var alto_final: float = alto_disponible_monitor
	var ancho_final: float = alto_final * prop_mapa

	if ancho_final > ancho_disponible_monitor:
		ancho_final = ancho_disponible_monitor
		alto_final = ancho_final / prop_mapa

	tablero.custom_minimum_size = Vector2(ancho_final, alto_final)
	tablero.size = Vector2(ancho_final, alto_final)
	celda_w = ancho_final / float(grilla[0].length())
	celda_h = alto_final / float(grilla.size())
	_actualizar_sprites_fantasmas()

func _iniciar_nivel(num_nivel: int) -> void:
	for f: Dictionary in fantasmas:
		if f.has("nodo") and is_instance_valid(f["nodo"]):
			(f["nodo"] as Node).queue_free()
	
	grilla = MAPA_ARCADE.duplicate()
	fantasmas.clear()
	bolitas_restantes = 0
	muriendo = false
	terminado = false
	tiempo_ready = 1.8
	tiempo_ciclo_ia = 0.0
	tiempo_poder = 0.0
	tiempo_velocidad = 0.0
	tiempo_congelar = 0.0
	tiempo_iman = 0.0
	tiempo_fiebre = 0.0
	dir_actual = Vector2.LEFT
	dir_deseada = Vector2.LEFT
	powerup_mapa.clear()
	timer_spawn_powerup = 4.5

	var estilos_fantasmas: Array[Dictionary] = [
		{ "color": Color(1.0, 0.14, 0.14), "esquina": Vector2(25, 1),  "rol": "blinky" },
		{ "color": Color(1.0, 0.68, 0.88), "esquina": Vector2(2, 1),   "rol": "pinky" },
		{ "color": Color(0.0, 0.92, 0.96), "esquina": Vector2(26, 29), "rol": "inky" },
		{ "color": Color(1.0, 0.70, 0.18), "esquina": Vector2(1, 29),  "rol": "clyde" },
		{ "color": Color(0.45, 1.0, 0.35), "esquina": Vector2(13, 1),  "rol": "blinky" },
		{ "color": Color(0.85, 0.35, 1.0), "esquina": Vector2(14, 29), "rol": "pinky" },
		{ "color": Color(1.0, 0.95, 0.30), "esquina": Vector2(25, 14), "rol": "inky" },
		{ "color": Color(1.0, 0.40, 0.55), "esquina": Vector2(2, 14),  "rol": "clyde" }
	]

	var spawns_casa: Array[Vector2] = []
	for y: int in range(grilla.size()):
		var fila: String = grilla[y]
		for x: int in range(fila.length()):
			var ch: String = fila.substr(x, 1)
			if ch == "." or ch == "o":
				bolitas_restantes += 1
			elif ch == "P":
				pos_inicial_jugador = Vector2(float(x), float(y))
				pos_jugador = pos_inicial_jugador
				_poner_celda(x, y, " ")
			elif ch == "G":
				spawns_casa.append(Vector2(float(x), float(y)))
				_poner_celda(x, y, " ")

	# En nivel 1 hay 4 fantasmas; por cada nivel sube +1 fantasma extra (hasta 10 máximo)
	var total_fantasmas: int = mini(4 + (num_nivel - 1), 10)
	for i: int in range(total_fantasmas):
		var est: Dictionary = estilos_fantasmas[i % estilos_fantasmas.size()]
		var spawn_pos: Vector2 = spawns_casa[i % spawns_casa.size()]
		var spr: TextureRect = TextureRect.new()
		spr.texture = TEX_GHOST_ARRIBA
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spr.z_index = 5
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = SHADER_FANTASMA
		mat.set_shader_parameter("color_fantasma", est["color"])
		mat.set_shader_parameter("usar_color_original", false)
		spr.material = mat
		tablero.add_child(spr)
		fantasmas.append({
			"pos": spawn_pos,
			"spawn": spawn_pos,
			"dir": Vector2.UP,
			"color": est["color"],
			"esquina": est["esquina"],
			"rol": est["rol"],
			"en_casa": true,
			"retardo": float(i) * maxf(1.2 - float(num_nivel - 1) * 0.12, 0.35),
			"nodo": spr,
			"material": mat
		})

	_ajustar_tamano_mapa_completo()
	if not tablero.draw.is_connected(_dibujar_tablero):
		tablero.draw.connect(_dibujar_tablero)

func _reaparecer_tras_perder_vida() -> void:
	muriendo = false
	tiempo_ready = 1.6
	pos_jugador = pos_inicial_jugador
	dir_actual = Vector2.LEFT
	dir_deseada = Vector2.LEFT
	tiempo_poder = 0.0
	for i: int in range(fantasmas.size()):
		var f: Dictionary = fantasmas[i]
		f["pos"] = f["spawn"]
		f["dir"] = Vector2.UP
		f["en_casa"] = true
		f["retardo"] = float(i) * 0.9

func _actualizar_sprites_fantasmas() -> void:
	var tam_f: Vector2 = Vector2(celda_w * 1.55, celda_h * 1.55)
	for f: Dictionary in fantasmas:
		var spr: TextureRect = f.get("nodo") as TextureRect
		var mat: ShaderMaterial = f.get("material") as ShaderMaterial
		if spr == null or mat == null:
			continue
		var fpos: Vector2 = f["pos"] as Vector2
		var cf: Vector2 = Vector2((fpos.x + 0.5) * celda_w, (fpos.y + 0.5) * celda_h)
		spr.size = tam_f
		spr.position = cf - tam_f * 0.5
		spr.visible = not muriendo and transicion_nivel <= 0.0
		if tiempo_poder > 0.0:
			mat.set_shader_parameter("usar_color_original", true)
			var parpadeo: bool = tiempo_poder < 2.2 and int(float(Time.get_ticks_msec()) * 0.012) % 2 == 0
			spr.texture = TEX_GHOST_BLUE2 if parpadeo else TEX_GHOST_BLUE1
		elif tiempo_congelar > 0.0:
			mat.set_shader_parameter("usar_color_original", false)
			mat.set_shader_parameter("color_fantasma", Color(0.55, 0.92, 1.0))
		else:
			mat.set_shader_parameter("usar_color_original", false)
			mat.set_shader_parameter("color_fantasma", f["color"])
			var fdir: Vector2 = f["dir"] as Vector2
			if fdir == Vector2.UP:
				spr.texture = TEX_GHOST_ARRIBA
			elif fdir == Vector2.LEFT:
				spr.texture = TEX_GHOST_IZQ
			elif fdir == Vector2.RIGHT:
				spr.texture = TEX_GHOST_DER
			else:
				spr.texture = TEX_GHOST_ABAJO

func _process(delta: float) -> void:
	panel_mandos.queue_redraw()
	if terminado:
		return

	# Transición automática al siguiente nivel (parpadeo clásico del laberinto)
	if transicion_nivel > 0.0:
		transicion_nivel -= delta
		lbl_hud.text = "★ ¡NIVEL %d COMPLETADO! -> NIVEL %d (VELOCIDAD +) ★" % [nivel_actual, nivel_actual + 1]
		_actualizar_sprites_fantasmas()
		tablero.queue_redraw()
		if transicion_nivel <= 0.0:
			nivel_actual += 1
			monedas_ganadas += 5
			gemas_ganadas += 1
			_iniciar_nivel(nivel_actual)
		return

	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP):
		dir_deseada = Vector2.UP
	elif Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN):
		dir_deseada = Vector2.DOWN
	elif Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
		dir_deseada = Vector2.LEFT
	elif Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
		dir_deseada = Vector2.RIGHT

	var joy_axis: Vector2 = Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	var cm_p: Node = get_node_or_null("/root/ControlesMoviles")
	if cm_p != null:
		var dt: Vector2 = cm_p.get("dir_tactil") as Vector2
		if dt != Vector2.ZERO:
			dir_deseada = dt
			cm_p.set("dir_tactil", Vector2.ZERO)
	var gm_p: Node = get_node_or_null("/root/GestorMando")
	if gm_p != null:
		var vd: Vector2 = gm_p.get("vector_direccion")
		if vd.length() > 0.35:
			joy_axis = vd
	if joy_axis.length() > 0.35:
		if absf(joy_axis.x) > absf(joy_axis.y):
			dir_deseada = Vector2.RIGHT if joy_axis.x > 0.0 else Vector2.LEFT
		else:
			dir_deseada = Vector2.DOWN if joy_axis.y > 0.0 else Vector2.UP

	if tiempo_ready > 0.0:
		tiempo_ready = maxf(tiempo_ready - delta, 0.0)
		lbl_hud.text = "LVL %d  |  VIDAS: %s  |  1UP: %05d  |  ¡READY!" % [nivel_actual, "♥".repeat(vidas), puntos]
		_actualizar_sprites_fantasmas()
		tablero.queue_redraw()
		return

	if muriendo:
		timer_muerte += delta
		_actualizar_sprites_fantasmas()
		tablero.queue_redraw()
		if timer_muerte >= 1.25:
			vidas -= 1
			if vidas > 0:
				_reaparecer_tras_perder_vida()
			else:
				muriendo = false
				_finalizar_partida()
		return

	tiempo_ciclo_ia += delta
	tiempo_poder = maxf(tiempo_poder - delta, 0.0)
	if tiempo_poder == 0.0:
		combo_fantasmas = 0
	tiempo_velocidad = maxf(tiempo_velocidad - delta, 0.0)
	tiempo_congelar = maxf(tiempo_congelar - delta, 0.0)
	tiempo_iman = maxf(tiempo_iman - delta, 0.0)
	tiempo_fiebre = maxf(tiempo_fiebre - delta, 0.0)
	timer_banner_pwr = maxf(timer_banner_pwr - delta, 0.0)

	if powerup_mapa.is_empty():
		timer_spawn_powerup -= delta
		if timer_spawn_powerup <= 0.0:
			_generar_queso_powerup()
	else:
		powerup_mapa["vida"] = float(powerup_mapa["vida"]) - delta
		if float(powerup_mapa["vida"]) <= 0.0:
			powerup_mapa.clear()
			timer_spawn_powerup = 6.0

	# Escalado progresivo por nivel: +0.5 velocidad para Pac-Man y +0.6 velocidad para Fantasmas
	var vel_base_pacman: float = 7.3 + float(nivel_actual - 1) * 0.5
	var vel_jugador: float = (vel_base_pacman + 2.8) if tiempo_velocidad > 0.0 else vel_base_pacman
	_mover_jugador_arcade(delta * vel_jugador)
	if tiempo_iman > 0.0:
		_aplicar_iman_semillas()

	if tiempo_congelar <= 0.0:
		var vel_base_fant: float = 5.6 + float(nivel_actual - 1) * 0.6
		var vel_fant: float = (vel_base_fant * 0.65) if tiempo_poder > 0.0 else vel_base_fant
		_mover_fantasmas_arcade(delta, vel_fant)
	else:
		for f: Dictionary in fantasmas:
			if (f["pos"] as Vector2).distance_to(pos_jugador) < 0.72:
				_comer_fantasma(f)

	var estado_pwr: String = ""
	if timer_banner_pwr > 0.0:
		estado_pwr = " | ★ %s" % texto_ultimo_powerup
	elif tiene_escudo:
		estado_pwr = " | ESCUDO"
	elif tiempo_fiebre > 0.0:
		estado_pwr = " | x3 (%.1fs)" % tiempo_fiebre
	elif tiempo_congelar > 0.0:
		estado_pwr = " | HIELO (%.1fs)" % tiempo_congelar
	elif tiempo_iman > 0.0:
		estado_pwr = " | IMÁN (%.1fs)" % tiempo_iman
	elif tiempo_velocidad > 0.0:
		estado_pwr = " | TURBO (%.1fs)" % tiempo_velocidad

	lbl_hud.text = "LVL %d | %s | 1UP: %05d | 🪙+%d 💎+%d%s" % [
		nivel_actual, "♥".repeat(vidas), puntos, monedas_ganadas, gemas_ganadas, estado_pwr
	]
	_actualizar_sprites_fantasmas()
	tablero.queue_redraw()

func _dibujar_panel_arcade() -> void:
	var w: float = panel_mandos.size.x
	var h: float = panel_mandos.size.y
	panel_mandos.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.11, 0.09, 0.16))
	panel_mandos.draw_line(Vector2(0.0, 2.0), Vector2(w, 2.0), Color(1.0, 0.80, 0.16), 3.0)
	var base_joy: Vector2 = Vector2(w * 0.24, h * 0.56)
	panel_mandos.draw_circle(base_joy, 22.0, Color(0.04, 0.04, 0.06))
	panel_mandos.draw_arc(base_joy, 22.0, 0.0, TAU, 24, Color(0.35, 0.35, 0.45), 2.5)
	var inclinacion: Vector2 = dir_actual * 10.0
	panel_mandos.draw_line(base_joy, base_joy + inclinacion + Vector2(0.0, -10.0), Color(0.75, 0.78, 0.85), 5.0)
	panel_mandos.draw_circle(base_joy + inclinacion + Vector2(0.0, -14.0), 12.0, Color(0.95, 0.16, 0.14))
	panel_mandos.draw_circle(base_joy + inclinacion + Vector2(-3.0, -17.0), 3.5, Color(1.0, 0.75, 0.75))
	var centro_coin: Vector2 = Vector2(w * 0.50, h * 0.50)
	panel_mandos.draw_rect(Rect2(centro_coin - Vector2(46.0, 20.0), Vector2(92.0, 40.0)), Color(0.75, 0.12, 0.08))
	panel_mandos.draw_rect(Rect2(centro_coin - Vector2(42.0, 16.0), Vector2(84.0, 32.0)), Color(1.0, 0.35, 0.15))
	panel_mandos.draw_string(FUENTE_LILITA, centro_coin + Vector2(-34.0, 5.0), "LVL %d" % nivel_actual, HORIZONTAL_ALIGNMENT_CENTER, 68, 15, Color(1.0, 0.96, 0.75))
	var colores_btn: Array[Color] = [Color(1.0, 0.82, 0.15), Color(0.20, 0.75, 1.0), Color(0.95, 0.22, 0.20)]
	var pulsado: bool = (dir_actual != Vector2.ZERO)
	for i: int in range(3):
		var bpos: Vector2 = Vector2(w * 0.68 + float(i) * 44.0, h * 0.52 + float(i % 2) * 6.0)
		panel_mandos.draw_circle(bpos, 15.0, Color(0.05, 0.05, 0.08))
		var brillo: float = 1.25 if (pulsado and i == 0) else 0.92
		panel_mandos.draw_circle(bpos + Vector2(0.0, -2.0), 12.0, colores_btn[i] * brillo)

func _generar_queso_powerup() -> void:
	var libres: Array[Vector2] = []
	for y: int in range(1, grilla.size() - 1):
		for x: int in range(1, grilla[0].length() - 1):
			var ch: String = grilla[y].substr(x, 1)
			if (ch == " " or ch == ".") and Vector2(float(x), float(y)).distance_to(pos_jugador) > 5.0:
				if not (x >= 10 and x <= 17 and y >= 12 and y <= 16):
					libres.append(Vector2(float(x), float(y)))
	if libres.is_empty():
		return
	var elegido: Dictionary = LISTA_POWERUPS[randi() % LISTA_POWERUPS.size()]
	powerup_mapa = {
		"pos": libres[randi() % libres.size()],
		"info": elegido,
		"vida": 13.0
	}

func _activar_powerup(info: Dictionary) -> void:
	var efecto: String = info["efecto"] as String
	texto_ultimo_powerup = info["nombre"] as String
	timer_banner_pwr = 2.6
	_sumar_puntos(150)
	monedas_ganadas += 2
	_tocar_tono_retro(420.0, 980.0, 0.14)
	match efecto:
		"velocidad":
			tiempo_velocidad = 7.5
		"congelar":
			tiempo_congelar = 6.5
		"iman":
			tiempo_iman = 8.5
		"escudo":
			tiene_escudo = true
		"fiebre":
			tiempo_fiebre = 9.0
			tiempo_poder = maxf(8.0 - float(nivel_actual - 1) * 0.45, 3.0)
			gemas_ganadas += 1

func _aplicar_iman_semillas() -> void:
	var gx: int = int(roundf(pos_jugador.x))
	var gy: int = int(roundf(pos_jugador.y))
	var duracion_super: float = maxf(8.0 - float(nivel_actual - 1) * 0.45, 3.0)
	for dy: int in range(-4, 5):
		for dx: int in range(-4, 5):
			var nx: int = gx + dx
			var ny: int = gy + dy
			if ny >= 0 and ny < grilla.size() and nx >= 0 and nx < grilla[0].length():
				var item: String = grilla[ny].substr(nx, 1)
				if item == ".":
					_poner_celda(nx, ny, " ")
					_sumar_puntos(10)
					bolitas_restantes -= 1
				elif item == "o":
					_poner_celda(nx, ny, " ")
					_sumar_puntos(50)
					gemas_ganadas += 1
					tiempo_poder = duracion_super
					combo_fantasmas = 0
					bolitas_restantes -= 1
	if bolitas_restantes <= 0:
		_completar_nivel_actual()

func _sumar_puntos(base: int) -> void:
	var mult: int = 3 if tiempo_fiebre > 0.0 else 1
	puntos += base * mult
	if puntos % 120 == 0:
		monedas_ganadas += mult

func _es_pared(cx: int, cy: int, puede_cruzar_puerta: bool = false) -> bool:
	if cy < 0 or cy >= grilla.size():
		return true
	if cy == 14 and (cx < 0 or cx >= grilla[0].length()):
		return false
	if cx < 0 or cx >= grilla[0].length():
		return true
	var ch: String = grilla[cy].substr(cx, 1)
	if ch == "-":
		return not puede_cruzar_puerta
	return ch == "#"

func _mover_jugador_arcade(paso_restante: float) -> void:
	var ancho_cols: float = float(grilla[0].length())
	var iteraciones: int = 0
	while paso_restante > 0.0001 and iteraciones < 5:
		iteraciones += 1
		var centro: Vector2 = Vector2(roundf(pos_jugador.x), roundf(pos_jugador.y))
		var dist_al_centro: float = pos_jugador.distance_to(centro)
		if dir_deseada != Vector2.ZERO and dir_deseada == -dir_actual:
			dir_actual = dir_deseada
		if dist_al_centro < 0.001:
			pos_jugador = centro
			if dir_deseada != Vector2.ZERO and not _es_pared(int(centro.x + dir_deseada.x), int(centro.y + dir_deseada.y), false):
				dir_actual = dir_deseada
			if dir_actual == Vector2.ZERO or _es_pared(int(centro.x + dir_actual.x), int(centro.y + dir_actual.y), false):
				dir_actual = Vector2.ZERO
				break
		var siguiente_centro: Vector2 = centro if dir_actual.dot(centro - pos_jugador) > 0.001 else (centro + dir_actual)
		var dist_objetivo: float = pos_jugador.distance_to(siguiente_centro)
		var avance: float = minf(paso_restante, dist_objetivo)
		pos_jugador += dir_actual * avance
		paso_restante -= avance
		if pos_jugador.x < -0.5:
			pos_jugador.x += ancho_cols
		elif pos_jugador.x >= ancho_cols - 0.5:
			pos_jugador.x -= ancho_cols
	if not powerup_mapa.is_empty():
		var p_pos: Vector2 = powerup_mapa["pos"] as Vector2
		if pos_jugador.distance_to(p_pos) < 0.85:
			var info_pwr: Dictionary = powerup_mapa["info"] as Dictionary
			powerup_mapa.clear()
			timer_spawn_powerup = 7.5
			_activar_powerup(info_pwr)
	var duracion_super: float = maxf(8.0 - float(nivel_actual - 1) * 0.45, 3.0)
	var gx: int = clampi(int(roundf(pos_jugador.x)), 0, grilla[0].length() - 1)
	var gy: int = clampi(int(roundf(pos_jugador.y)), 0, grilla.size() - 1)
	var item: String = grilla[gy].substr(gx, 1)
	if item == ".":
		_poner_celda(gx, gy, " ")
		_sumar_puntos(10)
		bolitas_restantes -= 1
		waka_alternar = not waka_alternar
		_tocar_tono_retro(260.0 if waka_alternar else 390.0, 390.0 if waka_alternar else 260.0, 0.045)
	elif item == "o":
		_poner_celda(gx, gy, " ")
		_sumar_puntos(50)
		gemas_ganadas += 1
		tiempo_poder = duracion_super
		combo_fantasmas = 0
		bolitas_restantes -= 1
		_tocar_tono_retro(320.0, 760.0, 0.12)
	if bolitas_restantes <= 0:
		_completar_nivel_actual()

func _completar_nivel_actual() -> void:
	transicion_nivel = 2.0
	puntos += 500 * nivel_actual
	_tocar_tono_retro(330.0, 880.0, 0.22)

func _obtener_objetivo_fantasma_clasico(f: Dictionary) -> Vector2:
	var en_dispersion: bool = fmod(tiempo_ciclo_ia, 27.0) < 7.0
	if en_dispersion:
		return f["esquina"] as Vector2
	var rol: String = f["rol"] as String
	if rol == "blinky":
		return pos_jugador
	elif rol == "pinky":
		return pos_jugador + dir_actual * 4.0
	elif rol == "inky":
		return pos_jugador + dir_actual * 2.0
	else:
		if (f["pos"] as Vector2).distance_to(pos_jugador) > 8.0:
			return pos_jugador
		return f["esquina"] as Vector2

func _comer_fantasma(f: Dictionary) -> void:
	combo_fantasmas += 1
	var bono_combo: int = 200 * int(pow(2.0, float(mini(combo_fantasmas - 1, 3))))
	_sumar_puntos(bono_combo)
	monedas_ganadas += 3
	_tocar_tono_retro(280.0, 1100.0, 0.16)
	f["pos"] = f["spawn"]
	f["dir"] = Vector2.UP
	f["en_casa"] = true
	f["retardo"] = 1.1

func _mover_fantasmas_arcade(delta: float, vel_fant: float) -> void:
	var ancho_cols: float = float(grilla[0].length())
	for f: Dictionary in fantasmas:
		if float(f.get("retardo", 0.0)) > 0.0:
			f["retardo"] = float(f["retardo"]) - delta
			continue
		var paso_restante: float = delta * vel_fant
		var iteraciones: int = 0
		var en_casa: bool = bool(f.get("en_casa", false))
		while paso_restante > 0.0001 and iteraciones < 5:
			iteraciones += 1
			var fpos: Vector2 = f["pos"] as Vector2
			var fdir: Vector2 = f["dir"] as Vector2
			var centro: Vector2 = Vector2(roundf(fpos.x), roundf(fpos.y))
			var dist_al_centro: float = fpos.distance_to(centro)
			if dist_al_centro < 0.001:
				fpos = centro
				f["pos"] = fpos
				if en_casa and centro.y <= 11.0:
					en_casa = false
					f["en_casa"] = false
				var opciones: Array[Vector2] = []
				for d: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]:
					if d != -fdir and not _es_pared(int(centro.x + d.x), int(centro.y + d.y), en_casa):
						opciones.append(d)
				if opciones.is_empty():
					opciones.append(-fdir)
				var objetivo: Vector2 = Vector2(13.5, 10.0) if en_casa else _obtener_objetivo_fantasma_clasico(f)
				var mejor_dir: Vector2 = opciones[0]
				var mejor_dist: float = 999999.0 if (tiempo_poder <= 0.0 or en_casa) else -1.0
				for op: Vector2 in opciones:
					var dist: float = (centro + op).distance_squared_to(objetivo)
					if ((tiempo_poder <= 0.0 or en_casa) and dist < mejor_dist) or (tiempo_poder > 0.0 and not en_casa and dist > mejor_dist):
						mejor_dist = dist
						mejor_dir = op
				fdir = mejor_dir
				f["dir"] = fdir
			var siguiente_centro: Vector2 = centro if fdir.dot(centro - fpos) > 0.001 else (centro + fdir)
			var dist_objetivo: float = fpos.distance_to(siguiente_centro)
			var avance: float = minf(paso_restante, maxf(dist_objetivo, 0.001))
			fpos += fdir * avance
			paso_restante -= avance
			if fpos.x < -0.5:
				fpos.x += ancho_cols
			elif fpos.x >= ancho_cols - 0.5:
				fpos.x -= ancho_cols
			f["pos"] = fpos
		if (f["pos"] as Vector2).distance_to(pos_jugador) < 0.72:
			if tiempo_poder > 0.0:
				_comer_fantasma(f)
			elif tiene_escudo:
				tiene_escudo = false
				texto_ultimo_powerup = "¡ESCUDO TE SALVÓ!"
				timer_banner_pwr = 2.0
				_tocar_tono_retro(550.0, 220.0, 0.18)
				f["pos"] = f["spawn"]
				f["dir"] = Vector2.UP
				f["en_casa"] = true
			else:
				muriendo = true
				timer_muerte = 0.0
				_tocar_tono_retro(520.0, 110.0, 0.45)
				return

func _obtener_rect_sprite_cuadricula(tex: Texture2D, frame_index: int) -> Rect2:
	var w: float = float(tex.get_width())
	var h: float = float(tex.get_height())
	if w >= h * 1.5:
		var cols: int = maxi(1, int(roundf(w / maxf(h, 1.0))))
		var fw: float = w / float(cols)
		var idx: int = frame_index % cols
		return Rect2(float(idx) * fw, 0.0, fw, h)
	elif h >= w * 1.5:
		var filas: int = maxi(1, int(roundf(h / maxf(w, 1.0))))
		var fh: float = h / float(filas)
		var idx_v: int = frame_index % filas
		return Rect2(0.0, float(idx_v) * fh, w, fh)
	return Rect2(0.0, 0.0, w, h)

func _dibujar_tablero() -> void:
	var tam_tablero: Vector2 = tablero.size
	# Parpadeo blanco/azul clásico del mapa al superar el nivel
	if transicion_nivel > 0.0 and int(float(Time.get_ticks_msec()) * 0.01) % 2 == 0:
		tablero.draw_texture_rect(TEX_MAPA, Rect2(Vector2.ZERO, tam_tablero), false, Color(1.5, 1.5, 1.8))
	else:
		tablero.draw_texture_rect(TEX_MAPA, Rect2(Vector2.ZERO, tam_tablero), false)
	for y: int in range(grilla.size()):
		var fila: String = grilla[y]
		for x: int in range(fila.length()):
			var ch: String = fila.substr(x, 1)
			var centro_celda: Vector2 = Vector2((float(x) + 0.5) * celda_w, (float(y) + 0.5) * celda_h)
			if ch == ".":
				tablero.draw_circle(centro_celda, maxf(celda_w * 0.14, 2.5), Color(1.0, 0.90, 0.42))
			elif ch == "o":
				var pulso: float = 1.0 + sin(float(Time.get_ticks_msec()) * 0.01) * 0.22
				tablero.draw_circle(centro_celda, celda_w * 0.34 * pulso, Color(0.25, 0.92, 1.0))
	if not powerup_mapa.is_empty():
		var p_pos: Vector2 = powerup_mapa["pos"] as Vector2
		var info_p: Dictionary = powerup_mapa["info"] as Dictionary
		var cp: Vector2 = Vector2((p_pos.x + 0.5) * celda_w, (p_pos.y + 0.5) * celda_h)
		var flotar_y: float = sin(float(Time.get_ticks_msec()) * 0.008) * 3.0
		var col_aura: Color = info_p["color"] as Color
		tablero.draw_circle(cp + Vector2(0.0, flotar_y), celda_w * 0.85, Color(col_aura.r, col_aura.g, col_aura.b, 0.28))
		var tex_q: Texture2D = texturas_quesos.get(info_p["archivo"], null) as Texture2D
		if tex_q != null:
			var tam_q: Vector2 = Vector2(celda_w * 1.45, celda_h * 1.45)
			tablero.draw_texture_rect(tex_q, Rect2(cp - tam_q * 0.5 + Vector2(0.0, flotar_y), tam_q), false)
	var centro_j: Vector2 = Vector2((pos_jugador.x + 0.5) * celda_w, (pos_jugador.y + 0.5) * celda_h)
	var tam_sprite: Vector2 = Vector2(celda_w * 1.55, celda_h * 1.55)
	if tiene_escudo:
		tablero.draw_arc(centro_j, celda_w * 0.95, 0.0, TAU, 24, Color(0.35, 1.0, 0.55, 0.85), 2.5)
	if tiempo_iman > 0.0:
		tablero.draw_arc(centro_j, celda_w * (1.2 + sin(float(Time.get_ticks_msec()) * 0.015) * 0.25), 0.0, TAU, 24, Color(0.95, 0.45, 1.0, 0.65), 2.0)
	if muriendo and TEX_MUERTE != null:
		var fw_m: float = float(TEX_MUERTE.get_width())
		var fh_m: float = float(TEX_MUERTE.get_height())
		var total_m: int = maxi(1, int(roundf(maxf(fw_m, fh_m) / maxf(minf(fw_m, fh_m), 1.0))))
		var idx_m: int = clampi(int((timer_muerte / 1.25) * float(total_m)), 0, total_m - 1)
		var src_m: Rect2 = _obtener_rect_sprite_cuadricula(TEX_MUERTE, idx_m)
		tablero.draw_texture_rect_region(TEX_MUERTE, Rect2(centro_j - tam_sprite * 0.5, tam_sprite), src_m)
	elif TEX_PACMAN != null:
		var frame_anim: int = int(float(Time.get_ticks_msec()) * 0.016) if (dir_actual != Vector2.ZERO and tiempo_ready <= 0.0 and transicion_nivel <= 0.0) else 1
		var src_p: Rect2 = _obtener_rect_sprite_cuadricula(TEX_PACMAN, frame_anim)
		var ang: float = dir_actual.angle() if dir_actual != Vector2.ZERO else 0.0
		var flip_y: bool = (dir_actual == Vector2.LEFT)
		tablero.draw_set_transform(centro_j, ang, Vector2(1.0, -1.0 if flip_y else 1.0))
		tablero.draw_texture_rect_region(TEX_PACMAN, Rect2(-tam_sprite * 0.5, tam_sprite), src_p)
		tablero.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if tiempo_ready > 0.0:
		var centro_ready: Vector2 = Vector2(tam_tablero.x * 0.5 - 75.0, celda_h * 17.6)
		tablero.draw_string(FUENTE_CHEESE, centro_ready, "LEVEL %d!" % nivel_actual, HORIZONTAL_ALIGNMENT_CENTER, 150, 26, Color(1.0, 0.92, 0.15))

func _finalizar_partida() -> void:
	terminado = true
	var premio_quesos: float = float(puntos * 25)
	_guardar_recompensas(premio_quesos)
	lbl_fin_titulo.text = "GAME OVER (NIVEL %d)" % nivel_actual
	lbl_fin_detalle.text = "SCORE FINAL: %d\nNIVEL ALCANZADO: %d\n🪙 MONEDAS: +%d\n💎 GEMAS: +%d\n🧀 QUESOS GANADOS: +%d" % [
		puntos, nivel_actual, monedas_ganadas, gemas_ganadas, int(premio_quesos)
	]
	panel_fin.visible = true

func _guardar_recompensas(premio_quesos: float) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")
	if puntos > record_pacman:
		record_pacman = puntos
		cfg.set_value("minijuegos", "record_pacman", record_pacman)
	cfg.set_value("minijuegos", "monedas_queso", int(cfg.get_value("minijuegos", "monedas_queso", 0)) + monedas_ganadas)
	cfg.set_value("minijuegos", "diamantes_queso", int(cfg.get_value("minijuegos", "diamantes_queso", 0)) + gemas_ganadas)
	cfg.set_value("progreso", "quesos", float(cfg.get_value("progreso", "quesos", 0.0)) + premio_quesos)
	cfg.set_value("estadisticas", "quesos_historicos", float(cfg.get_value("estadisticas", "quesos_historicos", 0.0)) + premio_quesos)
	cfg.save("user://partida.cfg")
