extends Control

const SCRIPT_FLOTANTE = preload("res://scrips/texto_flotante.gd")
const SCRIPT_EXTRAS = preload("res://scrips/sistemas_extra.gd")

@export var fuente_numeros: Font

var quesos: float = 0.0
var nivel_clic: int = 1
var queso_por_segundo: float = 0.0
var ticks_autoguardado: int = 0
var flotantes_activos: int = 0

@onready var hud: VBoxContainer = $HUD_Superior
@onready var tienda: VBoxContainer = $Tienda
@onready var btn_queso: TextureButton = $ZonaCentral/BotonQueso
@onready var fondo: ColorRect = $Fondo

var extras: Node
var banner_aviso: Label

func _ready() -> void:
	extras = Node.new()
	extras.set_script(SCRIPT_EXTRAS)
	add_child(extras)
	extras.notificacion_evento.connect(_mostrar_banner)
	
	tienda.mejora_clic_comprada.connect(_on_tienda_mejora_clic_comprada)
	
	banner_aviso = Label.new()
	banner_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_aviso.anchors_preset = PRESET_TOP_WIDE
	banner_aviso.offset_top = 145.0
	banner_aviso.add_theme_font_size_override("font_size", 24)
	banner_aviso.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.0))
	banner_aviso.add_theme_constant_override("outline_size", 5)
	banner_aviso.modulate.a = 0.0
	add_child(banner_aviso)
	
	var offline: float = extras.cargar_partida(self, tienda)
	nivel_clic = tienda.nivel_mejora_clic
	if offline >= 1.0:
		_mostrar_banner(tr("BIENVENIDA_OFFLINE") % SCRIPT_EXTRAS.formatear_numero(offline), Color(0.4, 0.95, 1.0))
	
	var mec_avanzadas := Control.new()
	mec_avanzadas.set_script(preload("res://scrips/mecanicas_avanzadas.gd"))
	add_child(mec_avanzadas)
	
	actualizar_ui()

# Cálculo exacto estilo Cookie Clicker:
# Potencia base (2^(nivel-1)) + 1% de tus Q/s por cada nivel de Dedo Maestro
func calcular_poder_clic_actual() -> float:
	var base_duplicada: float = pow(2.0, nivel_clic - 1)
	var sinergia_qps: float = queso_por_segundo * 0.01 * (nivel_clic - 1)
	return base_duplicada + sinergia_qps

func _on_boton_queso_queso_clicado() -> void:
	var poder_clic: float = calcular_poder_clic_actual()
	var res: Dictionary = extras.calcular_ganancia_clic(poder_clic)
	var ganado: float = res["cantidad"]
	quesos += ganado
	
	mostrar_flotante(ganado, get_global_mouse_position(), false, res["critico"])
	actualizar_ui()

func _on_tienda_mejora_clic_comprada(coste: int, nuevo_nivel: int) -> void:
	quesos -= coste
	nivel_clic = nuevo_nivel
	extras.guardar_partida(self, tienda)
	actualizar_ui()

func _on_tienda_compra_realizada(coste: int, extra_qps: float) -> void:
	quesos -= coste
	queso_por_segundo += extra_qps
	extras.guardar_partida(self, tienda)
	actualizar_ui()

func _on_timer_produccion_timeout() -> void:
	if queso_por_segundo > 0.0:
		var producido: float = extras.calcular_produccion_segundo(queso_por_segundo)
		quesos += producido
		var centro_queso: Vector2 = btn_queso.global_position + (btn_queso.size / 2.0)
		mostrar_flotante(producido, centro_queso, true, false)
		actualizar_ui()
	
	ticks_autoguardado += 1
	if ticks_autoguardado >= 10:
		ticks_autoguardado = 0
		extras.guardar_partida(self, tienda)

func mostrar_flotante(cantidad: float, posicion: Vector2, es_auto: bool, es_critico: bool = false) -> void:
	# Evita saturar el árbol con cientos de Labels cuando se usa autoclicker
	if flotantes_activos >= 18 and not es_critico:
		return
	
	flotantes_activos += 1
	var etiqueta: Label = Label.new()
	etiqueta.set_script(SCRIPT_FLOTANTE)
	add_child(etiqueta)
	etiqueta.tree_exited.connect(func() -> void: flotantes_activos = max(0, flotantes_activos - 1))
	etiqueta.iniciar(cantidad, posicion, es_auto, fuente_numeros)
	
	if es_critico:
		etiqueta.text = tr("¡CRÍTICO! +") + SCRIPT_EXTRAS.formatear_numero(cantidad)
		etiqueta.scale = Vector2(1.35, 1.35)
		etiqueta.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2, 1.0))

func _mostrar_banner(texto: String, color: Color) -> void:
	banner_aviso.text = texto
	banner_aviso.add_theme_color_override("font_color", color)
	banner_aviso.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(2.5)
	tween.tween_property(banner_aviso, "modulate:a", 0.0, 0.8)

func actualizar_ui() -> void:
	var qps_real: float = queso_por_segundo * extras.multiplicador_frenesi * extras.obtener_bono_prestigio()
	hud.actualizar(quesos, qps_real)
	tienda.actualizar(quesos)
