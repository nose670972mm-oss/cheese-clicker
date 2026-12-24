extends Node

const RUTA_GUARDADO: String = "user://partida.cfg"

signal notificacion_evento(texto: String, color: Color)

var clics_totales: int = 0
var quesos_historicos: float = 0.0
var tiempo_jugado: float = 0.0
var quesos_anejos: int = 0

var prob_critico: float = 0.08
var mult_critico: float = 5.0
var multiplicador_frenesi: float = 1.0
var tiempo_frenesi_restante: float = 0.0

var tiempo_para_dorado: float = 45.0
var _acumulador_logros: float = 0.0
var btn_dorado: Button

var logros: Dictionary = {
	# --- 12 LOGROS DE FINALES ---
	"final_1":   { "nombre": "Final 1: El Primer Bocadillo (100K)",          "desbloqueado": false },
	"final_2":   { "nombre": "Final 2: Quesería del Barrio (10M)",           "desbloqueado": false },
	"final_3":   { "nombre": "Final 3: Monopolio Nacional (1B)",             "desbloqueado": false },
	"final_4":   { "nombre": "Final 4: Luna de Cheddar (100B)",              "desbloqueado": false },
	"final_5":   { "nombre": "Final 5: Imperio Galáctico (10T)",             "desbloqueado": false },
	"final_6":   { "nombre": "Final 6: Agujero Negro de Fondue (10 Billi)",  "desbloqueado": false },
	"final_7":   { "nombre": "Final 7: La Vía Láctea Literal (10 Trilli)",   "desbloqueado": false },
	"final_8":   { "nombre": "Final 8: Multiverso Parmesano (10 Cuatri)",    "desbloqueado": false },
	"final_9":   { "nombre": "Final 9: Mozzarella Infinita (10 Quinti)",     "desbloqueado": false },
	"final_10":  { "nombre": "Final 10: Dios de la Fermentación (10 Sexti)", "desbloqueado": false },
	"final_11":  { "nombre": "Final 11: Colapso Cuántico (10 Septi)",        "desbloqueado": false },
	"final_12":  { "nombre": "Final 12: DECILLÓN SUPREMO (1 Decillón)",      "desbloqueado": false },

	# --- 8 LOGROS DE CLICS ---
	"clic_1":    { "nombre": "Primer Corte (1 clic)",                        "desbloqueado": false },
	"clic_50":   { "nombre": "Aprendiz de Corte (50 clics)",                 "desbloqueado": false },
	"clic_100":  { "nombre": "Dedo Calentando (100 clics)",                  "desbloqueado": false },
	"clic_500":  { "nombre": "Mano Incansable (500 clics)",                  "desbloqueado": false },
	"clic_1k":   { "nombre": "Dedo de Acero (1K clics)",                     "desbloqueado": false },
	"clic_5k":   { "nombre": "Tormenta de Clics (5K clics)",                 "desbloqueado": false },
	"clic_15k":  { "nombre": "Taladro Humano (15K clics)",                   "desbloqueado": false },
	"clic_50k":  { "nombre": "Leyenda del Ratón (50K clics)",                "desbloqueado": false },

	# --- 10 LOGROS DE PRODUCCIÓN HISTÓRICA ---
	"queso_100":  { "nombre": "Puñado de Queso (100)",                       "desbloqueado": false },
	"queso_1k":   { "nombre": "Maestro Quesero (1K)",                        "desbloqueado": false },
	"queso_10k":  { "nombre": "Despensa Repleta (10K)",                      "desbloqueado": false },
	"queso_100k": { "nombre": "Bodega Llena (100K)",                         "desbloqueado": false },
	"queso_1m":   { "nombre": "Millonario del Cheddar (1M)",                 "desbloqueado": false },
	"queso_1b":   { "nombre": "Magnate del Gruyère (1B)",                    "desbloqueado": false },
	"queso_1t":   { "nombre": "Emperador Lácteo (1T)",                       "desbloqueado": false },
	"queso_1bi":  { "nombre": "Soberano de Billones (1 Billi)",              "desbloqueado": false },
	"queso_1qi":  { "nombre": "Conquistador Quintillón (1 Quinti)",          "desbloqueado": false },
	"queso_1dc":  { "nombre": "Señor del Decillón (1 Decillón)",             "desbloqueado": false },

	# --- 11 LOGROS DE PRIMER EDIFICIO ---
	"edif_cursor":   { "nombre": "Mano Ayudante (1 Cursor)",                 "desbloqueado": false },
	"edif_rallador": { "nombre": "Rallando Fino (1 Rallador)",               "desbloqueado": false },
	"edif_raton":    { "nombre": "Contratación Roedora (1 Ratón)",           "desbloqueado": false },
	"edif_vaca":     { "nombre": "Granja en Marcha (1 Vaca)",                "desbloqueado": false },
	"edif_granja":   { "nombre": "Terrateniente (1 Granja)",                 "desbloqueado": false },
	"edif_fabrica":  { "nombre": "Revolución Industrial (1 Fábrica)",        "desbloqueado": false },
	"edif_cueva":    { "nombre": "Aroma Añejo (1 Cueva)",                    "desbloqueado": false },
	"edif_banco":    { "nombre": "Reserva Federal (1 Banco)",                "desbloqueado": false },
	"edif_templo":   { "nombre": "Culto al Queso (1 Templo)",                "desbloqueado": false },
	"edif_luna":     { "nombre": "Un Pequeño Paso (1 Mina Lunar)",           "desbloqueado": false },
	"edif_portal":   { "nombre": "Señor del Multiverso (1 Portal)",          "desbloqueado": false },

	# --- 10 LOGROS DE CANTIDAD DE EDIFICIOS ---
	"cant_cursor_25":   { "nombre": "Ejército de Cursores (25 Cursores)",    "desbloqueado": false },
	"cant_cursor_100":  { "nombre": "Enjambre de Cursores (100 Cursores)",   "desbloqueado": false },
	"cant_rallador_50": { "nombre": "Fábrica de Virutas (50 Ralladores)",    "desbloqueado": false },
	"cant_raton_50":    { "nombre": "Sindicato Roedor (50 Ratones)",         "desbloqueado": false },
	"cant_vaca_50":     { "nombre": "Pradera Infinita (50 Vacas)",           "desbloqueado": false },
	"cant_granja_50":   { "nombre": "Imperio Agrícola (50 Granjas)",         "desbloqueado": false },
	"cant_fabrica_50":  { "nombre": "Potencia Industrial (50 Fábricas)",     "desbloqueado": false },
	"cant_banco_50":    { "nombre": "Monopolio Suizo (50 Bancos)",           "desbloqueado": false },
	"cant_luna_50":     { "nombre": "Colonia Lunar (50 Minas Lunares)",      "desbloqueado": false },
	"cant_portal_50":   { "nombre": "Brecha Dimensional (50 Portales)",      "desbloqueado": false },

	# --- 5 LOGROS ESPECIALES Y TIEMPO ---
	"frenesi_1":   { "nombre": "Fiebre del Cheddar (Frenesí x7)",            "desbloqueado": false },
	"prestigio_1": { "nombre": "Primera Maduración (Prestigio)",             "desbloqueado": false },
	"prestigio_5": { "nombre": "Maestro del Añejado (5 Prestigios)",         "desbloqueado": false },
	"multicolor":  { "nombre": "¡Queso Arcoíris! (Multicolor)",              "desbloqueado": false },
	"tiempo_15m":  { "nombre": "Vicio Total (15 min jugados)",               "desbloqueado": false }
}

