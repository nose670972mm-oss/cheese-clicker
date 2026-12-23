extends VBoxContainer

signal compra_realizada(coste: int, extra_clic: float, extra_qps: float)

var coste_clic: int = 15

var generadores: Dictionary = {
	"rallador": { "nombre": "Rallador", "coste": 50, "qps": 1.0, "cantidad": 0 },
	"raton": { "nombre": "Ratón becario", "coste": 250, "qps": 5.0, "cantidad": 0 },
	"vaca": { "nombre": "Vaca feliz", "coste": 1200, "qps": 25.0, "cantidad": 0 }
}

@onready var btn_clic: Button = $BtnMejoraClic
@onready var btn_rallador: Button = $BtnRallador
@onready var btn_raton: Button = $BtnRaton
@onready var btn_vaca: Button = $BtnVaca

var quesos_disponibles: float = 0.0

func actualizar(quesos: float) -> void:
	quesos_disponibles = quesos
	
	btn_clic.text = "Cuchillo (+1/clic) - Coste: %d" % coste_clic
	btn_clic.disabled = quesos_disponibles < coste_clic
	
	actualizar_boton_generador(btn_rallador, "rallador")
	actualizar_boton_generador(btn_raton, "raton")
	actualizar_boton_generador(btn_vaca, "vaca")

func actualizar_boton_generador(boton: Button, id: String) -> void:
	var item: Dictionary = generadores[id]
	boton.text = "%s (%d) (+%.0f Q/s) - Coste: %d" % [
		item["nombre"],
		item["cantidad"],
		item["qps"],
		item["coste"]
	]
	boton.disabled = quesos_disponibles < item["coste"]

func _on_btn_mejora_clic_pressed() -> void:
	if quesos_disponibles >= coste_clic:
		var pagado: int = coste_clic
		coste_clic = int(coste_clic * 1.15)
		compra_realizada.emit(pagado, 1.0, 0.0)

func comprar_generador(id: String) -> void:
	var item: Dictionary = generadores[id]
	if quesos_disponibles >= item["coste"]:
		var pagado: int = item["coste"]
		item["cantidad"] += 1
		item["coste"] = int(item["coste"] * 1.15)
		compra_realizada.emit(pagado, 0.0, item["qps"])

func _on_btn_rallador_pressed() -> void:
	comprar_generador("rallador")

func _on_btn_raton_pressed() -> void:
	comprar_generador("raton")

func _on_btn_vaca_pressed() -> void:
	comprar_generador("vaca")
