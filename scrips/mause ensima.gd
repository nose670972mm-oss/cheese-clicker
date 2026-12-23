extends Node

const VALOR_NORMAL: float = 1.0
const VALOR_HOVER: float = 0.68
const VALOR_PRESSED: float = 0.50

func _ready() -> void:
	get_tree().tree_changed.connect(_registrar_todos_los_botones)
	_registrar_todos_los_botones()

func _registrar_todos_los_botones() -> void:
	if not is_inside_tree():
		return
	var arbol: SceneTree = get_tree()
	if arbol == null or arbol.root == null:
		return
	_buscar_botones(arbol.root)

func _buscar_botones(nodo: Node) -> void:
	if nodo is BaseButton and not (nodo is TextureButton):
		if not nodo.has_meta("efecto_hover_conectado"):
			nodo.set_meta("efecto_hover_conectado", true)
			nodo.mouse_entered.connect(_al_entrar_raton.bind(nodo))
			nodo.mouse_exited.connect(_al_salir_raton.bind(nodo))
			nodo.button_down.connect(_al_presionar.bind(nodo))
			nodo.button_up.connect(_al_soltar.bind(nodo))
	
	for hijo in nodo.get_children():
		_buscar_botones(hijo)

func _al_entrar_raton(boton: BaseButton) -> void:
	if is_instance_valid(boton) and not boton.disabled:
		_aplicar_oscuridad(boton, VALOR_HOVER, 0.08)

func _al_salir_raton(boton: BaseButton) -> void:
	if is_instance_valid(boton):
		_aplicar_oscuridad(boton, VALOR_NORMAL, 0.10)

func _al_presionar(boton: BaseButton) -> void:
	if is_instance_valid(boton) and not boton.disabled:
		_aplicar_oscuridad(boton, VALOR_PRESSED, 0.04)

func _al_soltar(boton: BaseButton) -> void:
	if is_instance_valid(boton) and not boton.disabled:
		var destino: float = VALOR_HOVER if boton.is_hovered() else VALOR_NORMAL
		_aplicar_oscuridad(boton, destino, 0.06)

func _aplicar_oscuridad(boton: BaseButton, valor_objetivo: float, duracion: float) -> void:
	var tween: Tween = boton.create_tween()
	if boton.material is ShaderMaterial:
		tween.tween_property(boton.material, "shader_parameter/oscuridad_de_colores_seleccionados", valor_objetivo, duracion)
	else:
		tween.tween_property(boton, "modulate", Color(valor_objetivo, valor_objetivo, valor_objetivo, 1.0), duracion)