func _ready() -> void:
	_crear_boton_queso_dorado()

func _process(delta: float) -> void:
	tiempo_jugado += delta
	_acumulador_logros += delta
	if _acumulador_logros >= 1.0:
		_acumulador_logros = 0.0
		verificar_logros()
	
	if tiempo_frenesi_restante > 0.0:
		tiempo_frenesi_restante -= delta
		if tiempo_frenesi_restante <= 0.0:
			multiplicador_frenesi = 1.0
			notificacion_evento.emit(tr("Fin del Frenesí x7"), Color(1.0, 0.7, 0.3))
	
	if btn_dorado != null and not btn_dorado.visible:
		tiempo_para_dorado -= delta
		if tiempo_para_dorado <= 0.0:
			_aparecer_queso_dorado()

func _crear_boton_queso_dorado() -> void:
	btn_dorado = Button.new()
	btn_dorado.text = tr("QUESO DORADO!")
	btn_dorado.visible = false
	btn_dorado.z_index = 25
	btn_dorado.custom_minimum_size = Vector2(160.0, 48.0)
	btn_dorado.add_theme_color_override("font_color", Color(0.25, 0.12, 0.0))
	btn_dorado.pressed.connect(_on_queso_dorado_clicado)
	get_parent().add_child.call_deferred(btn_dorado)

