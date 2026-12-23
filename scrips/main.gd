extends Control

const SCRIPT_FLOTANTE = preload("res://scrips/texto_flotante.gd")

@export var fuente_numeros: Font

var quesos: float = 0.0
var queso_por_clic: float = 1.0
var queso_por_segundo: float = 0.0

@onready var hud: VBoxContainer = $HUD_Superior
@onready var tienda: VBoxContainer = $Tienda
@onready var btn_queso: TextureButton = $ZonaCentral/BotonQueso
@onready var fondo: ColorRect = $Fondo

func _ready() -> void:
	Configuracion.ajustes_cambiados.connect(_aplicar_calidad_grafica)
	_aplicar_calidad_grafica()
	actualizar_ui()

func _aplicar_calidad_grafica() -> void:
	var perfil: int = Configuracion.perfil_grafico
	# En perfil Bajo (0), desactivamos los shaders pesados; en Medio (1) y Alto (2) los activamos
	fondo.use_parent_material = (perfil == 0)
	btn_queso.use_parent_material = (perfil == 0)

func _on_boton_queso_queso_clicado() -> void:
	quesos += queso_por_clic
	mostrar_flotante(queso_por_clic, get_global_mouse_position(), false)
	actualizar_ui()

func _on_tienda_compra_realizada(coste: int, extra_clic: float, extra_qps: float) -> void:
	quesos -= coste
	queso_por_clic += extra_clic
	queso_por_segundo += extra_qps
	actualizar_ui()

func _on_timer_produccion_timeout() -> void:
	if queso_por_segundo > 0.0:
		quesos += queso_por_segundo
		var centro_queso: Vector2 = btn_queso.global_position + (btn_queso.size / 2.0)
		mostrar_flotante(queso_por_segundo, centro_queso, true)
		actualizar_ui()

func mostrar_flotante(cantidad: float, posicion: Vector2, es_auto: bool) -> void:
	var etiqueta: Label = Label.new()
	etiqueta.set_script(SCRIPT_FLOTANTE)
	add_child(etiqueta)
	etiqueta.iniciar(cantidad, posicion, es_auto, fuente_numeros)

func actualizar_ui() -> void:
	hud.actualizar(quesos, queso_por_segundo)
	tienda.actualizar(quesos)
