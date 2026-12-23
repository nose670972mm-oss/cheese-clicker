extends TextureButton

signal queso_clicado

@onready var sfx_clic: AudioStreamPlayer = $SfxClic

var tween_activo: Tween

func _ready() -> void:
	pivot_offset = size / 2.0

func _on_pressed() -> void:
	# 1. Reiniciar animación si haces clics muy rápido
	if tween_activo != null and tween_activo.is_running():
		tween_activo.kill()
	
	tween_activo = create_tween()
	tween_activo.set_parallel(true)
	
	# Efecto Squash & Stretch + rotación aleatoria + destello
	var angulo_aleatorio: float = randf_range(-10.0, 10.0)
	tween_activo.tween_property(self, "scale", Vector2(1.15, 0.85), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween_activo.tween_property(self, "rotation_degrees", angulo_aleatorio, 0.05)
	tween_activo.tween_property(self, "modulate", Color(1.2, 1.15, 0.85, 1.0), 0.05)
	
	# Rebote elástico de vuelta
	tween_activo.chain().set_parallel(true)
	tween_activo.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween_activo.tween_property(self, "rotation_degrees", 0.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween_activo.tween_property(self, "modulate", Color.WHITE, 0.12)
	
	# 2. Generar explosión de migas de queso
	soltar_migas()
	
	# 3. Reproducir sonido superpuesto sin cortar los anteriores
	reproducir_sonido_superpuesto()
	
	queso_clicado.emit()

func reproducir_sonido_superpuesto() -> void:
	if sfx_clic == null or sfx_clic.stream == null:
		return
	
	var nuevo_sonido: AudioStreamPlayer = AudioStreamPlayer.new()
	nuevo_sonido.stream = sfx_clic.stream
	nuevo_sonido.volume_db = sfx_clic.volume_db
	nuevo_sonido.bus = sfx_clic.bus
	nuevo_sonido.pitch_scale = randf_range(0.9, 1.12)
	
	add_child(nuevo_sonido)
	nuevo_sonido.play()
	nuevo_sonido.finished.connect(nuevo_sonido.queue_free)

func soltar_migas() -> void:
	var particulas: CPUParticles2D = CPUParticles2D.new()
	particulas.global_position = get_global_mouse_position()
	particulas.amount = 10
	particulas.lifetime = 0.45
	particulas.one_shot = true
	particulas.explosiveness = 1.0
	particulas.spread = 180.0
	particulas.initial_velocity_min = 90.0
	particulas.initial_velocity_max = 180.0
	particulas.gravity = Vector2(0, 450)
	particulas.scale_amount_min = 4.0
	particulas.scale_amount_max = 7.0
	particulas.color = Color(1.0, 0.82, 0.25, 1.0)
	
	get_tree().current_scene.add_child(particulas)
	particulas.emitting = true
	particulas.finished.connect(particulas.queue_free)
