extends Control

const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")

@onready var lbl_felicidades: Label = $Contenedor/LblFelicidades
@onready var lbl_nombre_final: Label = $Contenedor/LblNombreFinal
@onready var lbl_siguiente_meta: Label = $Contenedor/LblSiguienteMeta
@onready var btn_continuar: Button = $Contenedor/BtnContinuar

func _ready() -> void:
	var num_final: int = GestorFinales.ultimo_final_mostrado
	var info_final: Dictionary = GestorFinales.FINALES[clampi(num_final - 1, 0, GestorFinales.FINALES.size() - 1)]
	
	lbl_felicidades.text = tr("COMPLETASTE_FINAL") % num_final
	lbl_nombre_final.text = tr(String(info_final["clave"]))
	
	var siguiente: Dictionary = GestorFinales.obtener_objetivo_actual()
	if siguiente.is_empty():
		lbl_siguiente_meta.text = tr("TODOS_FINALES")
		btn_continuar.text = tr("JUGAR")
	else:
		var meta_txt: String = "%s (%s %s)" % [
			tr(String(siguiente["clave"])),
			GestorFinales.formatear_meta_loca(float(siguiente["meta"])),
			tr("Quesos")
		]
		lbl_siguiente_meta.text = tr("CONTINUAR_OBJETIVO") % meta_txt
		btn_continuar.text = tr("JUGAR") + " ->"
	
	lbl_felicidades.resized.connect(func() -> void: lbl_felicidades.pivot_offset = lbl_felicidades.size * 0.5)
	lbl_felicidades.pivot_offset = lbl_felicidades.size * 0.5
	var tw: Tween = create_tween().set_loops()
	tw.tween_property(lbl_felicidades, "scale", Vector2(1.06, 1.06), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(lbl_felicidades, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)
	
	btn_continuar.pressed.connect(_on_btn_continuar_pressed)

func _on_btn_continuar_pressed() -> void:
	get_tree().change_scene_to_file("res://esenas/main.tscn")
