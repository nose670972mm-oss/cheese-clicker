extends Control

const SCRIPT_EXTRAS = preload("res://scrips/sistemas_extra.gd")
const FUENTE_LILITA = preload("res://fonts/lilita-one.regular.ttf")

var main_node: Control
var extras_node: Node
var tienda_node: VBoxContainer

# 1. Barra de Fiebre (Overload x3)
var barra_fiebre: ProgressBar
var fiebre_valor: float = 0.0
var fiebre_activa: bool = false
var fiebre_tiempo: float = 0.0

# 2. Habilidades Activas (Cooldowns)
var btn_hab_corte: Button
var btn_hab_turbo: Button
var cd_corte: float = 0.0
var cd_turbo: float = 0.0
var turbo_activo_tiempo: float = 0.0

# 3. Eventos Dinámicos (Hora Feliz, Lluvia de Quesos, Caja Misteriosa)
var descuento_tienda: float = 1.0
var tiempo_hora_feliz: float = 0.0
var timer_eventos: float = 28.0

# 4. Hitos de Edificios (cada 25 unidades duplica producción)
var hitos_alcanzados: Dictionary = {}

# 5. Cursores Orbitales visuales
var contenedor_cursores: Control
var angulo_orbita: float = 0.0

# 6. Ventanas Modales (Logros, Estadísticas, Prestigio)
var panel_modal: PanelContainer
var label_modal_titulo: Label
var lista_modal: VBoxContainer
var btn_logros: Button
var btn_prestigio: Button
var btn_stats: Button

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	main_node = get_parent()
	extras_node = main_node.extras
	tienda_node = main_node.tienda
	
	_construir_cursores_orbitales()
	_construir_hud_lateral_y_poderes()
	_construir_modal()
	
	# Conectar señal de clic del queso para alimentar la Barra de Fiebre
	main_node.btn_queso.queso_clicado.connect(_al_clicar_queso)

func _process(delta: float) -> void:
	# 1. Rotar cursores orbitales alrededor del queso central
	angulo_orbita = fmod(angulo_orbita + delta * 0.65, TAU)
	_actualizar_cursores_orbitales()
	
	# 2. Gestión de Barra de Fiebre
	if fiebre_activa:
		fiebre_tiempo -= delta
		barra_fiebre.value = (fiebre_tiempo / 8.0) * 100.0
		if fiebre_tiempo <= 0.0:
			fiebre_activa = false
			fiebre_valor = 0.0
			barra_fiebre.modulate = Color.WHITE
	else:
		fiebre_valor = max(0.0, fiebre_valor - delta * 14.0)
		barra_fiebre.value = fiebre_valor
	
	# 3. Enfriamientos de Habilidades Activas
	if cd_corte > 0.0:
		cd_corte = max(0.0, cd_corte - delta)
		btn_hab_corte.disabled = true
		btn_hab_corte.text = "%s (%ds)" % [tr("Corte Sísmico"), int(ceil(cd_corte))]
	else:
		btn_hab_corte.disabled = false
		btn_hab_corte.text = tr("Corte Sísmico")
	
	if turbo_activo_tiempo > 0.0:
		turbo_activo_tiempo -= delta
	
	if cd_turbo > 0.0:
		cd_turbo = max(0.0, cd_turbo - delta)
		btn_hab_turbo.disabled = true
		btn_hab_turbo.text = "%s (%ds)" % [tr("Turbo Lácteo"), int(ceil(cd_turbo))]
	else:
		btn_hab_turbo.disabled = false
		btn_hab_turbo.text = tr("Turbo Lácteo")
	
	# 4. Temporizador de Eventos Aleatorios (Hora Feliz, Lluvia de Quesos, Caja Misteriosa)
	if tiempo_hora_feliz > 0.0:
		tiempo_hora_feliz -= delta
		if tiempo_hora_feliz <= 0.0:
			descuento_tienda = 1.0
	
	timer_eventos -= delta
	if timer_eventos <= 0.0:
		timer_eventos = randf_range(35.0, 55.0)
		_disparar_evento_aleatorio()
	
	# 5. Revisar Hitos de Edificios (cada 25 unidades)
	_verificar_hitos_edificios()
	_actualizar_botones_superiores()

