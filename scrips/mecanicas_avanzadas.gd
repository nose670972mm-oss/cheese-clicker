extends Control

const SCRIPT_EXTRAS: GDScript = preload("res://scrips/sistemas_extra.gd")

var main_node: Control
var extras_node: Node
var tienda_node: VBoxContainer

@onready var barra_fiebre: ProgressBar = $"../PanelPoderes/BarraFiebre"
@onready var btn_prestigio: Button = $"../PanelPoderes/BtnPrestigio"
@onready var btn_hab_corte: Button = $"../PanelPoderes/BtnCorteSismico"
@onready var btn_hab_turbo: Button = $"../PanelPoderes/BtnTurboLacteo"

var fiebre_valor: float = 0.0
var fiebre_activa: bool = false
var fiebre_tiempo: float = 0.0

var cd_corte: float = 0.0
var cd_turbo: float = 0.0
var turbo_activo_tiempo: float = 0.0

var descuento_tienda: float = 1.0
var tiempo_hora_feliz: float = 0.0
var timer_eventos: float = 28.0
var hitos_alcanzados: Dictionary = {}

var contenedor_cursores: Control
var angulo_orbita: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_node = get_parent() as Control
	extras_node = main_node.extras
	tienda_node = main_node.tienda
	
	_construir_cursores_orbitales()
	
	btn_prestigio.pressed.connect(_ejecutar_prestigio)
	btn_hab_corte.pressed.connect(_usar_corte_sismico)
	btn_hab_turbo.pressed.connect(_usar_turbo_lacteo)
	main_node.btn_queso.queso_clicado.connect(_al_clicar_queso)

func _process(delta: float) -> void:
	angulo_orbita = fmod(angulo_orbita + delta * 0.65, TAU)
	_actualizar_cursores_orbitales()
	
	if fiebre_activa:
		fiebre_tiempo -= delta
		barra_fiebre.value = (fiebre_tiempo / 8.0) * 100.0
		if fiebre_tiempo <= 0.0:
			fiebre_activa = false
			fiebre_valor = 0.0
			barra_fiebre.modulate = Color.WHITE
	else:
		fiebre_valor = maxf(0.0, fiebre_valor - delta * 14.0)
		barra_fiebre.value = fiebre_valor
	
	if cd_corte > 0.0:
		cd_corte = maxf(0.0, cd_corte - delta)
		btn_hab_corte.disabled = true
		btn_hab_corte.text = "%s (%ds)" % [tr("Corte Sísmico"), int(ceil(cd_corte))]
	else:
		btn_hab_corte.disabled = false
		btn_hab_corte.text = tr("Corte Sísmico")
	
	if turbo_activo_tiempo > 0.0:
		turbo_activo_tiempo -= delta
	
	if cd_turbo > 0.0:
		cd_turbo = maxf(0.0, cd_turbo - delta)
		btn_hab_turbo.disabled = true
		btn_hab_turbo.text = "%s (%ds)" % [tr("Turbo Lácteo"), int(ceil(cd_turbo))]
	else:
		btn_hab_turbo.disabled = false
		btn_hab_turbo.text = tr("Turbo Lácteo")
	
	if tiempo_hora_feliz > 0.0:
		tiempo_hora_feliz -= delta
		if tiempo_hora_feliz <= 0.0:
			descuento_tienda = 1.0
	
	timer_eventos -= delta
	if timer_eventos <= 0.0:
		timer_eventos = randf_range(35.0, 55.0)
		_disparar_evento_aleatorio()
	
	_verificar_hitos_edificios()
	
	var anejos_ganables: int = maxi(0, int(extras_node.calcular_anejos_al_reiniciar()) - int(extras_node.quesos_anejos))
	btn_prestigio.text = "%s (+%d)" % [tr("MADURAR"), anejos_ganables]
	btn_prestigio.disabled = anejos_ganables <= 0

func _al_clicar_queso() -> void:
	if fiebre_activa:
		var bono: float = float(main_node.calcular_poder_clic_actual()) * 2.0
		main_node.quesos += bono
		return
	
	fiebre_valor = minf(100.0, fiebre_valor + 3.2)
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
	var cant_cursores: int = mini(36, int(tienda_node.generadores["cursor"]["cantidad"]))
	while contenedor_cursores.get_child_count() < cant_cursores:
		var lbl: Label = Label.new()
		lbl.text = "▲"
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.75))
		lbl.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.0))
		lbl.add_theme_constant_override("outline_size", 3)
		contenedor_cursores.add_child(lbl)
	
	var btn_q: TextureButton = main_node.btn_queso
	var centro: Vector2 = btn_q.position + (btn_q.size * 0.5)
	var radio: float = (btn_q.size.x * 0.5 * btn_q.scale.x) + 26.0
	for i: int in range(contenedor_cursores.get_child_count()):
		var nodo: Label = contenedor_cursores.get_child(i) as Label
		var ang: float = angulo_orbita + (TAU / float(maxi(1, cant_cursores))) * float(i)
		var pulso: float = sin(angulo_orbita * 4.0 + float(i)) * 5.0
		nodo.position = centro + Vector2(cos(ang), sin(ang)) * (radio + pulso) - Vector2(8.0, 10.0)
		nodo.rotation = ang - PI * 0.5

