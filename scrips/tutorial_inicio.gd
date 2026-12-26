extends Control

const RUTA_MENU: String = "res://esenas/MenuPrincipal.tscn"
const FUENTE_CHEESE: FontFile = preload("res://fonts/cheese/Cheese-Regular.otf")
const FUENTE_LILITA: FontFile = preload("res://fonts/lilita-one.regular.ttf")

const PASOS: Array[Dictionary] = [
	{
		"titulo": "PASO 1: PRODUCE QUESO",
		"texto": "Haz clic sobre la rueda gigante de queso en el centro (o pulsa X / A en tu mando) para generar quesos al instante. ¡Los golpes críticos dan x5!"
	},
	{
		"titulo": "PASO 2: AUTOMATIZA Y SUBE DE RANGO",
		"texto": "Compra Cursores, Vacas, Fábricas y Portales en la tienda derecha. Al juntar 10, 25, 50 o 100 unidades de un edificio, sube de nivel y multiplica x4 su producción."
	},
	{
		"titulo": "PASO 3: 12 FINALES Y PRESTIGIO",
		"texto": "Alcanza las metas de los 12 Finales hasta llegar al Decillón Supremo. Cuando acumules suficientes quesos, realiza una Maduración (Prestigio) para ganar bonos permanentes."
	},
	{
		"titulo": "PASO 4: MINIJUEGOS Y SKINS",
		"texto": "Entra a Minijuegos para correr con Sonic sobre pistas de queso, esquivar rocas y recoger Monedas y Gemas con las que comprar Skins animadas en la tienda."
	}
]

@onready var panel_caja: PanelContainer = $PanelTutorial
@onready var lbl_paso: Label = $PanelTutorial/Margen/VBox/LblPaso
@onready var lbl_titulo: Label = $PanelTutorial/Margen/VBox/LblTitulo
@onready var lbl_texto: Label = $PanelTutorial/Margen/VBox/LblTexto
@onready var btn_anterior: Button = $PanelTutorial/Margen/VBox/Botones/BtnAnterior
@onready var btn_siguiente: Button = $PanelTutorial/Margen/VBox/Botones/BtnSiguiente

var paso_actual: int = 0

func _ready() -> void:
	btn_anterior.pressed.connect(_on_anterior)
	btn_siguiente.pressed.connect(_on_siguiente)
	_mostrar_paso(0)

	panel_caja.modulate.a = 0.0
	panel_caja.scale = Vector2(0.7, 0.7)
	call_deferred("_animar_entrada")

func _animar_entrada() -> void:
	if not is_instance_valid(panel_caja):
		return
	if panel_caja.size.x > 0.0 and panel_caja.size.y > 0.0:
		panel_caja.pivot_offset = panel_caja.size * 0.5
	else:
		panel_caja.pivot_offset = Vector2(340.0, 195.0)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(panel_caja, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel_caja, "modulate:a", 1.0, 0.25)

func _mostrar_paso(idx: int) -> void:
	paso_actual = clampi(idx, 0, PASOS.size() - 1)
	var info: Dictionary = PASOS[paso_actual]
	lbl_paso.text = "TUTORIAL (%d / %d)" % [paso_actual + 1, PASOS.size()]
	lbl_titulo.text = tr(String(info["titulo"]))
	lbl_texto.text = tr(String(info["texto"]))

	btn_anterior.visible = (paso_actual > 0)
	btn_siguiente.text = tr("¡A JUGAR!") if paso_actual == PASOS.size() - 1 else tr("SIGUIENTE ->")
	btn_siguiente.grab_focus()

func _on_anterior() -> void:
	_mostrar_paso(paso_actual - 1)

func _on_siguiente() -> void:
	if paso_actual < PASOS.size() - 1:
		_mostrar_paso(paso_actual + 1)
	else:
		_marcar_tutorial_visto()
		get_tree().change_scene_to_file(RUTA_MENU)

func _marcar_tutorial_visto() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists("user://partida.cfg"):
		cfg.load("user://partida.cfg")
	cfg.set_value("ajustes", "tutorial_visto", true)
	cfg.save("user://partida.cfg")
