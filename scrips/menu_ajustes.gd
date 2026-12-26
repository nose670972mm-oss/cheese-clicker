extends Control

const RUTA_MENU: String = "res://esenas/MenuPrincipal.tscn"

@onready var lbl_titulo: Label = $Panel/Margen/Lista/Titulo
@onready var lbl_graficos: Label = $Panel/Margen/Lista/FilaGraficos/LblGraficos
@onready var opcion_graficos: OptionButton = $Panel/Margen/Lista/FilaGraficos/OpcionGraficos
@onready var lbl_volumen: Label = $Panel/Margen/Lista/FilaVolumen/LblVolumen
@onready var slider_volumen: HSlider = $Panel/Margen/Lista/FilaVolumen/SliderVolumen
@onready var lbl_musica: Label = $Panel/Margen/Lista/FilaMusica/LblMusica
@onready var slider_musica: HSlider = $Panel/Margen/Lista/FilaMusica/SliderMusica
@onready var lbl_idioma: Label = $Panel/Margen/Lista/FilaIdioma/LblIdioma
@onready var check_pantalla: CheckButton = $Panel/Margen/Lista/FilaToggles/CheckPantallaCompleta
@onready var check_fps: CheckButton = $Panel/Margen/Lista/FilaToggles/CheckMostrarFPS
@onready var check_mando: CheckButton = $Panel/Margen/Lista/CheckMandoLED
@onready var btn_tutorial: Button = $Panel/Margen/Lista/FilaUtilidades/BtnVerTutorial
@onready var btn_guardar: Button = $Panel/Margen/Lista/FilaUtilidades/BtnGuardarAhora
@onready var btn_reiniciar: Button = $Panel/Margen/Lista/FilaUtilidades/BtnReiniciarPartida
@onready var lbl_feedback: Label = $Panel/Margen/Lista/LblFeedbackAjustes
@onready var btn_cerrar: Button = $Panel/Margen/Lista/BtnCerrar

var confirmar_borrado: bool = false

func _ready() -> void:
	rellenar_opciones_graficos()
	opcion_graficos.selected = clampi(Configuracion.perfil_grafico, 0, 2)
	slider_volumen.set_value_no_signal(Configuracion.volumen_general)
	check_pantalla.set_pressed_no_signal(Configuracion.pantalla_completa)
	_cargar_ajustes_extra()
	_actualizar_textos_ajustes()
	visibility_changed.connect(_on_visibility_changed)

func _on_visibility_changed() -> void:
	if visible:
		confirmar_borrado = false
		btn_reiniciar.text = tr("BORRAR PARTIDA")
		lbl_feedback.text = ""

func _cargar_ajustes_extra() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	var vol_mus: float = 1.0
	var ver_fps: bool = false
	var mando_on: bool = true
	if FileAccess.file_exists("user://partida.cfg") and cfg.load("user://partida.cfg") == OK:
		vol_mus = float(cfg.get_value("ajustes", "volumen_musica", 1.0))
		ver_fps = bool(cfg.get_value("ajustes", "mostrar_fps", false))
		mando_on = bool(cfg.get_value("ajustes", "mando_led_vibracion", true))

	slider_musica.set_value_no_signal(vol_mus)
	check_fps.set_pressed_no_signal(ver_fps)
	check_mando.set_pressed_no_signal(mando_on)
	_aplicar_volumen_musica(vol_mus)

	var pulido: Node = get_node_or_null("/root/PulidoMenus")
	if pulido != null and pulido.has_method("set_fps_visible"):
		pulido.call("set_fps_visible", ver_fps)

	var gm: Node = get_node_or_null("/root/GestorMando")
	if gm != null and gm.has_method("set_habilitado"):
		gm.call("set_habilitado", mando_on)

func _guardar_ajuste_extra(clave: String, valor: Variant) -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")
	cfg.set_value("ajustes", clave, valor)
	cfg.save("user://partida.cfg")

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		var sel: int = opcion_graficos.selected
		rellenar_opciones_graficos()
		opcion_graficos.selected = sel
		_actualizar_textos_ajustes()

