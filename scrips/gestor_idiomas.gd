extends Node

const RUTA_CSV := "res://traducciones.csv"
const IDIOMAS: Array[Dictionary] = [
	{ "codigo": "es", "nombre": "Español" },
	{ "codigo": "en", "nombre": "English" },
	{ "codigo": "pt", "nombre": "Português" },
	{ "codigo": "fr", "nombre": "Français" },
	{ "codigo": "ja", "nombre": "日本語" }
]

var indice_actual: int = 0

func _ready() -> void:
	cargar_traducciones_csv()
	_cargar_idioma_guardado()
	get_tree().node_added.connect(_al_anadir_nodo)

func _cargar_idioma_guardado() -> void:
	var cfg := ConfigFile.new()
	var idx: int = 0
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		idx = int(cfg.get_value("ajustes", "indice_idioma", 0))
	aplicar_idioma(idx)

func cargar_traducciones_csv() -> void:
	var archivo := FileAccess.open(RUTA_CSV, FileAccess.READ)
	if archivo == null:
		return
	
	var cabeceras: PackedStringArray = archivo.get_csv_line()
	var objetos_traduccion: Dictionary = {}
	
	for i in range(1, cabeceras.size()):
		var cod: String = cabeceras[i].strip_edges()
		var tr_obj := Translation.new()
		tr_obj.locale = cod
		objetos_traduccion[i] = tr_obj
	
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() < 2 or fila[0].strip_edges() == "":
			continue
		var clave: String = fila[0].strip_edges()
		for i in range(1, min(fila.size(), cabeceras.size())):
			objetos_traduccion[i].add_message(clave, fila[i].strip_edges())
	
	for i in objetos_traduccion:
		TranslationServer.add_translation(objetos_traduccion[i])

func aplicar_idioma(idx: int) -> void:
	indice_actual = clampi(idx, 0, IDIOMAS.size() - 1)
	var codigo: String = IDIOMAS[indice_actual]["codigo"]
	TranslationServer.set_locale(codigo)
	
	var cfg := ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")
	cfg.set_value("ajustes", "indice_idioma", indice_actual)
	cfg.save("user://partida.cfg")
	
	_traducir_arbol(get_tree().root)

func _al_anadir_nodo(nodo: Node) -> void:
	# Si aparece el selector de idioma dentro de Ajustes, lo rellenamos y conectamos
	if nodo is OptionButton and nodo.name == "OpcionIdioma":
		var opt := nodo as OptionButton
		opt.clear()
		for item in IDIOMAS:
			opt.add_item(item["nombre"])
		opt.selected = indice_actual
		if not opt.item_selected.is_connected(aplicar_idioma):
			opt.item_selected.connect(aplicar_idioma)
		return

	# Ignorar el título del juego, los contadores dinámicos y los OptionButton
	if nodo.name in ["Titulo", "ContadorQueso", "QuesosPorSegundo", "BtnLogros", "BtnPrestigio", "BtnCorteSismico", "BtnTurboLacteo", "LblObjetivo", "ProgresoLogros"] or nodo is OptionButton:
		return
	
	if nodo is Label or nodo is Button:
		var texto_actual: String = nodo.text
		if texto_actual == "CHEESE CLICKER" or texto_actual == "" or texto_actual.begins_with("+") or texto_actual.begins_with("["):
			return
		
		# Guardar la clave original en español la primera vez que vemos el nodo
		if not nodo.has_meta("clave_traduccion"):
			nodo.set_meta("clave_traduccion", texto_actual)
		
		var clave_base: String = nodo.get_meta("clave_traduccion")
		var traducido: String = tr(clave_base)
		if traducido != "":
			nodo.text = traducido

func _traducir_arbol(nodo: Node) -> void:
	if nodo == null:
		return
	_al_anadir_nodo(nodo)
	for hijo in nodo.get_children():
		_traducir_arbol(hijo)