func _al_clicar_queso() -> void:
	if fiebre_activa:
		# Durante sobrecarga x3 damos un bono extra por clic
		var bono: float = main_node.calcular_poder_clic_actual() * 2.0
		main_node.quesos += bono
		return
	
	fiebre_valor = min(100.0, fiebre_valor + 3.2)
	if fiebre_valor >= 100.0:
		fiebre_activa = true
		fiebre_tiempo = 8.0
		barra_fiebre.modulate = Color(1.0, 0.4, 0.1, 1.0)
		main_node._mostrar_banner(tr("SOBRECARGA LÁCTEA x3!"), Color(1.0, 0.45, 0.1))

func _construir_cursores_orbitales() -> void:
	contenedor_cursores = Control.new()
	contenedor_cursores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_node.get_node("ZonaCentral").add_child(contenedor_cursores)

func _actualizar_cursores_orbitales() -> void:
	var cant_cursores: int = min(36, tienda_node.generadores["cursor"]["cantidad"])
	while contenedor_cursores.get_child_count() < cant_cursores:
		var lbl := Label.new()
		lbl.text = "▲"
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.75))
		lbl.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.0))
		lbl.add_theme_constant_override("outline_size", 3)
		contenedor_cursores.add_child(lbl)
	
	var btn_q: TextureButton = main_node.btn_queso
	var centro: Vector2 = btn_q.position + (btn_q.size * 0.5)
	var radio: float = (btn_q.size.x * 0.5 * btn_q.scale.x) + 26.0
	for i in range(contenedor_cursores.get_child_count()):
		var nodo: Label = contenedor_cursores.get_child(i)
		var ang: float = angulo_orbita + (TAU / max(1, cant_cursores)) * i
		var pulso: float = sin(angulo_orbita * 4.0 + i) * 5.0
		nodo.position = centro + Vector2(cos(ang), sin(ang)) * (radio + pulso) - Vector2(8, 10)
		nodo.rotation = ang - PI * 0.5

func _construir_hud_lateral_y_poderes() -> void:
	# Columna izquierda con Logros, Estadísticas, Prestigio y Poderes Activos
	var panel_izq := VBoxContainer.new()
	panel_izq.position = Vector2(20, 75)
	panel_izq.custom_minimum_size = Vector2(210, 0)
	panel_izq.add_theme_constant_override("separation", 8)
	add_child(panel_izq)
	
	# Barra de Fiebre
	barra_fiebre = ProgressBar.new()
	barra_fiebre.custom_minimum_size = Vector2(210, 22)
	barra_fiebre.max_value = 100.0
	barra_fiebre.show_percentage = false
	panel_izq.add_child(barra_fiebre)
	
	btn_logros = _crear_boton_ui("LOGROS (0/26)")
	btn_logros.pressed.connect(_abrir_modal_logros)
	panel_izq.add_child(btn_logros)
	
	btn_stats = _crear_boton_ui("ESTADÍSTICAS")
	btn_stats.pressed.connect(_abrir_modal_estadisticas)
	panel_izq.add_child(btn_stats)
	
	btn_prestigio = _crear_boton_ui("MADURAR (+0)")
	btn_prestigio.pressed.connect(_ejecutar_prestigio)
	panel_izq.add_child(btn_prestigio)
	
	# Habilidades Activas
	btn_hab_corte = _crear_boton_ui("Corte Sísmico")
	btn_hab_corte.pressed.connect(_usar_corte_sismico)
	panel_izq.add_child(btn_hab_corte)
	
	btn_hab_turbo = _crear_boton_ui("Turbo Lácteo")
	btn_hab_turbo.pressed.connect(_usar_turbo_lacteo)
	panel_izq.add_child(btn_hab_turbo)

func _crear_boton_ui(texto_clave: String) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(210, 38)
	btn.add_theme_font_override("font", FUENTE_LILITA)
	btn.add_theme_font_size_override("font_size", 15)
	btn.text = tr(texto_clave)
	return btn

