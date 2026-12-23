extends Label

const PALETA_COLORES: Array[Color] = [
	Color(1.0, 0.88, 0.15, 1.0), # Amarillo queso brillante
	Color(1.0, 0.45, 0.15, 1.0), # Naranja cheddar
	Color(1.0, 0.25, 0.45, 1.0), # Rosa vibrante
	Color(0.25, 0.95, 0.55, 1.0), # Verde lima
	Color(0.25, 0.85, 1.0, 1.0), # Celeste eléctrico
	Color(0.85, 0.45, 1.0, 1.0)  # Morado neón
]

func iniciar(valor: float, pos_inicial: Vector2, es_automatico: bool = false, fuente: Font = null) -> void:
	text = "+%d" % int(valor)
	global_position = pos_inicial + Vector2(randf_range(-30.0, 30.0), -20.0)
	
	# Aplicar la fuente elegida en el Inspector si existe
	if fuente != null:
		add_theme_font_override("font", fuente)
	
	# Color aleatorio de la paleta
	var color_elegido: Color = PALETA_COLORES.pick_random()
	
	# Tamaño grande para clics manuales y mediano para automáticos
	if es_automatico:
		add_theme_font_size_override("font_size", 28)
		color_elegido.a = 0.85
	else:
		add_theme_font_size_override("font_size", 42)
	
	add_theme_color_override("font_color", color_elegido)
	
	# Contorno oscuro grueso para que resalte sobre el fondo derretido
	add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.02, 1.0))
	add_theme_constant_override("outline_size", 6)
	
	# Animación de impacto + subida y desvanecimiento
	scale = Vector2(0.5, 0.5)
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	
	tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "global_position:y", global_position.y - 85.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.85).set_ease(Tween.EASE_IN)
	
	tween.chain().tween_callback(queue_free)
