extends Node

const VALOR_NORMAL: float = 1.0
const VALOR_HOVER: float = 0.72
const VALOR_PRESSED: float = 0.52

func _ready() -> void:
	get_tree().node_added.connect(_al_anadir_nodo)
	_recorrer_inicial(get_tree().root)

func _recorrer_inicial(nodo: Node) -> void:
	if nodo == null:
		return
	_al_anadir_nodo(nodo)
	for hijo in nodo.get_children():
		_recorrer_inicial(hijo)

func _al_anadir_nodo(nodo: Node) -> void:
	if nodo is BaseButton and not (nodo is TextureButton):
		if not nodo.has_meta("efecto_hover_conectado"):
			nodo.set_meta("efecto_hover_conectado", true)
			
			# Si usa ShaderMaterial, duplicarlo para que cada botón del VBoxContainer sea independiente
			if nodo.material is ShaderMaterial:
				nodo.material = nodo.material.duplicate()
			
			nodo.mouse_entered.connect(_al_entrar_raton.bind(nodo))
			nodo.mouse_exited.connect(_al_salir_raton.bind(nodo))
			nodo.button_down.connect(_al_presionar.bind(nodo))
			nodo.button_up.connect(_al_soltar.bind(nodo))
			nodo.focus_exited.connect(_al_salir_raton.bind(nodo))

func _al_entrar_raton(boton: BaseButton) -> void:
	if is_instance_valid(boton) and not boton.disabled:
		_aplicar_oscuridad(boton, VALOR_HOVER, 0.07)

func _al_salir_raton(boton: BaseButton) -> void:
	if is_instance_valid(boton):
		_aplicar_oscuridad(boton, VALOR_NORMAL, 0.09)

func _al_presionar(boton: BaseButton) -> void:
	if is_instance_valid(boton) and not boton.disabled:
		_aplicar_oscuridad(boton, VALOR_PRESSED, 0.04)

func _al_soltar(boton: BaseButton) -> void:
	if is_instance_valid(boton):
		if boton.disabled:
			_aplicar_oscuridad(boton, VALOR_NORMAL, 0.06)
		else:
			var destino: float = VALOR_HOVER if boton.is_hovered() else VALOR_NORMAL
			_aplicar_oscuridad(boton, destino, 0.06)

func _aplicar_oscuridad(boton: BaseButton, valor_objetivo: float, duracion: float) -> void:
	# Cancelar tween anterior del mismo botón para evitar que se atasque en listas VBoxContainer
	if boton.has_meta("tween_hover"):
		var tw_anterior: Tween = boton.get_meta("tween_hover")
		if tw_anterior != null and tw_anterior.is_running():
			tw_anterior.kill()
	
	var tween: Tween = boton.create_tween()
	boton.set_meta("tween_hover", tween)
	
	if boton.material is ShaderMaterial:
		tween.tween_property(boton.material, "shader_parameter/oscuridad_de_colores_seleccionados", valor_objetivo, duracion)
	else:
		tween.tween_property(boton, "modulate", Color(valor_objetivo, valor_objetivo, valor_objetivo, 1.0), duracion)
