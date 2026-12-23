extends Label

func iniciar(valor: float, pos_inicial: Vector2, es_automatico: bool = false) -> void:
	text = "+%d" % int(valor)
	global_position = pos_inicial + Vector2(randf_range(-25.0, 25.0), -15.0)
	
	# Estilo visual: más grande y dorado si es clic manual; más suave si es automático
	if es_automatico:
		add_theme_font_size_override("font_size", 20)
		add_theme_color_override("font_color", Color(1.0, 0.95, 0.7, 0.85))
	else:
		add_theme_font_size_override("font_size", 28)
		add_theme_color_override("font_color", Color(1.0, 0.85, 0.15, 1.0))
	
	# Contorno oscuro para que siempre se lea bien sobre cualquier fondo
	add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.0, 1.0))
	add_theme_constant_override("outline_size", 4)
	
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	
	# Sube suavemente y se desvanece
	tween.tween_property(self, "global_position:y", global_position.y - 70.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.75).set_ease(Tween.EASE_IN)
	
	# Se elimina automáticamente al terminar
	tween.chain().tween_callback(queue_free)
