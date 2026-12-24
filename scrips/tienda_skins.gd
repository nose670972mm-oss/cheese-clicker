extends Control

const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")
const RUTA_MENU: String = "res://esenas/MenuPrincipal.tscn"

const CATALOGO_COLORES: Array[Dictionary] = [
	{ "id": "col_clasico", "nombre": "Cheddar Clásico",    "precio": 0,   "color": Color(1.0, 1.0, 1.0, 1.0) },
	{ "id": "col_fresa",   "nombre": "Queso Fresa",        "precio": 15,  "color": Color(1.0, 0.55, 0.72, 1.0) },
	{ "id": "col_menta",   "nombre": "Queso Menta",        "precio": 25,  "color": Color(0.50, 1.0, 0.72, 1.0) },
	{ "id": "col_azul",    "nombre": "Roquefort Azul",     "precio": 40,  "color": Color(0.45, 0.78, 1.0, 1.0) },
	{ "id": "col_uva",     "nombre": "Queso Morado",       "precio": 60,  "color": Color(0.82, 0.52, 1.0, 1.0) },
	{ "id": "col_rubi",    "nombre": "Cheddar Picante",    "precio": 85,  "color": Color(1.0, 0.42, 0.35, 1.0) },
	{ "id": "col_blanco",  "nombre": "Mozzarella Pura",    "precio": 110, "color": Color(1.18, 1.18, 1.15, 1.0) },
	{ "id": "col_oscuro",  "nombre": "Queso Carbón Añejo", "precio": 150, "color": Color(0.45, 0.42, 0.48, 1.0) }
]

const CATALOGO_SKINS: Array[Dictionary] = [
	{ "id": "skin_0", "nombre": "Estilo Normal (Tinte)",     "precio_gemas": 0,  "tipo": 0 },
	{ "id": "skin_1", "nombre": "Queso Cósmico (Galaxia)",   "precio_gemas": 5,  "tipo": 1 },
	{ "id": "skin_2", "nombre": "Queso Magma Volcánico",     "precio_gemas": 12, "tipo": 2 },
	{ "id": "skin_3", "nombre": "Queso Arcoíris Prismático", "precio_gemas": 20, "tipo": 3 },
	{ "id": "skin_4", "nombre": "Queso Cristal Holograma",   "precio_gemas": 30, "tipo": 4 }
]

@onready var preview_queso: TextureRect = $Contenedor/Cuerpo/PanelPreview/PreviewQueso
@onready var grid_colores: GridContainer = $Contenedor/Cuerpo/ScrollItems/VBoxItems/GridColores
@onready var grid_skins: GridContainer = $Contenedor/Cuerpo/ScrollItems/VBoxItems/GridSkins
@onready var btn_volver: Button = $Contenedor/BtnVolver

var desbloqueados: Dictionary = { "col_clasico": true, "skin_0": true }
var color_equipado: Color = Color(1.0, 1.0, 1.0, 1.0)
var skin_equipada: int = 0
var monedas_act: int = 0
var gemas_act: int = 0

func _ready() -> void:
	_cargar_cosmeticos()
	_construir_tienda()
	_actualizar_preview()
	btn_volver.pressed.connect(_on_btn_volver_pressed)

func _on_btn_volver_pressed() -> void:
	get_tree().change_scene_to_file(RUTA_MENU)

func _cargar_cosmeticos() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		var val_guardados: Variant = cfg.get_value("cosmeticos", "desbloqueados", {})
		if val_guardados is Dictionary:
			var guardados: Dictionary = val_guardados as Dictionary
			for k: Variant in guardados.keys():
				desbloqueados[String(k)] = bool(guardados[k])
		var val_color: Variant = cfg.get_value("cosmeticos", "color_equipado", color_equipado)
		if val_color is Color:
			color_equipado = val_color as Color
		skin_equipada = int(cfg.get_value("cosmeticos", "skin_equipada", 0))

func _guardar_cosmeticos(monedas_nuevas: int, gemas_nuevas: int) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")
	cfg.set_value("minijuegos", "monedas_queso", monedas_nuevas)
	cfg.set_value("minijuegos", "diamantes_queso", gemas_nuevas)
	cfg.set_value("cosmeticos", "desbloqueados", desbloqueados)
	cfg.set_value("cosmeticos", "color_equipado", color_equipado)
	cfg.set_value("cosmeticos", "skin_equipada", skin_equipada)
	cfg.save("user://partida.cfg")

	var hud: Node = get_node_or_null("/root/HUDDivisas")
	if hud != null and hud.has_method("recargar_desde_disco"):
		hud.call("recargar_desde_disco")