func _usar_corte_sismico() -> void:
	if cd_corte > 0.0:
		return
	cd_corte = 30.0
	var ganancia: float = float(main_node.calcular_poder_clic_actual()) * 25.0
	main_node.quesos += ganancia
	extras_node.quesos_historicos += ganancia
	main_node.mostrar_flotante(ganancia, main_node.btn_queso.global_position + Vector2(110.0, 110.0), false, true)
	main_node.actualizar_ui()

func _usar_turbo_lacteo() -> void:
	if cd_turbo > 0.0:
		return
	cd_turbo = 45.0
	extras_node.multiplicador_frenesi = maxf(float(extras_node.multiplicador_frenesi), 2.0)
	extras_node.tiempo_frenesi_restante = maxf(float(extras_node.tiempo_frenesi_restante), 10.0)
	main_node._mostrar_banner(tr("Turbo Lácteo") + " x2 (10s)!", Color(0.3, 0.9, 1.0))

func _disparar_evento_aleatorio() -> void:
	var tipo: int = randi() % 3
	if tipo == 0:
		descuento_tienda = 0.75
		tiempo_hora_feliz = 20.0
		main_node._mostrar_banner(tr("HORA FELIZ (-25% Tienda)"), Color(0.4, 1.0, 0.5))
	elif tipo == 1:
		main_node._mostrar_banner(tr("LLUVIA DE QUESOS!"), Color(1.0, 0.88, 0.2))
		_invocar_lluvia_quesos()
	else:
		_invocar_caja_misteriosa()

func _invocar_lluvia_quesos() -> void:
	var ancho: float = get_viewport().get_visible_rect().size.x
	var alto: float = get_viewport().get_visible_rect().size.y
	for i: int in range(10):
		var gota: Button = Button.new()
		gota.text = "QUESO +"
		gota.position = Vector2(randf_range(120.0, maxf(250.0, ancho - 420.0)), -50.0 - float(i) * 45.0)
		add_child(gota)
		
		gota.pressed.connect(func() -> void:
			var premio: float = maxf(15.0, float(main_node.queso_por_segundo) * 12.0 + float(main_node.calcular_poder_clic_actual()) * 5.0)
			main_node.quesos += premio
			extras_node.quesos_historicos += premio
			main_node.mostrar_flotante(premio, gota.global_position, false, false)
			main_node.actualizar_ui()
			gota.queue_free()
		)
		
		var tw: Tween = gota.create_tween()
		tw.tween_property(gota, "position:y", alto + 60.0, randf_range(4.0, 6.0))
		tw.tween_callback(gota.queue_free)

func _invocar_caja_misteriosa() -> void:
	var caja: Button = Button.new()
	caja.text = tr("CAJA MISTERIOSA")
	caja.custom_minimum_size = Vector2(170.0, 46.0)
	caja.position = Vector2(250.0, get_viewport().get_visible_rect().size.y - 80.0)
	add_child(caja)
	
	caja.pressed.connect(func() -> void:
		var premio: float = maxf(50.0, float(main_node.quesos) * 0.25 + float(main_node.queso_por_segundo) * 20.0)
		main_node.quesos += premio
		extras_node.quesos_historicos += premio
		main_node.mostrar_flotante(premio, caja.global_position, false, true)
		main_node.actualizar_ui()
		caja.queue_free()
	)
	
	var tw: Tween = caja.create_tween()
	tw.tween_interval(10.0)
	tw.tween_callback(caja.queue_free)

func _verificar_hitos_edificios() -> void:
	for id: String in tienda_node.generadores:
		var item: Dictionary = tienda_node.generadores[id] as Dictionary
		var cant: int = int(item["cantidad"])
		var nivel_hito: int = int(float(cant) / 25.0)
		var previo: int = int(hitos_alcanzados.get(id, 0))
		if nivel_hito > previo and nivel_hito > 0:
			hitos_alcanzados[id] = nivel_hito
			var qps_actual: float = float(item["qps"])
			var extra_qps: float = qps_actual * float(cant)
			item["qps"] = qps_actual * 2.0
			main_node.queso_por_segundo += extra_qps
			main_node._mostrar_banner("%s %s (x2)" % [tr("HITO x2:"), tr(String(item["nombre"]))], Color(1.0, 0.85, 0.2))

func _ejecutar_prestigio() -> void:
	var nuevos_anejos: int = int(extras_node.calcular_anejos_al_reiniciar())
	if nuevos_anejos <= int(extras_node.quesos_anejos):
		return
	
	extras_node.quesos_anejos = nuevos_anejos
	main_node.quesos = 0.0
	main_node.nivel_clic = 1
	tienda_node.nivel_mejora_clic = 1
	tienda_node.coste_clic = 100.0
	main_node.queso_por_segundo = 0.0
	
	var costes_base: Dictionary = {
		"cursor": 15.0, "rallador": 100.0, "raton": 1100.0, "vaca": 12000.0,
		"granja": 130000.0, "fabrica": 1400000.0, "cueva": 20000000.0,
		"banco": 330000000.0, "templo": 5100000000.0, "luna": 75000000000.0, "portal": 1000000000000.0
	}
	for id: String in tienda_node.generadores:
		tienda_node.generadores[id]["cantidad"] = 0
		if costes_base.has(id):
			tienda_node.generadores[id]["coste"] = costes_base[id]
	
	extras_node.verificar_logros()
	extras_node.guardar_partida(main_node, tienda_node)
	main_node.actualizar_ui()
	main_node._mostrar_banner("%s: +%d%%!" % [tr("MADURAR"), int(extras_node.quesos_anejos) * 10], Color(1.0, 0.75, 0.1))
