extends Node

const SCRIPT_EXTRAS: GDScript = preload("res://scrips/sistemas_extra.gd")

const FINALES: Array[Dictionary] = [
	{ "numero": 1,  "clave": "FINAL_1",  "logro": "final_1",  "meta": 100_000.0 },
	{ "numero": 2,  "clave": "FINAL_2",  "logro": "final_2",  "meta": 10_000_000.0 },
	{ "numero": 3,  "clave": "FINAL_3",  "logro": "final_3",  "meta": 1_000_000_000.0 },
	{ "numero": 4,  "clave": "FINAL_4",  "logro": "final_4",  "meta": 100_000_000_000.0 },
	{ "numero": 5,  "clave": "FINAL_5",  "logro": "final_5",  "meta": 10_000_000_000_000.0 },
	{ "numero": 6,  "clave": "FINAL_6",  "logro": "final_6",  "meta": 1e16 },
	{ "numero": 7,  "clave": "FINAL_7",  "logro": "final_7",  "meta": 1e19 },
	{ "numero": 8,  "clave": "FINAL_8",  "logro": "final_8",  "meta": 1e22 },
	{ "numero": 9,  "clave": "FINAL_9",  "logro": "final_9",  "meta": 1e25 },
	{ "numero": 10, "clave": "FINAL_10", "logro": "final_10", "meta": 1e28 },
	{ "numero": 11, "clave": "FINAL_11", "logro": "final_11", "meta": 1e31 },
	{ "numero": 12, "clave": "FINAL_12", "logro": "final_12", "meta": 1e33 }
]

var finales_completados: int = 0
var ultimo_final_mostrado: int = 0

func _ready() -> void:
	cargar_progreso_finales()

func cargar_progreso_finales() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load("user://partida.cfg") == OK:
		finales_completados = clampi(int(cfg.get_value("finales", "completados", 0)), 0, FINALES.size())

func guardar_progreso_finales() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load("user://partida.cfg")
	cfg.set_value("finales", "completados", finales_completados)
	cfg.save("user://partida.cfg")

static func formatear_meta_loca(valor: float) -> String:
	if valor < 1e15:
		return SCRIPT_EXTRAS.formatear_numero(valor)
	elif valor < 1e18:
		return "%.1f Billi" % (valor / 1e15)
	elif valor < 1e21:
		return "%.1f Trilli" % (valor / 1e18)
	elif valor < 1e24:
		return "%.1f Cuatri" % (valor / 1e21)
	elif valor < 1e27:
		return "%.1f Quinti" % (valor / 1e24)
	elif valor < 1e30:
		return "%.1f Sexti" % (valor / 1e27)
	elif valor < 1e33:
		return "%.1f Septi" % (valor / 1e30)
	else:
		return "%.2f Decillón" % (valor / 1e33)

func obtener_objetivo_actual() -> Dictionary:
	if finales_completados >= FINALES.size():
		return {}
	return FINALES[finales_completados]