func _actualizar_preview() -> void:
	if preview_queso.material is ShaderMaterial:
		var mat: ShaderMaterial = preview_queso.material as ShaderMaterial
		mat.set_shader_parameter("tinte_color", color_equipado)
		mat.set_shader_parameter("tipo_skin", skin_equipada)

func _on_color_pressed(id: String, precio: int, col_item: Color) -> void:
	var ya_comprado: bool = bool(desbloqueados.get(id, false))
	if not ya_comprado:
		if monedas_act < precio:
			return
		desbloqueados[id] = true
		monedas_act -= precio
	color_equipado = col_item
	skin_equipada = 0
	_guardar_cosmeticos(monedas_act, gemas_act)
	_actualizar_preview()
	_construir_tienda()

func _on_skin_pressed(id_s: String, precio_gemas: int, tipo: int) -> void:
	var ya_comprada: bool = bool(desbloqueados.get(id_s, false))
	if not ya_comprada:
		if gemas_act < precio_gemas:
			return
		desbloqueados[id_s] = true
		gemas_act -= precio_gemas
	skin_equipada = tipo
	_guardar_cosmeticos(monedas_act, gemas_act)
	_actualizar_preview()
	_construir_tienda()

func _construir_tienda() -> void:
	for h: Node in grid_colores.get_children():
		h.queue_free()
	for h: Node in grid_skins.get_children():
		h.queue_free()

	monedas_act = 0
	gemas_act = 0
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		monedas_act = int(cfg.get_value("minijuegos", "monedas_queso", 0))
		gemas_act = int(cfg.get_value("minijuegos", "diamantes_queso", 0))

	# Botones de Colores (se compran con Monedas)
	for item: Dictionary in CATALOGO_COLORES:
		var id: String = String(item["id"])
		var nombre: String = String(item["nombre"])
		var precio: int = int(item["precio"])
		var col_item: Color = item["color"] as Color
		var comprado: bool = bool(desbloqueados.get(id, false))
		var equipado: bool = comprado and (skin_equipada == 0) and color_equipado.is_equal_approx(col_item)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(260, 48)
		btn.add_theme_font_override("font", FUENTE_LILITA)
		btn.add_theme_font_size_override("font_size", 16)
		if equipado:
			btn.text = "[OK] %s (EQUIPADO)" % nombre
		elif comprado:
			btn.text = "%s (EQUIPAR)" % nombre
		else:
			btn.text = "%s - %d Monedas" % [nombre, precio]
		btn.disabled = (not comprado) and (monedas_act < precio)
		btn.pressed.connect(_on_color_pressed.bind(id, precio, col_item))
		grid_colores.add_child(btn)

	# Botones de Skins Especiales (se compran con Gemas)
	for sk: Dictionary in CATALOGO_SKINS:
		var id_s: String = String(sk["id"])
		var nombre_s: String = String(sk["nombre"])
		var precio_s: int = int(sk["precio_gemas"])
		var tipo_s: int = int(sk["tipo"])
		var comprado_s: bool = bool(desbloqueados.get(id_s, false))
		var equipado_s: bool = comprado_s and (skin_equipada == tipo_s)

		var btn_s: Button = Button.new()
		btn_s.custom_minimum_size = Vector2(260, 50)
		btn_s.add_theme_font_override("font", FUENTE_LILITA)
		btn_s.add_theme_font_size_override("font_size", 16)
		if equipado_s:
			btn_s.text = "[OK] %s (EQUIPADO)" % nombre_s
		elif comprado_s:
			btn_s.text = "%s (EQUIPAR)" % nombre_s
		else:
			btn_s.text = "%s - %d Gemas" % [nombre_s, precio_s]
		btn_s.disabled = (not comprado_s) and (gemas_act < precio_s)
		btn_s.pressed.connect(_on_skin_pressed.bind(id_s, precio_s, tipo_s))
		grid_skins.add_child(btn_s)
