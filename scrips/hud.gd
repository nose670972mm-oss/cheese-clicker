extends VBoxContainer

@onready var lbl_queso: Label = $ContadorQueso
@onready var lbl_qps: Label = $QuesosPorSegundo

func actualizar(quesos: float, qps: float) -> void:
	lbl_queso.text = "%d Quesos" % int(quesos)
	lbl_qps.text = "%.1f Q/s" % qps
