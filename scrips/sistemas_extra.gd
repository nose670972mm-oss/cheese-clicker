extends Node

const RUTA_GUARDADO := "user://partida.cfg"

signal notificacion_evento(texto: String, color: Color)

var clics_totales: int = 0
var quesos_historicos: float = 0.0
var tiempo_jugado: float = 0.0

var multiplicador_combo: float = 1.0
var tiempo_sin_clic: float = 0.0
var prob_critico: float = 0.10
var mult_critico: float = 5.0

var multiplicador_frenesi: float = 1.0
var tiempo_frenesi_restante: float = 0.0
var temporizador_dorado: float = 35.0

var quesos_anejos: int = 0

# 25 Logros completos
var logros: Dictionary = {
	"clic_1":      { "nombre": "Primer Corte (1 clic)",              "desbloqueado": false },
	"clic_100":    { "nombre": "Dedo Calentando (100 clics)",        "desbloqueado": false },
	"clic_1000":   { "nombre": "Dedo de Acero (1K clics)",           "desbloqueado": false },
	"clic_5000":   { "nombre": "Tormenta de Clics (5K clics)",       "desbloqueado": false },
	"q_100":       { "nombre": "Puñado de Queso (100)",              "desbloqueado": false },
	"q_1k":        { "nombre": "Maestro Quesero (1K)",               "desbloqueado": false },
	"q_100k":      { "nombre": "Bodega Llena (100K)",                "desbloqueado": false },
	"q_1m":        { "nombre": "Millonario del Cheddar (1M)",        "desbloqueado": false },
	"q_1b":        { "nombre": "Magnate del Gruyère (1B)",           "desbloqueado": false },
	"q_1t":        { "nombre": "Emperador Lácteo (1T)",              "desbloqueado": false },
	"ed_cursor":   { "nombre": "Mano Ayudante (1 Cursor)",           "desbloqueado": false },
	"ed_rallador": { "nombre": "Rallando Fino (1 Rallador)",         "desbloqueado": false },
	"ed_raton":    { "nombre": "Contratación Roedora (1 Ratón)",     "desbloqueado": false },
	"ed_vaca":     { "nombre": "Granja en Marcha (1 Vaca)",          "desbloqueado": false },
	"ed_granja":   { "nombre": "Terrateniente (1 Granja)",           "desbloqueado": false },
	"ed_fabrica":  { "nombre": "Revolución Industrial (1 Fábrica)",  "desbloqueado": false },
	"ed_cueva":    { "nombre": "Aroma Añejo (1 Cueva)",              "desbloqueado": false },
	"ed_banco":    { "nombre": "Reserva Federal (1 Banco)",          "desbloqueado": false },
	"ed_templo":   { "nombre": "Culto al Queso (1 Templo)",          "desbloqueado": false },
	"ed_luna":     { "nombre": "Un Pequeño Paso (1 Mina Lunar)",     "desbloqueado": false },
	"ed_portal":   { "nombre": "Señor del Multiverso (1 Portal)",    "desbloqueado": false },
	"hito_25cur":  { "nombre": "Ejército de Cursores (25 Cursores)", "desbloqueado": false },
	"frenesi":     { "nombre": "Fiebre del Cheddar (Frenesí x7)",    "desbloqueado": false },
	"prestigio":   { "nombre": "Primera Maduración (Prestigio)",     "desbloqueado": false },
	"tiempo_15m":  { "nombre": "Vicio Total (15 min jugados)",       "desbloqueado": false },
	"multicolor":  { "nombre": "¡Queso Arcoíris! (Multicolor)",       "desbloqueado": false }
}

