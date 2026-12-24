extends Control

@onready var opcion_graficos: OptionButton = $Panel/Margen/Lista/FilaGraficos/OpcionGraficos
@onready var slider_volumen: HSlider = $Panel/Margen/Lista/FilaVolumen/SliderVolumen
@onready var check_pantalla: CheckButton = $Panel/Margen/Lista/CheckPantallaCompleta

func _ready() -> void:
	rellenar_opciones_graficos()
	opcion_graficos.selected = Configuracion.perfil_grafico
	slider_volumen.value = Configuracion.volumen_general
	check_pantalla.button_pressed = Configuracion.pantalla_completa

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		var sel: int = opcion_graficos.selected
		rellenar_opciones_graficos()
		opcion_graficos.selected = sel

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

func _on_check_pantalla_completa_toggled(toggled_on: bool) -> void:
	Configuracion.pantalla_completa = toggled_on
	Configuracion.aplicar_ajustes()
	Configuracion.guardar_ajustes()

func _on_btn_cerrar_pressed() -> void:
	hide()
