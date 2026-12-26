extends Node

var musica_menu: AudioStream = preload("res://sonidos/musica/menu cheese.mp3")
var musica_gameplay: AudioStream = preload("res://sonidos/musica/musica gameplay cheese.mp3")
var musica_pacman: AudioStream = null
var musica_sonic: AudioStream = null

var reproductor: AudioStreamPlayer
var pista_actual: AudioStream = null
var volumen_objetivo_db: float = -4.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists("res://minijuegos/pacman/pacman_cheese_arcade.ogg"):
		musica_pacman = load("res://minijuegos/pacman/pacman_cheese_arcade.ogg") as AudioStream
	if ResourceLoader.exists("res://minijuegos/sonic cheese/musica_sonic.ogg"):
		musica_sonic = load("res://minijuegos/sonic cheese/musica_sonic.ogg") as AudioStream
	
	_activar_loop(musica_menu)
	_activar_loop(musica_gameplay)
	_activar_loop(musica_pacman)
	_activar_loop(musica_sonic)
	
	reproductor = AudioStreamPlayer.new()
	reproductor.bus = "Master"
	reproductor.volume_db = volumen_objetivo_db
	add_child(reproductor)
	
	get_tree().tree_changed.connect(_verificar_escena_actual)
	call_deferred("_verificar_escena_actual")

func _activar_loop(pista: AudioStream) -> void:
	if pista == null:
		return
	if pista is AudioStreamMP3:
		(pista as AudioStreamMP3).loop = true
	elif pista is AudioStreamOggVorbis:
		(pista as AudioStreamOggVorbis).loop = true
	elif pista is AudioStreamWAV:
		(pista as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD

func _verificar_escena_actual() -> void:
	if not is_inside_tree():
		return
	var arbol: SceneTree = get_tree()
	if arbol == null or arbol.current_scene == null:
		return
	
	var ruta: String = arbol.current_scene.scene_file_path.to_lower()
	if "pacman" in ruta and musica_pacman != null:
		cambiar_pista(musica_pacman, -4.0)
	elif "sonic" in ruta and musica_sonic != null:
		cambiar_pista(musica_sonic, -4.0)
	elif "menu" in ruta or "minijuegos" in ruta or "logros" in ruta or "estadisticas" in ruta or "noticias" in ruta or "tienda_skins" in ruta:
		cambiar_pista(musica_menu, -3.0)
	elif "main" in ruta:
		cambiar_pista(musica_gameplay, -6.0)
	elif "flappy" in ruta or "atrapar_quesos" in ruta or "memoria_quesos" in ruta or "torre_quesos" in ruta:
		if reproductor.playing:
			reproductor.stop()
		pista_actual = null

func cambiar_pista(nueva_pista: AudioStream, db_destino: float) -> void:
	if nueva_pista == null:
		return
	if pista_actual == nueva_pista and reproductor.playing:
		return
	
	pista_actual = nueva_pista
	volumen_objetivo_db = db_destino
	
	if reproductor.playing:
		var tw := create_tween()
		tw.tween_property(reproductor, "volume_db", -40.0, 0.35)
		tw.tween_callback(func() -> void:
			reproductor.stream = nueva_pista
			reproductor.play()
		)
		tw.tween_property(reproductor, "volume_db", volumen_objetivo_db, 0.50)
	else:
		reproductor.stream = nueva_pista
		reproductor.volume_db = -30.0
		reproductor.play()
		var tw := create_tween()
		tw.tween_property(reproductor, "volume_db", volumen_objetivo_db, 0.65)