func _aparecer_queso_dorado() -> void:
	var pantalla: Vector2 = get_viewport().get_visible_rect().size
	btn_dorado.position = Vector2(
		randf_range(80.0, maxf(200.0, pantalla.x - 450.0)),
		randf_range(120.0, maxf(250.0, pantalla.y - 120.0))
	)
	btn_dorado.visible = true
	btn_dorado.modulate = Color(1.0, 0.9, 0.2, 1.0)
	notificacion_evento.emit(tr("¡Apareció un Queso Dorado!"), Color(1.0, 0.88, 0.15))
	var tween: Tween = create_tween()
	tween.tween_interval(12.0)
	tween.tween_callback(func() -> void:
		if is_instance_valid(btn_dorado) and btn_dorado.visible:
			btn_dorado.visible = false
			tiempo_para_dorado = randf_range(50.0, 90.0)
	)

func _on_queso_dorado_clicado() -> void:
	btn_dorado.visible = false
	tiempo_para_dorado = randf_range(55.0, 95.0)
	multiplicador_frenesi = 7.0
	tiempo_frenesi_restante = 15.0
	desbloquear("frenesi_1")
	notificacion_evento.emit(tr("¡FRENESÍ x7 ACTIVADO (15s)!"), Color(1.0, 0.85, 0.1))

func calcular_ganancia_clic(poder_base: float) -> Dictionary:
	clics_totales += 1
	var es_critico: bool = randf() < prob_critico
	var bono_prestigio: float = 1.0 + (float(quesos_anejos) * 0.10)
	var total: float = poder_base * multiplicador_frenesi * bono_prestigio
	if es_critico:
		total *= mult_critico
	quesos_historicos += total
	verificar_logros()
	return { "cantidad": total, "critico": es_critico }

func calcular_produccion_segundo(qps_base: float) -> float:
	var bono_prestigio: float = 1.0 + (float(quesos_anejos) * 0.10)
	var total: float = qps_base * multiplicador_frenesi * bono_prestigio
	quesos_historicos += total
	verificar_logros()
	return total

func obtener_bono_prestigio() -> float:
	return 1.0 + (float(quesos_anejos) * 0.10)

func calcular_anejos_al_reiniciar() -> int:
	if quesos_historicos < 1_000_000.0:
		return 0
	return int(floor(sqrt(quesos_historicos / 1_000_000.0)))

