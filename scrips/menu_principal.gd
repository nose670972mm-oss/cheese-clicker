extends Control

const SCRIPT_EXTRAS_MENU: GDScript = preload("res://scrips/sistemas_extra.gd")

@onready var titulo: Label = $ContenedorMenu/Titulo
@onready var menu_ajustes: Control = $MenuAjustes
@onready var btn_logros_menu: Button = get_node_or_null("PanelProgreso/BtnLogros") as Button
@onready var btn_stats_menu: Button = get_node_or_null("PanelProgreso/BtnEstadisticas") as Button
@onready var btn_minijuegos: Button = get_node_or_null("VBoxContainer/BtnMinijuegos") as Button

func _ready() -> void:
	var b_srv: Button = find_child("BtnServidores", true, false) as Button
	if b_srv != null:
		b_srv.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://esenas/servidores.tscn"))
	var cfg_tut: ConfigFile = ConfigFile.new()
	var visto: bool = false
	if FileAccess.file_exists("user://partida.cfg") and cfg_tut.load("user://partida.cfg") == OK:
		visto = bool(cfg_tut.get_value("ajustes", "tutorial_visto", false))
	if not visto:
		get_tree().change_scene_to_file.call_deferred("res://esenas/tutorial_inicio.tscn")
		return
	titulo.pivot_offset = titulo.size / 2.0
	var tween_titulo: Tween = create_tween().set_loops()
	tween_titulo.tween_property(titulo, "scale", Vector2(1.06, 1.06), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_titulo.tween_property(titulo, "scale", Vector2.ONE, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	if btn_minijuegos != null and not btn_minijuegos.pressed.is_connected(_on_btn_minijuegos_pressed):
		btn_minijuegos.pressed.connect(_on_btn_minijuegos_pressed)
	
	_actualizar_contador_logros()
	_configurar_animaciones_botones()

func _configurar_animaciones_botones() -> void:
	var botones: Array[Node] = find_children("*", "Button", true, false)
	for i in range(botones.size()):
		var btn: Button = botones[i] as Button
		btn.pivot_offset = btn.size * 0.5
		btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
		
		# Animación de entrada escalonada al abrir el menú
		btn.scale = Vector2.ZERO
		var tw_entrada: Tween = btn.create_tween()
		tw_entrada.tween_interval(0.06 * i)
		tw_entrada.tween_property(btn, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		
		# Hover y clic elástico
		btn.mouse_entered.connect(_animar_hover.bind(btn, true))
		btn.mouse_exited.connect(_animar_hover.bind(btn, false))
		btn.button_down.connect(_animar_presion.bind(btn, true))
		btn.button_up.connect(_animar_presion.bind(btn, false))

func _animar_hover(btn: Button, activo: bool) -> void:
	var tw: Tween = btn.create_tween().set_parallel(true)
	tw.tween_property(btn, "scale", Vector2(1.08, 1.08) if activo else Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "rotation_degrees", randf_range(-2.5, 2.5) if activo else 0.0, 0.14)

func _animar_presion(btn: Button, presionado: bool) -> void:
	var tw: Tween = btn.create_tween()
	tw.tween_property(btn, "scale", Vector2(0.90, 0.90) if presionado else Vector2(1.08, 1.08), 0.07).set_trans(Tween.TRANS_QUAD)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_actualizar_contador_logros()

func _actualizar_contador_logros() -> void:
	var temp: Node = Node.new()
	temp.set_script(SCRIPT_EXTRAS_MENU)
	var total: int = (temp.get("logros") as Dictionary).size()
	temp.free()
	
	var desb: int = 0
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load("user://partida.cfg") == OK:
		var guardados: Dictionary = cfg.get_value("logros", "estado", {}) as Dictionary
		for k: Variant in guardados:
			if bool(guardados[k]):
				desb += 1
	
	if btn_logros_menu != null:
		btn_logros_menu.text = "%s (%d/%d)" % [tr("LOGROS"), desb, total]
	if btn_stats_menu != null:
		btn_stats_menu.text = tr("ESTADÍSTICAS")

func _on_btn_minijuegos_pressed() -> void:
	get_tree().change_scene_to_file("res://esenas/minijuegos.tscn")

func _on_btn_logros_pressed() -> void:
	get_tree().change_scene_to_file("res://esenas/logros.tscn")

func _on_btn_estadisticas_pressed() -> void:
	get_tree().change_scene_to_file("res://esenas/estadisticas.tscn")

func _on_btn_jugar_pressed() -> void:
	get_tree().change_scene_to_file("res://esenas/main.tscn")

func _on_btn_ajustes_pressed() -> void:
	menu_ajustes.show()

func _on_btn_salir_pressed() -> void:
	get_tree().quit()

func _on_btn_skins_pressed() -> void:
	get_tree().change_scene_to_file("res://esenas/tienda_skins.tscn")

func _on_btn_noticias_pressed() -> void:
	get_tree().change_scene_to_file("res://esenas/noticias.tscn")
