class_name PlayerCharacter
extends ElevationBody
## Personagem do jogador: movimento livre em 8 direções (MOV-001 a MOV-003) e mira.

const SAVE_KEY := "player"
## Distância da mira pelo analógico, em pixels.
const STICK_AIM_DISTANCE := 56.0

## Ponto mirado no plano da tela (posição do mouse ou do analógico).
var aim_screen_point := Vector2.ZERO
var input_enabled: bool = true
## Quando verdadeiro, a mira não é atualizada pela entrada (ferramentas de captura e testes).
var aim_locked: bool = false


func _ready() -> void:
	super._ready()
	sprite.sprite_frames = SpriteSheetFrames.build(load("res://assets/prototype/character.png") as Texture2D, Vector2i(16, 28), 4, 8.0)
	sprite.play(&"idle_2")
	GameSession.register_saveable(SAVE_KEY, self)


func _exit_tree() -> void:
	GameSession.unregister_saveable(SAVE_KEY)


func _physics_process(_delta: float) -> void:
	var input := Vector2.ZERO
	if input_enabled:
		input = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var speed := movement.run_speed if Input.is_action_pressed(&"sprint") else movement.walk_speed
	velocity = IsoMath.ground_direction_to_screen(input) * speed * input.length()
	move_and_slide()
	update_elevation()
	update_animation(velocity)
	_update_aim()


func _update_aim() -> void:
	if aim_locked:
		return
	if Settings.using_gamepad:
		var stick := Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
		if stick.is_zero_approx():
			stick = Vector2.from_angle(facing * TAU / Direction8.COUNT)
		aim_screen_point = get_visual_center() + stick.normalized() * STICK_AIM_DISTANCE
	else:
		aim_screen_point = get_global_mouse_position()


func to_save_data() -> Dictionary:
	return position_save_data()


func validate_save_data(data: Dictionary) -> Error:
	return validate_position_data(data)


func load_save_data(data: Dictionary) -> Error:
	return load_position_data(data)
