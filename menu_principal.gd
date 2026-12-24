extends Control

@onready var titulo: Label = $ContenedorMenu/Titulo
@onready var queso_decorativo: TextureRect = get_node_or_null("QuesoDecorativo")
@onready var fondo: ColorRect = $Fondo
@onready var menu_ajustes: Control = $MenuAjustes

func _ready() -> void:
	titulo.pivot_offset = titulo.size / 2.0
	if is_instance_valid(queso_decorativo):
		queso_decorativo.pivot_offset = queso_decorativo.size / 2.0
	
	var tween_titulo: Tween = create_tween().set_loops()
	tween_titulo.tween_property(titulo, "scale", Vector2(1.06, 1.06), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_titulo.tween_property(titulo, "scale", Vector2.ONE, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	Configuracion.ajustes_cambiados.connect(_aplicar_calidad_grafica)
	_aplicar_calidad_grafica()

func _aplicar_calidad_grafica() -> void:
	var perfil: int = Configuracion.perfil_grafico
	fondo.use_parent_material = (perfil == 0)
	if is_instance_valid(queso_decorativo):
		queso_decorativo.use_parent_material = (perfil == 0)

func _process(delta: float) -> void:
	if is_instance_valid(queso_decorativo):
		queso_decorativo.rotation_degrees += 10.0 * delta

func _on_btn_jugar_pressed() -> void:
	get_tree().change_scene_to_file("res://esenas/main.tscn")

func _on_btn_ajustes_pressed() -> void:
	menu_ajustes.show()

func _on_btn_salir_pressed() -> void:
	get_tree().quit()