func _process(delta: float) -> void:
	tiempo_jugado += delta
	if not logros["tiempo_15m"]["desbloqueado"] and tiempo_jugado >= 900.0:
		desbloquear("tiempo_15m")
	
	tiempo_sin_clic += delta
	if tiempo_sin_clic > 1.5 and multiplicador_combo > 1.0:
		multiplicador_combo = max(1.0, multiplicador_combo - delta * 0.8)
	
	if tiempo_frenesi_restante > 0.0:
		tiempo_frenesi_restante -= delta
		if tiempo_frenesi_restante <= 0.0:
			multiplicador_frenesi = 1.0
			notificacion_evento.emit(tr("Fin del Frenesí x7"), Color(1.0, 0.8, 0.3))
	
	temporizador_dorado -= delta
	if temporizador_dorado <= 0.0:
		temporizador_dorado = randf_range(40.0, 65.0)
		invocar_queso_dorado()

func calcular_ganancia_clic(base_clic: float) -> Dictionary:
	clics_totales += 1
	tiempo_sin_clic = 0.0
	multiplicador_combo = min(3.0, multiplicador_combo + 0.05)
	
	var es_critico: bool = randf() < prob_critico
	var mult_total: float = multiplicador_combo * multiplicador_frenesi * obtener_bono_prestigio()
	if es_critico:
		mult_total *= mult_critico
	
	var total: float = base_clic * mult_total
	quesos_historicos += total
	verificar_logros()
	
	return { "cantidad": total, "critico": es_critico, "combo": multiplicador_combo }

func calcular_produccion_segundo(base_qps: float) -> float:
	var total: float = base_qps * multiplicador_frenesi * obtener_bono_prestigio()
	quesos_historicos += total
	verificar_logros()
	return total

func obtener_bono_prestigio() -> float:
	return 1.0 + (quesos_anejos * 0.10)

func calcular_anejos_al_reiniciar() -> int:
	return int(floor(sqrt(quesos_historicos / 10000.0)))

func invocar_queso_dorado() -> void:
	var escena: Node = get_tree().current_scene
	if escena == null:
		return
	
	var btn_dorado := Button.new()
	btn_dorado.text = tr("QUESO DORADO!")
	btn_dorado.custom_minimum_size = Vector2(180, 55)
	btn_dorado.add_theme_color_override("font_color", Color(0.25, 0.12, 0.0))
	btn_dorado.add_theme_font_size_override("font_size", 20)
	btn_dorado.modulate = Color(1.0, 0.88, 0.15, 1.0)
	
	var ancho: float = get_viewport().get_visible_rect().size.x
	var alto: float = get_viewport().get_visible_rect().size.y
	btn_dorado.position = Vector2(randf_range(80.0, max(200.0, ancho - 260.0)), randf_range(120.0, max(220.0, alto - 180.0)))
	
	escena.add_child(btn_dorado)
	notificacion_evento.emit(tr("¡Apareció un Queso Dorado!"), Color(1.0, 0.9, 0.2))
	
	btn_dorado.pressed.connect(func() -> void:
		multiplicador_frenesi = 7.0
		tiempo_frenesi_restante = 15.0
		verificar_logros()
		notificacion_evento.emit(tr("¡FRENESÍ x7 ACTIVADO (15s)!"), Color(1.0, 0.5, 0.1))
		btn_dorado.queue_free()
	)
	
	var tween := btn_dorado.create_tween()
	tween.tween_interval(7.5)
	tween.tween_property(btn_dorado, "modulate:a", 0.0, 1.5)
	tween.tween_callback(btn_dorado.queue_free)

