extends Control

var quesos: float = 0.0
var queso_por_clic: float = 1.0
var queso_por_segundo: float = 0.0

@onready var hud: VBoxContainer = $HUD_Superior
@onready var tienda: VBoxContainer = $Tienda

func _ready() -> void:
	actualizar_ui()

func _on_boton_queso_queso_clicado() -> void:
	quesos += queso_por_clic
	actualizar_ui()

func _on_tienda_compra_realizada(coste: int, extra_clic: float, extra_qps: float) -> void:
	quesos -= coste
	queso_por_clic += extra_clic
	queso_por_segundo += extra_qps
	actualizar_ui()

func _on_timer_produccion_timeout() -> void:
	quesos += queso_por_segundo
	actualizar_ui()

func actualizar_ui() -> void:
	hud.actualizar(quesos, queso_por_segundo)
	tienda.actualizar(quesos)
