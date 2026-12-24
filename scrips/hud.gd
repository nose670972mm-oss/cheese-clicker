extends VBoxContainer

const SCRIPT_EXTRAS = preload("res://scrips/sistemas_extra.gd")

@onready var lbl_queso: Label = $ContadorQueso
@onready var lbl_qps: Label = $QuesosPorSegundo

func actualizar(quesos: float, qps: float) -> void:
	lbl_queso.text = "%s %s" % [SCRIPT_EXTRAS.formatear_numero(quesos), tr("Quesos")]
	var qps_texto: String = "%.1f" % qps if qps < 1000.0 else SCRIPT_EXTRAS.formatear_numero(qps)
	lbl_qps.text = "%s Q/s" % qps_texto