func verificar_logros() -> void:
	# Clics
	if not logros["clic_1"]["desbloqueado"] and clics_totales >= 1: desbloquear("clic_1")
	if not logros["clic_100"]["desbloqueado"] and clics_totales >= 100: desbloquear("clic_100")
	if not logros["clic_1000"]["desbloqueado"] and clics_totales >= 1000: desbloquear("clic_1000")
	if not logros["clic_5000"]["desbloqueado"] and clics_totales >= 5000: desbloquear("clic_5000")
	
	# Quesos acumulados
	if not logros["q_100"]["desbloqueado"] and quesos_historicos >= 100.0: desbloquear("q_100")
	if not logros["q_1k"]["desbloqueado"] and quesos_historicos >= 1_000.0: desbloquear("q_1k")
	if not logros["q_100k"]["desbloqueado"] and quesos_historicos >= 100_000.0: desbloquear("q_100k")
	if not logros["q_1m"]["desbloqueado"] and quesos_historicos >= 1_000_000.0: desbloquear("q_1m")
	if not logros["q_1b"]["desbloqueado"] and quesos_historicos >= 1_000_000_000.0: desbloquear("q_1b")
	if not logros["q_1t"]["desbloqueado"] and quesos_historicos >= 1_000_000_000_000.0: desbloquear("q_1t")
	
	# Eventos y Prestigio
	if not logros["frenesi"]["desbloqueado"] and multiplicador_frenesi > 1.0: desbloquear("frenesi")
	if not logros["prestigio"]["desbloqueado"] and quesos_anejos >= 1: desbloquear("prestigio")
	
	# Edificios comprados (inspeccionamos la tienda si existe en la escena)
	var escena: Node = get_tree().current_scene
	if escena != null and escena.has_node("Tienda"):
		var gens: Dictionary = escena.get_node("Tienda").generadores
		if not logros["ed_cursor"]["desbloqueado"] and gens["cursor"]["cantidad"] >= 1: desbloquear("ed_cursor")
		if not logros["ed_rallador"]["desbloqueado"] and gens["rallador"]["cantidad"] >= 1: desbloquear("ed_rallador")
		if not logros["ed_raton"]["desbloqueado"] and gens["raton"]["cantidad"] >= 1: desbloquear("ed_raton")
		if not logros["ed_vaca"]["desbloqueado"] and gens["vaca"]["cantidad"] >= 1: desbloquear("ed_vaca")
		if not logros["ed_granja"]["desbloqueado"] and gens["granja"]["cantidad"] >= 1: desbloquear("ed_granja")
		if not logros["ed_fabrica"]["desbloqueado"] and gens["fabrica"]["cantidad"] >= 1: desbloquear("ed_fabrica")
		if not logros["ed_cueva"]["desbloqueado"] and gens["cueva"]["cantidad"] >= 1: desbloquear("ed_cueva")
		if not logros["ed_banco"]["desbloqueado"] and gens["banco"]["cantidad"] >= 1: desbloquear("ed_banco")
		if not logros["ed_templo"]["desbloqueado"] and gens["templo"]["cantidad"] >= 1: desbloquear("ed_templo")
		if not logros["ed_luna"]["desbloqueado"] and gens["luna"]["cantidad"] >= 1: desbloquear("ed_luna")
		if not logros["ed_portal"]["desbloqueado"] and gens["portal"]["cantidad"] >= 1: desbloquear("ed_portal")
		if not logros["hito_25cur"]["desbloqueado"] and gens["cursor"]["cantidad"] >= 25: desbloquear("hito_25cur")

func desbloquear(id: String) -> void:
	logros[id]["desbloqueado"] = true
	notificacion_evento.emit(tr("LOGRO DESBLOQUEADO: ") + tr(logros[id]["nombre"]), Color(0.3, 1.0, 0.5))