func verificar_logros() -> void:
	var main_node: Node = get_parent()
	if clics_totales >= 1: desbloquear("clic_1")
	if clics_totales >= 50: desbloquear("clic_50")
	if clics_totales >= 100: desbloquear("clic_100")
	if clics_totales >= 500: desbloquear("clic_500")
	if clics_totales >= 1000: desbloquear("clic_1k")
	if clics_totales >= 5000: desbloquear("clic_5k")
	if clics_totales >= 15000: desbloquear("clic_15k")
	if clics_totales >= 50000: desbloquear("clic_50k")

	if quesos_historicos >= 100.0: desbloquear("queso_100")
	if quesos_historicos >= 1000.0: desbloquear("queso_1k")
	if quesos_historicos >= 10000.0: desbloquear("queso_10k")
	if quesos_historicos >= 100000.0: desbloquear("queso_100k")
	if quesos_historicos >= 1_000_000.0: desbloquear("queso_1m")
	if quesos_historicos >= 1_000_000_000.0: desbloquear("queso_1b")
	if quesos_historicos >= 1_000_000_000_000.0: desbloquear("queso_1t")
	if quesos_historicos >= 1e15: desbloquear("queso_1bi")
	if quesos_historicos >= 1e24: desbloquear("queso_1qi")
	if quesos_historicos >= 1e33: desbloquear("queso_1dc")

	if quesos_anejos >= 1: desbloquear("prestigio_1")
	if quesos_anejos >= 5: desbloquear("prestigio_5")
	if tiempo_jugado >= 900.0: desbloquear("tiempo_15m")

	if main_node != null and "tienda" in main_node and main_node.get("tienda") != null:
		var tienda_ref: Node = main_node.get("tienda") as Node
		var gens: Dictionary = tienda_ref.get("generadores") as Dictionary
		for id: Variant in gens:
			var cant: int = int((gens[id] as Dictionary)["cantidad"])
			if cant >= 1:
				desbloquear("edif_" + str(id))
		if gens.has("cursor") and int((gens["cursor"] as Dictionary)["cantidad"]) >= 25: desbloquear("cant_cursor_25")
		if gens.has("cursor") and int((gens["cursor"] as Dictionary)["cantidad"]) >= 100: desbloquear("cant_cursor_100")
		if gens.has("rallador") and int((gens["rallador"] as Dictionary)["cantidad"]) >= 50: desbloquear("cant_rallador_50")
		if gens.has("raton") and int((gens["raton"] as Dictionary)["cantidad"]) >= 50: desbloquear("cant_raton_50")
		if gens.has("vaca") and int((gens["vaca"] as Dictionary)["cantidad"]) >= 50: desbloquear("cant_vaca_50")
		if gens.has("granja") and int((gens["granja"] as Dictionary)["cantidad"]) >= 50: desbloquear("cant_granja_50")
		if gens.has("fabrica") and int((gens["fabrica"] as Dictionary)["cantidad"]) >= 50: desbloquear("cant_fabrica_50")
		if gens.has("banco") and int((gens["banco"] as Dictionary)["cantidad"]) >= 50: desbloquear("cant_banco_50")
		if gens.has("luna") and int((gens["luna"] as Dictionary)["cantidad"]) >= 50: desbloquear("cant_luna_50")
		if gens.has("portal") and int((gens["portal"] as Dictionary)["cantidad"]) >= 50: desbloquear("cant_portal_50")

func desbloquear(id: String) -> void:
	if logros.has(id) and not bool((logros[id] as Dictionary)["desbloqueado"]):
		(logros[id] as Dictionary)["desbloqueado"] = true
		notificacion_evento.emit(tr("LOGRO DESBLOQUEADO: ") + tr(String((logros[id] as Dictionary)["nombre"])), Color(0.45, 1.0, 0.45))

static func formatear_numero(valor: float) -> String:
	if valor < 1000.0:
		return "%d" % int(valor)
	elif valor < 1e6:
		return "%.2f K" % (valor / 1e3)
	elif valor < 1e9:
		return "%.2f M" % (valor / 1e6)
	elif valor < 1e12:
		return "%.2f B" % (valor / 1e9)
	elif valor < 1e15:
		return "%.2f T" % (valor / 1e12)
	elif valor < 1e18:
		return "%.2f Billi" % (valor / 1e15)
	elif valor < 1e21:
		return "%.2f Trilli" % (valor / 1e18)
	elif valor < 1e24:
		return "%.2f Cuatri" % (valor / 1e21)
	elif valor < 1e27:
		return "%.2f Quinti" % (valor / 1e24)
	elif valor < 1e30:
		return "%.2f Sexti" % (valor / 1e27)
	elif valor < 1e33:
		return "%.2f Septi" % (valor / 1e30)
	else:
		return "%.2f Decillón" % (valor / 1e33)

