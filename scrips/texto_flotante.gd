extends Label

const SCRIPT_EXTRAS = preload("res://scrips/sistemas_extra.gd")

var es_multicolor: bool = false
var tono_arcoiris: float = 0.0

func iniciar(cantidad: float, posicion: Vector2, es_auto: bool, fuente: Font = null) -> void:
	text = "+" + SCRIPT_EXTRAS.formatear_numero(cantidad)
	
	if fuente != null:
		add_theme_font_override("font", fuente)
	
	add_theme_font_size_override("font_size", 22 if es_auto else 28)
	add_theme_color_override("font_outline_color", Color(0.15, 0.06, 0.01))
	add_theme_constant_override("outline_size", 5)
	
	# 45% de probabilidad de que salga multicolor (arcoíris) al hacer clic manual
	if not es_auto and randf() < 0.45:
		es_multicolor = true
		tono_arcoiris = randf()
		add_theme_font_size_override("font_size", 32)
		_desbloquear_logro_multicolor()
	else:
		# Color 100% aleatorio vibrante (saturación alta y brillo máximo)
		var color_aleatorio := Color.from_hsv(randf(), randf_range(0.75, 1.0), 1.0)
		add_theme_color_override("font_color", color_aleatorio)
	
	global_position = posicion + Vector2(randf_range(-22.0, 22.0), -20.0)
	z_index = 20
	
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", position.y - randf_range(65.0, 95.0), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.75).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)

func _process(delta: float) -> void:
	if es_multicolor:
		tono_arcoiris = fmod(tono_arcoiris + delta * 2.5, 1.0)
		add_theme_color_override("font_color", Color.from_hsv(tono_arcoiris, 0.95, 1.0))

func _desbloquear_logro_multicolor() -> void:
	var escena: Node = get_tree().current_scene
	if escena != null and "extras" in escena and escena.extras != null:
		var extras_node: Node = escena.extras
		if extras_node.logros.has("multicolor") and not extras_node.logros["multicolor"]["desbloqueado"]:
			extras_node.desbloquear("multicolor")