static func formatear_numero(valor: float) -> String:
	var idioma: String = TranslationServer.get_locale()
	
	# Sistema numérico japonés (agrupa cada 4 ceros: 万, 億, 兆)
	if idioma.begins_with("ja"):
		if valor < 10_000.0:
			return "%d" % int(valor)
		elif valor < 100_000_000.0:
			return "%.2f万" % (valor / 10_000.0)
		elif valor < 1_000_000_000_000.0:
			return "%.2f億" % (valor / 100_000_000.0)
		else:
			return "%.2f兆" % (valor / 1_000_000_000_000.0)
	
	# Español, Portugués y Francés (coma decimal y sufijos localizados)
	var resultado: String = ""
	if valor < 1000.0:
		return "%d" % int(valor)
	elif valor < 1_000_000.0:
		var sufijo_k: String = " Mil" if (idioma.begins_with("es") or idioma.begins_with("pt")) else " K"
		resultado = "%.2f%s" % [valor / 1000.0, sufijo_k]
	elif valor < 1_000_000_000.0:
		resultado = "%.2f M" % (valor / 1_000_000.0)
	elif valor < 1_000_000_000_000.0:
		var sufijo_b: String = " Mil M" if (idioma.begins_with("es") or idioma.begins_with("fr")) else " B"
		resultado = "%.2f%s" % [valor / 1_000_000_000.0, sufijo_b]
	else:
		resultado = "%.2f T" % (valor / 1_000_000_000_000.0)
	
	# Usar coma decimal en Español, Portugués y Francés; punto decimal en Inglés
	if idioma.begins_with("es") or idioma.begins_with("pt") or idioma.begins_with("fr"):
		resultado = resultado.replace(".", ",")
	
	return resultado

func guardar_partida(main_node: Node, tienda_node: Node) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progreso", "quesos", main_node.quesos)
	cfg.set_value("progreso", "nivel_clic", main_node.nivel_clic)
	cfg.set_value("progreso", "queso_por_segundo", main_node.queso_por_segundo)
	cfg.set_value("progreso", "quesos_anejos", quesos_anejos)
	cfg.set_value("estadisticas", "clics_totales", clics_totales)
	cfg.set_value("estadisticas", "quesos_historicos", quesos_historicos)
	cfg.set_value("estadisticas", "tiempo_jugado", tiempo_jugado)
	cfg.set_value("tienda", "coste_clic", tienda_node.coste_clic)
	cfg.set_value("tienda", "generadores", tienda_node.generadores)
	
	# Guardar estado de los 25 logros
	var logros_guardados: Dictionary = {}
	for k in logros:
		logros_guardados[k] = logros[k]["desbloqueado"]
	cfg.set_value("logros", "estado", logros_guardados)
	
	cfg.set_value("sistema", "ultima_conexion", Time.get_unix_time_from_system())
	cfg.save(RUTA_GUARDADO)

func cargar_partida(main_node: Node, tienda_node: Node) -> float:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_GUARDADO) != OK:
		return 0.0
	
	main_node.quesos = cfg.get_value("progreso", "quesos", 0.0)
	main_node.nivel_clic = cfg.get_value("progreso", "nivel_clic", 1)
	tienda_node.nivel_mejora_clic = main_node.nivel_clic
	main_node.queso_por_segundo = cfg.get_value("progreso", "queso_por_segundo", 0.0)
	quesos_anejos = cfg.get_value("progreso", "quesos_anejos", 0)
	clics_totales = cfg.get_value("estadisticas", "clics_totales", 0)
	quesos_historicos = cfg.get_value("estadisticas", "quesos_historicos", 0.0)
	tiempo_jugado = cfg.get_value("estadisticas", "tiempo_jugado", 0.0)
	tienda_node.coste_clic = cfg.get_value("tienda", "coste_clic", 100)
	
	var guardados: Dictionary = cfg.get_value("tienda", "generadores", {})
	for k in guardados:
		if tienda_node.generadores.has(k):
			tienda_node.generadores[k] = guardados[k]
	
	var logros_guardados: Dictionary = cfg.get_value("logros", "estado", {})
	for k in logros_guardados:
		if logros.has(k):
			logros[k]["desbloqueado"] = logros_guardados[k]
	
	var ahora: float = Time.get_unix_time_from_system()
	var antes: float = cfg.get_value("sistema", "ultima_conexion", ahora)
	var segundos_fuera: float = clamp(ahora - antes, 0.0, 14400.0)
	var ganado_offline: float = segundos_fuera * main_node.queso_por_segundo * 0.5
	main_node.quesos += ganado_offline
	return ganado_offline