func _actualizar_botones_superiores() -> void:
	var desbloqueados: int = 0
	for k in extras_node.logros:
		if extras_node.logros[k]["desbloqueado"]:
			desbloqueados += 1
	btn_logros.text = "%s (%d/%d)" % [tr("LOGROS"), desbloqueados, extras_node.logros.size()]
	btn_stats.text = tr("ESTADÍSTICAS")
	
	var anejos_ganables: int = extras_node.calcular_anejos_al_reiniciar() - extras_node.quesos_anejos
	anejos_ganables = max(0, anejos_ganables)
	btn_prestigio.text = "%s (+%d)" % [tr("MADURAR"), anejos_ganables]
	btn_prestigio.disabled = anejos_ganables <= 0

func _usar_corte_sismico() -> void:
	if cd_corte > 0.0:
		return
	cd_corte = 30.0
	var ganancia: float = main_node.calcular_poder_clic_actual() * 25.0
	main_node.quesos += ganancia
	extras_node.quesos_historicos += ganancia
	main_node.mostrar_flotante(ganancia, main_node.btn_queso.global_position + Vector2(110, 110), false, true)
	main_node.actualizar_ui()

func _usar_turbo_lacteo() -> void:
	if cd_turbo > 0.0:
		return
	cd_turbo = 45.0
	extras_node.multiplicador_frenesi = max(extras_node.multiplicador_frenesi, 2.0)
	extras_node.tiempo_frenesi_restante = max(extras_node.tiempo_frenesi_restante, 10.0)
	main_node._mostrar_banner(tr("Turbo Lácteo") + " x2 (10s)!", Color(0.3, 0.9, 1.0))

func _disparar_evento_aleatorio() -> void:
	var tipo: int = randi() % 3
	if tipo == 0:
		# Hora Feliz: 25% de descuento en la tienda por 20s
		descuento_tienda = 0.75
		tiempo_hora_feliz = 20.0
		main_node._mostrar_banner(tr("HORA FELIZ (-25% Tienda)"), Color(0.4, 1.0, 0.5))
	elif tipo == 1:
		# Lluvia de 10 quesos atrapables desde el cielo
		main_node._mostrar_banner(tr("LLUVIA DE QUESOS!"), Color(1.0, 0.88, 0.2))
		_invocar_lluvia_quesos()
	else:
		# Caja Misteriosa flotante
		_invocar_caja_misteriosa()

func _invocar_lluvia_quesos() -> void:
	var ancho: float = get_viewport().get_visible_rect().size.x
	var alto: float = get_viewport().get_visible_rect().size.y
	for i in range(10):
		var gota := Button.new()
		gota.text = "QUESO +"
		gota.position = Vector2(randf_range(120.0, max(250.0, ancho - 420.0)), -50.0 - i * 45.0)
		add_child(gota)
		
		gota.pressed.connect(func() -> void:
			var premio: float = max(15.0, main_node.queso_por_segundo * 12.0 + main_node.calcular_poder_clic_actual() * 5.0)
			main_node.quesos += premio
			extras_node.quesos_historicos += premio
			main_node.mostrar_flotante(premio, gota.global_position, false, false)
			main_node.actualizar_ui()
			gota.queue_free()
		)
		
		var tw := gota.create_tween()
		tw.tween_property(gota, "position:y", alto + 60.0, randf_range(4.0, 6.0))
		tw.tween_callback(gota.queue_free)

func _invocar_caja_misteriosa() -> void:
	var caja := Button.new()
	caja.text = tr("CAJA MISTERIOSA")
	caja.custom_minimum_size = Vector2(170, 46)
	caja.position = Vector2(250.0, get_viewport().get_visible_rect().size.y - 80.0)
	add_child(caja)
	caja.pressed.connect(func() -> void:
		var premio: float = max(50.0, main_node.quesos * 0.25 + main_node.queso_por_segundo * 20.0)
		main_node.quesos += premio
		extras_node.quesos_historicos += premio
		main_node.mostrar_flotante(premio, caja.global_position, false, true)
		main_node.actualizar_ui()
		caja.queue_free()
	)
	var tw := caja.create_tween()
	tw.tween_interval(10.0)
	tw.tween_callback(caja.queue_free)

