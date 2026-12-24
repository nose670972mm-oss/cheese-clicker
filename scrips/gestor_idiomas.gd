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
	aplicar_idioma(0)
	get_tree().node_added.connect(_al_anadir_nodo)
	_crear_boton_flotante_idioma()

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
	indice_actual = idx % IDIOMAS.size()
	var codigo: String = IDIOMAS[indice_actual]["codigo"]
	TranslationServer.set_locale(codigo)
	_traducir_arbol(get_tree().root)

func _al_anadir_nodo(nodo: Node) -> void:
	# Ignorar el título del juego, los contadores dinámicos y las opciones del propio selector de idiomas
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

func _crear_boton_flotante_idioma() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 100
	add_child(capa)
	
	var selector := OptionButton.new()
	selector.position = Vector2(18, 18)
	selector.custom_minimum_size = Vector2(145, 38)
	for item in IDIOMAS:
		selector.add_item(item["nombre"])
	
	selector.item_selected.connect(func(index: int) -> void:
		aplicar_idioma(index)
	)
	capa.add_child(selector)