func guardar_partida(main_node: Node, tienda_node: Node) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(RUTA_GUARDADO)
	cfg.set_value("progreso", "quesos", float(main_node.get("quesos")))
	cfg.set_value("progreso", "nivel_clic", int(tienda_node.get("nivel_mejora_clic")))
	cfg.set_value("progreso", "coste_clic", float(tienda_node.get("coste_clic")))
	cfg.set_value("progreso", "queso_por_segundo", float(main_node.get("queso_por_segundo")))
	cfg.set_value("progreso", "quesos_anejos", quesos_anejos)
	cfg.set_value("progreso", "ultima_conexion", Time.get_unix_time_from_system())
	cfg.set_value("estadisticas", "clics_totales", clics_totales)
	cfg.set_value("estadisticas", "quesos_historicos", quesos_historicos)
	cfg.set_value("estadisticas", "tiempo_jugado", tiempo_jugado)

	var cantidades: Dictionary = {}
	var costes: Dictionary = {}
	var producciones: Dictionary = {}
	var gens: Dictionary = tienda_node.get("generadores") as Dictionary
	for id: Variant in gens:
		var item: Dictionary = gens[id] as Dictionary
		cantidades[id] = item["cantidad"]
		costes[id] = item["coste"]
		producciones[id] = item["qps"]
	cfg.set_value("generadores", "cantidades", cantidades)
	cfg.set_value("generadores", "costes", costes)
	cfg.set_value("generadores", "producciones", producciones)

	var estado_logros: Dictionary = {}
	for k: Variant in logros:
		estado_logros[k] = (logros[k] as Dictionary)["desbloqueado"]
	cfg.set_value("logros", "estado", estado_logros)
	cfg.save(RUTA_GUARDADO)

func cargar_partida(main_node: Node, tienda_node: Node) -> float:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(RUTA_GUARDADO) != OK:
		return 0.0
	main_node.set("quesos", float(cfg.get_value("progreso", "quesos", 0.0)))
	tienda_node.set("nivel_mejora_clic", int(cfg.get_value("progreso", "nivel_clic", 1)))
	tienda_node.set("coste_clic", float(cfg.get_value("progreso", "coste_clic", 100.0)))
	main_node.set("queso_por_segundo", float(cfg.get_value("progreso", "queso_por_segundo", 0.0)))
	quesos_anejos = int(cfg.get_value("progreso", "quesos_anejos", 0))
	clics_totales = int(cfg.get_value("estadisticas", "clics_totales", 0))
	quesos_historicos = float(cfg.get_value("estadisticas", "quesos_historicos", 0.0))
	tiempo_jugado = float(cfg.get_value("estadisticas", "tiempo_jugado", 0.0))

	var cantidades: Dictionary = cfg.get_value("generadores", "cantidades", {}) as Dictionary
	var costes: Dictionary = cfg.get_value("generadores", "costes", {}) as Dictionary
	var producciones: Dictionary = cfg.get_value("generadores", "producciones", {}) as Dictionary
	var gens: Dictionary = tienda_node.get("generadores") as Dictionary
	for id: Variant in gens:
		var item: Dictionary = gens[id] as Dictionary
		if cantidades.has(id):
			item["cantidad"] = int(cantidades[id])
		if costes.has(id):
			item["coste"] = float(costes[id])
		if producciones.has(id):
			item["qps"] = float(producciones[id])

	var estado_logros: Dictionary = cfg.get_value("logros", "estado", {}) as Dictionary
	for k: Variant in estado_logros:
		if logros.has(k):
			(logros[k] as Dictionary)["desbloqueado"] = bool(estado_logros[k])

	var ultima: float = float(cfg.get_value("progreso", "ultima_conexion", 0.0))
	var qps_actual: float = float(main_node.get("queso_por_segundo"))
	if ultima > 0.0 and qps_actual > 0.0:
		var segundos_fuera: float = clampf(Time.get_unix_time_from_system() - ultima, 0.0, 28800.0)
		var ganado_offline: float = segundos_fuera * qps_actual * 0.5 * obtener_bono_prestigio()
		main_node.set("quesos", float(main_node.get("quesos")) + ganado_offline)
		quesos_historicos += ganado_offline
		return ganado_offline
	return 0.0