func _verificar_hitos_edificios() -> void:
	for id in tienda_node.generadores:
		var item: Dictionary = tienda_node.generadores[id]
		var cant: int = item["cantidad"]
		var nivel_hito: int = int(float(cant) / 25.0)
		var previo: int = hitos_alcanzados.get(id, 0)
		if nivel_hito > previo and nivel_hito > 0:
			hitos_alcanzados[id] = nivel_hito
			var extra_qps: float = item["qps"] * cant
			item["qps"] *= 2.0
			main_node.queso_por_segundo += extra_qps
			main_node._mostrar_banner("%s %s (x2)" % [tr("HITO x2:"), tr(item["nombre"])], Color(1.0, 0.85, 0.2))

func _ejecutar_prestigio() -> void:
	var nuevos_anejos: int = extras_node.calcular_anejos_al_reiniciar()
	if nuevos_anejos <= extras_node.quesos_anejos:
		return
	extras_node.quesos_anejos = nuevos_anejos
	main_node.quesos = 0.0
	main_node.nivel_clic = 1
	tienda_node.nivel_mejora_clic = 1
	tienda_node.coste_clic = 100
	main_node.queso_por_segundo = 0.0
	var costes_base := {
		"cursor": 15, "rallador": 100, "raton": 1100, "vaca": 12000,
		"granja": 130000, "fabrica": 1400000, "cueva": 20000000,
		"banco": 330000000, "templo": 5100000000, "luna": 75000000000, "portal": 1000000000000
	}
	for id in tienda_node.generadores:
		tienda_node.generadores[id]["cantidad"] = 0
		tienda_node.generadores[id]["coste"] = costes_base[id]
	extras_node.verificar_logros()
	extras_node.guardar_partida(main_node, tienda_node)
	main_node.actualizar_ui()
	main_node._mostrar_banner("%s: +%d%%!" % [tr("MADURAR"), extras_node.quesos_anejos * 10], Color(1.0, 0.75, 0.1))

func _construir_modal() -> void:
	panel_modal = PanelContainer.new()
	panel_modal.visible = false
	panel_modal.custom_minimum_size = Vector2(440, 380)
	panel_modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel_modal.z_index = 50
	add_child(panel_modal)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel_modal.add_child(vbox)
	label_modal_titulo = Label.new()
	label_modal_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_modal_titulo.add_theme_font_override("font", FUENTE_LILITA)
	label_modal_titulo.add_theme_font_size_override("font_size", 24)
	vbox.add_child(label_modal_titulo)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(410, 270)
	vbox.add_child(scroll)
	lista_modal = VBoxContainer.new()
	lista_modal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lista_modal)
	var btn_cerrar := Button.new()
	btn_cerrar.text = tr("Cerrar")
	btn_cerrar.add_theme_font_override("font", FUENTE_LILITA)
	btn_cerrar.pressed.connect(func() -> void: panel_modal.hide())
	vbox.add_child(btn_cerrar)

func _abrir_modal_logros() -> void:
	for h in lista_modal.get_children():
		h.queue_free()
	label_modal_titulo.text = tr("LOGROS")
	for k in extras_node.logros:
		var info: Dictionary = extras_node.logros[k]
		var lbl := Label.new()
		var ok: bool = info["desbloqueado"]
		lbl.text = ("%s %s" % ["[✔]" if ok else "[🔒]", tr(info["nombre"])])
		lbl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5) if ok else Color(0.75, 0.75, 0.75))
		lista_modal.add_child(lbl)
	panel_modal.show()

func _abrir_modal_estadisticas() -> void:
	for h in lista_modal.get_children():
		h.queue_free()
	label_modal_titulo.text = tr("ESTADÍSTICAS")
	var lineas: Array[String] = [
		"Clics Totales: %d" % extras_node.clics_totales,
		"Quesos Históricos: %s" % SCRIPT_EXTRAS.formatear_numero(extras_node.quesos_historicos),
		"Quesos Añejos (Prestigio): %d (+%d%%)" % [extras_node.quesos_anejos, extras_node.quesos_anejos * 10],
		"Poder por Clic: %s" % SCRIPT_EXTRAS.formatear_numero(main_node.calcular_poder_clic_actual()),
		"Tiempo Jugado: %d min %d s" % [int(extras_node.tiempo_jugado / 60.0), int(extras_node.tiempo_jugado) % 60]
	]
	for texto in lineas:
		var lbl := Label.new()
		lbl.text = texto
		lista_modal.add_child(lbl)
	panel_modal.show()
