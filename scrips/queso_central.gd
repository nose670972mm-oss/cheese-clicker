extends TextureButton

signal queso_clicado

@onready var sfx_clic: AudioStreamPlayer = $SfxClic

var tween_activo: Tween
var escala_objetivo: Vector2 = Vector2.ONE
var velocidad_giro: float = 15.0 # Grados por segundo (estilo Cookie Clicker)

func _ready() -> void:
	pivot_offset = size / 2.0
	# Detectar cuando el cursor entra o sale del queso para agrandarlo suavemente
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func _process(delta: float) -> void:
	# Rotación continua constante
	rotation_degrees += velocidad_giro * delta
	if rotation_degrees >= 360.0:
		rotation_degrees -= 360.0

func _on_mouse_entered() -> void:
	escala_objetivo = Vector2(1.07, 1.07)
	animar_escala(escala_objetivo, 0.15)

func _on_mouse_exited() -> void:
	escala_objetivo = Vector2.ONE
	animar_escala(escala_objetivo, 0.15)

func animar_escala(destino: Vector2, duracion: float) -> void:
	if tween_activo != null and tween_activo.is_running():
		tween_activo.kill()
	tween_activo = create_tween()
	tween_activo.tween_property(self, "scale", destino, duracion).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_pressed() -> void:
	if tween_activo != null and tween_activo.is_running():
		tween_activo.kill()
	
	# Impulso extra rápido al giro cuando haces clic
	rotation_degrees += 6.0
	
	tween_activo = create_tween()
	tween_activo.set_parallel(true)
	
	# 1. Efecto "Squash" potente + destello cálido
	tween_activo.tween_property(self, "scale", Vector2(1.22, 0.80), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween_activo.tween_property(self, "modulate", Color(1.25, 1.18, 0.85, 1.0), 0.05)
	
	# 2. Rebote elástico de vuelta hacia escala_objetivo (1.07 si el ratón sigue encima, 1.0 si salió)
	tween_activo.chain().set_parallel(true)
	tween_activo.tween_property(self, "scale", escala_objetivo, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween_activo.tween_property(self, "modulate", Color.WHITE, 0.14)
	
	soltar_migas()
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