func _actualizar_textos_ajustes() -> void:
	lbl_titulo.text = tr("AJUSTES")
	lbl_graficos.text = tr("Calidad Gráfica:")
	lbl_volumen.text = "%s (%d%%)" % [tr("Volumen General:"), int(slider_volumen.value * 100.0)]
	lbl_musica.text = "%s (%d%%)" % [tr("Volumen Música:"), int(slider_musica.value * 100.0)]
	lbl_idioma.text = tr("Idioma:")
	check_pantalla.text = tr("Pantalla Completa")
	check_fps.text = tr("Mostrar FPS")
	check_mando.text = tr("Vibración y Luz LED Cheese (Mando PS5/PS4)")
	btn_tutorial.text = tr("VER TUTORIAL")
	btn_guardar.text = tr("GUARDAR YA")
	if not confirmar_borrado:
		btn_reiniciar.text = tr("BORRAR PARTIDA")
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

func _on_slider_musica_value_changed(value: float) -> void:
	_aplicar_volumen_musica(value)
	_guardar_ajuste_extra("volumen_musica", value)
	_actualizar_textos_ajustes()

func _aplicar_volumen_musica(valor: float) -> void:
	var gm: Node = get_node_or_null("/root/GestorMusica")
	if gm != null and "reproductor" in gm:
		var rep_var: Variant = gm.get("reproductor")
		if rep_var is AudioStreamPlayer:
			var rep: AudioStreamPlayer = rep_var as AudioStreamPlayer
			rep.volume_db = linear_to_db(maxf(valor, 0.0001)) - 3.0

func _on_check_pantalla_completa_toggled(toggled_on: bool) -> void:
	Configuracion.pantalla_completa = toggled_on
	Configuracion.aplicar_ajustes()
	Configuracion.guardar_ajustes()

func _on_check_mostrar_fps_toggled(toggled_on: bool) -> void:
	_guardar_ajuste_extra("mostrar_fps", toggled_on)
	var pulido: Node = get_node_or_null("/root/PulidoMenus")
	if pulido != null and pulido.has_method("set_fps_visible"):
		pulido.call("set_fps_visible", toggled_on)

func _on_check_mando_led_toggled(toggled_on: bool) -> void:
	_guardar_ajuste_extra("mando_led_vibracion", toggled_on)
	var gm: Node = get_node_or_null("/root/GestorMando")
	if gm != null and gm.has_method("set_habilitado"):
		gm.call("set_habilitado", toggled_on)

func _on_btn_ver_tutorial_pressed() -> void:
	get_tree().change_scene_to_file("res://esenas/tutorial_inicio.tscn")

func _on_btn_guardar_ahora_pressed() -> void:
	var escena: Node = get_tree().current_scene
	if escena != null and "extras" in escena and "tienda" in escena:
		var extras_var: Variant = escena.get("extras")
		var tienda_var: Variant = escena.get("tienda")
		if extras_var is Object and (extras_var as Object).has_method("guardar_partida"):
			(extras_var as Object).call("guardar_partida", escena, tienda_var)
			lbl_feedback.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55, 1.0))
			lbl_feedback.text = "[OK] Partida guardada correctamente."
			return
	lbl_feedback.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
	lbl_feedback.text = "Abre una partida para guardar manualmente."

func _on_btn_reiniciar_partida_pressed() -> void:
	if not confirmar_borrado:
		confirmar_borrado = true
		btn_reiniciar.text = "¿SEGURO? PULSA OTRA VEZ"
		lbl_feedback.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35, 1.0))
		lbl_feedback.text = "[AVISO] Esto borrará tus quesos, edificios y logros."
		return

	var dir: DirAccess = DirAccess.open("user://")
	if dir != null:
		if dir.file_exists("partida.cfg"):
			var _err_p: Error = dir.remove("partida.cfg")
		if dir.file_exists("finales.cfg"):
			var _err_f: Error = dir.remove("finales.cfg")

	var gf: Node = get_node_or_null("/root/GestorFinales")
	if gf != null:
		if "finales_completados" in gf:
			gf.set("finales_completados", 0)
		if "ultimo_final_mostrado" in gf:
			gf.set("ultimo_final_mostrado", 0)

	var hud: Node = get_node_or_null("/root/HUDDivisas")
	if hud != null and hud.has_method("recargar_desde_disco"):
		hud.call("recargar_desde_disco")

	var pulido: Node = get_node_or_null("/root/PulidoMenus")
	if pulido != null and pulido.has_method("set_fps_visible"):
		pulido.call("set_fps_visible", false)

	var gm: Node = get_node_or_null("/root/GestorMando")
	if gm != null and gm.has_method("set_habilitado"):
		gm.call("set_habilitado", true)

	confirmar_borrado = false
	get_tree().change_scene_to_file(RUTA_MENU)

func _on_btn_cerrar_pressed() -> void:
	hide()
