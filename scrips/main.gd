extends Control

var quesos: float = 0.0
var queso_por_clic: float = 1.0
var queso_por_segundo: float = 0.0
var coste_clic: int = 15

var generadores: Dictionary = {
	"rallador": { "nombre": "Rallador", "coste": 50, "qps": 1.0, "cantidad": 0 },
	"raton": { "nombre": "Ratón becario", "coste": 250, "qps": 5.0, "cantidad": 0 },
	"vaca": { "nombre": "Vaca feliz", "coste": 1200, "qps": 25.0, "cantidad": 0 }
}

@onready var hud: VBoxContainer = $HUD_Superior
@onready var btn_queso: TextureButton = $ZonaCentral/BotonQueso
@onready var btn_clic: Button = $Tienda/BtnMejoraClic
@onready var btn_rallador: Button = $Tienda/BtnRallador
@onready var btn_raton: Button = $Tienda/BtnRaton
@onready var btn_vaca: Button = $Tienda/BtnVaca

func _ready() -> void:
	actualizar_ui()

func _on_boton_queso_pressed() -> void:
	quesos += queso_por_clic
	
	var tween: Tween = create_tween()
	tween.tween_property(btn_queso, "scale", Vector2(0.9, 0.9), 0.05)
	tween.tween_property(btn_queso, "scale", Vector2.ONE, 0.1)
	
	actualizar_ui()

func _on_btn_mejora_clic_pressed() -> void:
	if quesos >= coste_clic:
		quesos -= coste_clic
		queso_por_clic += 1.0
		coste_clic = int(coste_clic * 1.15)
		actualizar_ui()

func comprar_generador(id: String) -> void:
	var item: Dictionary = generadores[id]
	if quesos >= item["coste"]:
		quesos -= item["coste"]
		item["cantidad"] += 1
		queso_por_segundo += item["qps"]
		item["coste"] = int(item["coste"] * 1.15)
		actualizar_ui()

func _on_btn_rallador_pressed() -> void:
	comprar_generador("rallador")

func _on_btn_raton_pressed() -> void:
	comprar_generador("raton")

func _on_btn_vaca_pressed() -> void:
	comprar_generador("vaca")

func _on_timer_produccion_timeout() -> void:
	quesos += queso_por_segundo
	actualizar_ui()

func actualizar_ui() -> void:
	hud.actualizar(quesos, queso_por_segundo)
	
	btn_clic.text = "Cuchillo (+1/clic) - Coste: %d" % coste_clic
	btn_clic.disabled = quesos < coste_clic
	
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
	boton.disabled = quesos < item["coste"]
