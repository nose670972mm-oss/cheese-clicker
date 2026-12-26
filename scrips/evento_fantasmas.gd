extends Node

const COLORES_GHOST: Array[Color] = [
	Color(1.0, 0.14, 0.14), # Blinky Rojo
	Color(1.0, 0.68, 0.88), # Pinky Rosa
	Color(0.0, 0.92, 0.96), # Inky Cian
	Color(1.0, 0.70, 0.18)  # Clyde Naranja
]

var tex_abajo: Texture2D
var tex_arriba: Texture2D
var tex_der: Texture2D
var tex_izq: Texture2D
var tex_blue: Texture2D
var shader_fantasma: Shader

var capa_fantasmas: CanvasLayer
var timer_aparicion: float = 0.6

func _ready() -> void:
	tex_abajo = load("res://texturas/ghosts/fantasma.png")
	tex_arriba = load("res://texturas/ghosts/fantasma arriba.png")
	tex_der = load("res://texturas/ghosts/fantasma derecha.png")
	tex_izq = load("res://texturas/ghosts/fantasma isquierda.png")
	tex_blue = load("res://texturas/ghosts/blue_ghost.png")
	shader_fantasma = load("res://minijuegos/shaders/fantasma_pacman.gdshader")
	
	capa_fantasmas = CanvasLayer.new()
	capa_fantasmas.layer = 25
	add_child(capa_fantasmas)
	
	get_tree().tree_changed.connect(_verificar_escena)
	call_deferred("_verificar_escena")

func _verificar_escena() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var ruta: String = get_tree().current_scene.scene_file_path
	var activa: bool = (ruta == "res://esenas/main.tscn")
	capa_fantasmas.visible = activa
	if activa:
		timer_aparicion = 0.6
	else:
		for h in capa_fantasmas.get_children():
			h.queue_free()

func _process(delta: float) -> void:
	if not capa_fantasmas.visible or get_tree().paused:
		return
	
	timer_aparicion -= delta
	if timer_aparicion <= 0.0:
		_invocar_fantasma_en_pantalla()
		timer_aparicion = randf_range(14.0, 22.0)

func _invocar_fantasma_en_pantalla() -> void:
	if tex_der == null or tex_izq == null:
		return
	
	var tam_vista: Vector2 = get_viewport().get_visible_rect().size
	var va_derecha: bool = randf() > 0.5
	var y_inicio: float = randf_range(130.0, maxf(tam_vista.y - 160.0, 220.0))
	var x_inicio: float = -75.0 if va_derecha else (tam_vista.x + 75.0)
	var x_fin: float = (tam_vista.x + 85.0) if va_derecha else -85.0
	
	var btn := TextureButton.new()
	btn.texture_normal = tex_der if va_derecha else tex_izq
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.custom_minimum_size = Vector2(76.0, 76.0)
	btn.size = Vector2(76.0, 76.0)
	btn.position = Vector2(x_inicio, y_inicio)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	var mat := ShaderMaterial.new()
	if shader_fantasma != null:
		mat.shader = shader_fantasma
		mat.set_shader_parameter("color_fantasma", COLORES_GHOST[randi() % COLORES_GHOST.size()])
		mat.set_shader_parameter("usar_color_original", false)
		btn.material = mat
	capa_fantasmas.add_child(btn)
	
	var duracion: float = randf_range(7.0, 10.0)
	var tw_mov := btn.create_tween()
	tw_mov.tween_property(btn, "position:x", x_fin, duracion)
	tw_mov.tween_callback(btn.queue_free)
	
	var tw_onda := btn.create_tween().set_loops()
	tw_onda.tween_property(btn, "position:y", y_inicio - 28.0, 0.5).set_trans(Tween.TRANS_SINE)
	tw_onda.tween_property(btn, "position:y", y_inicio + 28.0, 0.5).set_trans(Tween.TRANS_SINE)
	
	btn.pressed.connect(func() -> void:
		btn.disabled = true
		tw_mov.kill()
		tw_onda.kill()
		
		if shader_fantasma != null:
			mat.set_shader_parameter("usar_color_original", true)
		if tex_blue != null:
			btn.texture_normal = tex_blue
		
		_otorgar_botin_fantasma()
		
		btn.pivot_offset = btn.size * 0.5
		var tw_catch := btn.create_tween().set_parallel(true)
		tw_catch.tween_property(btn, "scale", Vector2(1.5, 1.5), 0.18).set_trans(Tween.TRANS_BACK)
		tw_catch.tween_property(btn, "modulate:a", 0.0, 0.35).set_delay(0.12)
		tw_catch.chain().tween_callback(btn.queue_free)
	)

func _otorgar_botin_fantasma() -> void:
	var escena: Node = get_tree().current_scene
	var qps: float = float(escena.get("quesos_por_segundo")) if (escena != null and "quesos_por_segundo" in escena) else 10.0
	var bono_quesos: float = maxf(qps * 25.0, 250.0)
	
	if escena != null and "quesos" in escena:
		escena.set("quesos", float(escena.get("quesos")) + bono_quesos)
	
	var cfg := ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")
	cfg.set_value("minijuegos", "monedas_queso", int(cfg.get_value("minijuegos", "monedas_queso", 0)) + 3)
	if randf() > 0.65:
		cfg.set_value("minijuegos", "diamantes_queso", int(cfg.get_value("minijuegos", "diamantes_queso", 0)) + 1)
	cfg.save("user://partida.cfg")
	
	if get_node_or_null("/root/GestorMando") != null:
		get_node("/root/GestorMando").call("vibrar_suave", 0.45, 0.30, 0.14)
