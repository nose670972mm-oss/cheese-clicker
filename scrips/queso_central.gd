extends TextureButton

signal queso_clicado

@onready var sfx_clic: AudioStreamPlayer = $SfxClic

var escala_objetivo: Vector2 = Vector2.ONE
var escala_actual: Vector2 = Vector2.ONE
var velocidad_giro: float = 15.0
var brillo_clic: float = 0.0

var canales_audio: Array[AudioStreamPlayer] = []
var indice_canal: int = 0
var tiempo_ultimo_sonido: float = 0.0

var migas_activas: int = 0
var tiempo_ultimas_migas: float = 0.0

func _ready() -> void:
	pivot_offset = size / 2.0
	mouse_entered.connect(_al_entrar_raton)
	mouse_exited.connect(_al_salir_raton)
	
	# Pre-crear 4 canales fijos de audio en _ready() para no instanciar nodos al hacer clic
	if sfx_clic != null and sfx_clic.stream != null:
		canales_audio.append(sfx_clic)
		for i in range(3):
			var canal := AudioStreamPlayer.new()
			canal.stream = sfx_clic.stream
			canal.volume_db = sfx_clic.volume_db
			canal.bus = sfx_clic.bus
			add_child(canal)
			canales_audio.append(canal)

func _al_entrar_raton() -> void:
	escala_objetivo = Vector2(1.07, 1.07)

func _al_salir_raton() -> void:
	escala_objetivo = Vector2.ONE

func _process(delta: float) -> void:
	rotation_degrees = fmod(rotation_degrees + velocidad_giro * delta, 360.0)
	
	escala_actual = escala_actual.lerp(escala_objetivo, clamp(delta * 18.0, 0.0, 1.0))
	scale = escala_actual
	
	if brillo_clic > 0.0:
		brillo_clic = max(0.0, brillo_clic - delta * 6.0)
		modulate = Color(1.0 + brillo_clic * 0.25, 1.0 + brillo_clic * 0.18, 1.0 - brillo_clic * 0.15, 1.0)

func _on_pressed() -> void:
	rotation_degrees += 6.0
	escala_actual = Vector2(1.18, 0.84)
	brillo_clic = 1.0
	
	soltar_migas()
	reproducir_sonido_superpuesto()
	queso_clicado.emit()

func reproducir_sonido_superpuesto() -> void:
	if canales_audio.is_empty():
		return
	
	# Máximo 14 disparos de audio por segundo, reutilizando los 4 canales fijos
	var ahora: float = Time.get_ticks_msec() / 1000.0
	if ahora - tiempo_ultimo_sonido < 0.07:
		return
	
	tiempo_ultimo_sonido = ahora
	var canal: AudioStreamPlayer = canales_audio[indice_canal]
	indice_canal = (indice_canal + 1) % canales_audio.size()
	
	canal.pitch_scale = randf_range(0.92, 1.12)
	canal.play()

func soltar_migas() -> void:
	if Configuracion.perfil_grafico == 0:
		return
	var ahora: float = Time.get_ticks_msec() / 1000.0
	if ahora - tiempo_ultimas_migas < 0.08 or migas_activas >= 5:
		return
	
	tiempo_ultimas_migas = ahora
	migas_activas += 1
	
	var particulas := CPUParticles2D.new()
	particulas.global_position = get_global_mouse_position()
	particulas.amount = 5 if Configuracion.perfil_grafico == 1 else 10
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
	particulas.finished.connect(_al_terminar_particulas.bind(particulas))

func _al_terminar_particulas(particulas: CPUParticles2D) -> void:
	migas_activas = max(0, migas_activas - 1)
	if is_instance_valid(particulas):
		particulas.queue_free()
