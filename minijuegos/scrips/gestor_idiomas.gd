extends Node

const IDIOMAS: Array[Dictionary] = [
	{ "codigo": "es", "nombre": "Español" },
	{ "codigo": "en", "nombre": "English" },
	{ "codigo": "pt", "nombre": "Português" },
	{ "codigo": "fr", "nombre": "Français" },
	{ "codigo": "ja", "nombre": "日本語" }
]

var selector_ajustes: OptionButton = null

func _ready() -> void:
	cargar_idioma_guardado()
	get_tree().tree_changed.connect(_conectar_selector_en_ajustes)
	call_deferred("_conectar_selector_en_ajustes")

func cargar_idioma_guardado() -> void:
	var cfg := ConfigFile.new()
	var codigo: String = "es"
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		codigo = str(cfg.get_value("ajustes", "idioma", "es"))
	TranslationServer.set_locale(codigo)

func guardar_idioma(codigo: String) -> void:
	TranslationServer.set_locale(codigo)
	var cfg := ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")
	cfg.set_value("ajustes", "idioma", codigo)
	cfg.save("user://partida.cfg")

func _conectar_selector_en_ajustes() -> void:
	if not is_inside_tree():
		return
	var arbol: SceneTree = get_tree()
	if arbol == null or arbol.current_scene == null:
		return
	
	var opt: OptionButton = arbol.current_scene.find_child("SelectorIdiomaAjustes", true, false) as OptionButton
	if opt != null and opt != selector_ajustes:
		selector_ajustes = opt
		selector_ajustes.clear()
		var actual: String = TranslationServer.get_locale().substr(0, 2)
		var idx_sel: int = 0
		for i in range(IDIOMAS.size()):
			selector_ajustes.add_item(IDIOMAS[i]["nombre"], i)
			if IDIOMAS[i]["codigo"] == actual:
				idx_sel = i
		selector_ajustes.selected = idx_sel
		if not selector_ajustes.item_selected.is_connected(_on_idioma_elegido):
			selector_ajustes.item_selected.connect(_on_idioma_elegido)

func _on_idioma_elegido(index: int) -> void:
	if index >= 0 and index < IDIOMAS.size():
		guardar_idioma(IDIOMAS[index]["codigo"])
