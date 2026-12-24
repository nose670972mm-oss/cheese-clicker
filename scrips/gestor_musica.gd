extends Node

var musica_menu: AudioStream = preload("res://sonidos/musica/menu cheese.mp3")
var musica_gameplay: AudioStream = preload("res://sonidos/musica/musica gameplay cheese.mp3")

var reproductor: AudioStreamPlayer
var pista_actual: AudioStream = null
var volumen_objetivo_db: float = -4.0

func _ready() -> void:
	if musica_menu is AudioStreamMP3:
		musica_menu.loop = true
	if musica_gameplay is AudioStreamMP3:
		musica_gameplay.loop = true
	
	reproductor = AudioStreamPlayer.new()
	reproductor.bus = "Master"
	reproductor.volume_db = volumen_objetivo_db
	add_child(reproductor)
	
	get_tree().tree_changed.connect(_verificar_escena_actual)
	call_deferred("_verificar_escena_actual")

func _verificar_escena_actual() -> void:
	if not is_inside_tree():
		return
	var arbol: SceneTree = get_tree()
	if arbol == null or arbol.current_scene == null:
		return
	
	var ruta: String = arbol.current_scene.scene_file_path.to_lower()
	if "menu" in ruta:
		cambiar_pista(musica_menu, -3.0)
	elif "main" in ruta:
		cambiar_pista(musica_gameplay, -6.0)

func cambiar_pista(nueva_pista: AudioStream, db_destino: float) -> void:
	if pista_actual == nueva_pista and reproductor.playing:
		return
	
	pista_actual = nueva_pista
	volumen_objetivo_db = db_destino
	
	if reproductor.playing:
		var tw := create_tween()
		tw.tween_property(reproductor, "volume_db", -40.0, 0.45)
		tw.tween_callback(func() -> void:
			reproductor.stream = nueva_pista
			reproductor.play()
		)
		tw.tween_property(reproductor, "volume_db", volumen_objetivo_db, 0.65)
	else:
		reproductor.stream = nueva_pista
		reproductor.volume_db = -30.0
		reproductor.play()
		var tw := create_tween()
		tw.tween_property(reproductor, "volume_db", volumen_objetivo_db, 0.8)
