extends Control

@onready var lbl_titulo: Label = $Panel/Margen/Lista/Titulo
@onready var lbl_graficos: Label = $Panel/Margen/Lista/FilaGraficos/LblGraficos
@onready var opcion_graficos: OptionButton = $Panel/Margen/Lista/FilaGraficos/OpcionGraficos
@onready var lbl_volumen: Label = $Panel/Margen/Lista/FilaVolumen/LblVolumen
@onready var slider_volumen: HSlider = $Panel/Margen/Lista/FilaVolumen/SliderVolumen
@onready var lbl_idioma: Label = $Panel/Margen/Lista/FilaIdioma/LblIdioma
@onready var check_pantalla: CheckButton = $Panel/Margen/Lista/CheckPantallaCompleta
@onready var btn_cerrar: Button = $Panel/Margen/Lista/BtnCerrar

func _ready() -> void:
	rellenar_opciones_graficos()
	opcion_graficos.selected = Configuracion.perfil_grafico
	slider_volumen.value = Configuracion.volumen_general
	check_pantalla.button_pressed = Configuracion.pantalla_completa
	_actualizar_textos_ajustes()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		var sel: int = opcion_graficos.selected
		rellenar_opciones_graficos()
		opcion_graficos.selected = sel
		_actualizar_textos_ajustes()

func _actualizar_textos_ajustes() -> void:
	lbl_titulo.text = tr("AJUSTES")
	lbl_graficos.text = tr("Calidad Gráfica:")
	lbl_volumen.text = "%s (%d%%)" % [tr("Volumen Audio:"), int(slider_volumen.value * 100.0)]
	lbl_idioma.text = tr("Idioma:")
	check_pantalla.text = tr("Pantalla Completa")
	btn_cerrar.text = tr("CERRAR")

func rellenar_opciones_graficos() -> void:
	opcion_graficos.clear()
	opcion_graficos.add_item(tr("Bajo (Ahorro / PC antigua)"), 0)
	opcion_graficos.add_item(tr("Medio (Equilibrado)"), 1)
	opcion_graficos.add_item(tr("Alto (Shaders 3D + Partículas)"), 2)

func _on_opcion_graficos_item_selected(index: int) -> void:
	Configuracion.perfil_grafico = index
	Configuracion.aplicar_ajustes()
	Configuracion.guardar_ajustes()

func _on_slider_volumen_value_changed(value: float) -> void:
	Configuracion.volumen_general = value
	Configuracion.aplicar_ajustes()
	Configuracion.guardar_ajustes()
	_actualizar_textos_ajustes()

func _on_check_pantalla_completa_toggled(toggled_on: bool) -> void:
	Configuracion.pantalla_completa = toggled_on
	Configuracion.aplicar_ajustes()
	Configuracion.guardar_ajustes()

func _on_btn_cerrar_pressed() -> void:
	hide()
