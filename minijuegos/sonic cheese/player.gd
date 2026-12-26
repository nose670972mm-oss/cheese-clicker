extends CharacterBody2D

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var sfx_jump: AudioStreamPlayer = get_node_or_null("jump_sound") as AudioStreamPlayer
@onready var sfx_spin: AudioStreamPlayer = get_node_or_null("spin_dash_charge") as AudioStreamPlayer

@export_group("Runner Physics")
@export var gravity: float = 2200.0
@export var max_fall_speed: float = 1450.0
@export var jump_velocity: float = -860.0
@export var jump_release_multiplier: float = 0.48
@export var fast_fall_gravity_mult: float = 2.1
@export var altura_piso_y: float = 431.0

var is_rolling: bool = false
var activo: bool = true
var velocidad_actual_mundo: float = 460.0

var en_suelo: bool = true
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var salto_presionado_antes: bool = false
var abajo_presionado_antes: bool = false

func _ready() -> void:
	if anim != null:
		anim.flip_h = false
		anim.play("run")
	position.y = altura_piso_y
	en_suelo = true

func _process(delta: float) -> void:
	if not activo:
		return

	var salto_actual: bool = (
		Input.is_key_pressed(KEY_SPACE)
		or Input.is_key_pressed(KEY_W)
		or Input.is_key_pressed(KEY_UP)
		or (get_node_or_null("/root/ControlesMoviles") != null and bool(get_node("/root/ControlesMoviles").get("sonic_saltar"))) or (get_node_or_null("/root/GestorMando") != null and bool(get_node("/root/GestorMando").get("boton_principal_presionado"))) or _mando_salto_presionado()
	)
	var jump_pressed: bool = salto_actual and not salto_presionado_antes
	var jump_released: bool = not salto_actual and salto_presionado_antes
	salto_presionado_antes = salto_actual

	var holding_down: bool = (
		Input.is_key_pressed(KEY_S)
		or Input.is_key_pressed(KEY_DOWN)
		or (get_node_or_null("/root/ControlesMoviles") != null and bool(get_node("/root/ControlesMoviles").get("sonic_rodar"))) or (get_node_or_null("/root/GestorMando") != null and bool(get_node("/root/GestorMando").get("boton_secundario_presionado"))) or _mando_rodar_presionado()
	)
	var down_just_pressed: bool = holding_down and not abajo_presionado_antes
	abajo_presionado_antes = holding_down

	if en_suelo:
		coyote_timer = 0.12
	else:
		coyote_timer = maxf(coyote_timer - delta, 0.0)

	if jump_pressed:
		jump_buffer_timer = 0.14
	else:
		jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)

	# Saltar -> usar animación "jump"
	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		velocity.y = jump_velocity
		en_suelo = false
		is_rolling = true
		coyote_timer = 0.0
		jump_buffer_timer = 0.0
		if sfx_jump != null:
			sfx_jump.play()

	if not en_suelo:
		if jump_released and velocity.y < 0.0:
			velocity.y *= jump_release_multiplier
		var grav_final: float = gravity * (fast_fall_gravity_mult if holding_down else 1.0)
		velocity.y = minf(velocity.y + grav_final * delta, max_fall_speed)
		position.y += velocity.y * delta

		# Aterrizar en el suelo de queso
		if position.y >= altura_piso_y:
			position.y = altura_piso_y
			velocity.y = 0.0
			en_suelo = true
	else:
		position.y = altura_piso_y
		velocity.y = 0.0
		if down_just_pressed and not is_rolling and sfx_spin != null:
			sfx_spin.play()
		is_rolling = holding_down

	_actualizar_animacion()

func _actualizar_animacion() -> void:
	if anim == null:
		return

	# En el aire -> animación "jump" (bolita girando)
	if not en_suelo:
		if anim.animation != "jump":
			anim.play("jump")
		anim.speed_scale = 1.6
		return

	# Agachado en el suelo -> rodar
	if is_rolling:
		var anim_roll: String = "spin-dash-charge" if anim.sprite_frames.has_animation("spin-dash-charge") else "jump"
		if anim.animation != anim_roll:
			anim.play(anim_roll)
		anim.speed_scale = clampf(velocidad_actual_mundo / 420.0, 1.2, 2.4)
		return

	# Corriendo en el suelo -> siempre animación "run"
	if anim.animation != "run":
		anim.play("run")
	anim.speed_scale = clampf(velocidad_actual_mundo / 460.0, 1.0, 2.4)

func morir() -> void:
	activo = false
	if anim != null:
		anim.play("fall")
		anim.speed_scale = 1.0

func _obtener_id_mando_activo() -> int:
	var mandos := Input.get_connected_joypads()
	if mandos.is_empty():
		return -1
	var gm := get_node_or_null("/root/GestorMando")
	if gm != null:
		var uid = gm.get("ultimo_mando_activo")
		if typeof(uid) == TYPE_INT and uid >= 0 and (uid in mandos):
			return uid
	return mandos[0]
	var lista: Array[int] = Input.get_connected_joypads()
	return lista[0] if lista.size() > 0 else -1

func _mando_salto_presionado() -> bool:
	var dev: int = _obtener_id_mando_activo()
	if dev < 0:
		return false
	return Input.is_joy_button_pressed(dev, JOY_BUTTON_A) or Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT) > 0.4

func _mando_rodar_presionado() -> bool:
	var dev: int = _obtener_id_mando_activo()
	if dev < 0:
		return false
	return Input.is_joy_button_pressed(dev, JOY_BUTTON_B) or Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT) > 0.4
