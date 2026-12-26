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

func _aplicar_oscuridad(boton: BaseButton, valor: float, duracion: float) -> void:
	if not is_instance_valid(boton):
		return
	var mat := boton.material as ShaderMaterial
	var tiene_prop: bool = false
	if mat != null and mat.shader != null:
		for u in mat.shader.get_shader_uniform_list():
			if str(u.get("name", "")) == "oscuridad_de_colores_seleccionados":
				tiene_prop = true
				break
	var tw := boton.create_tween()
	if tiene_prop:
		var actual_var: Variant = mat.get_shader_parameter("oscuridad_de_colores_seleccionados")
		var actual: float = float(actual_var) if actual_var != null else 1.0
		tw.tween_method(func(v: float) -> void:
			if is_instance_valid(mat):
				mat.set_shader_parameter("oscuridad_de_colores_seleccionados", v)
		, actual, valor, duracion)
	else:
		tw.tween_property(boton, "modulate", Color(valor, valor, valor, 1.0), duracion)
