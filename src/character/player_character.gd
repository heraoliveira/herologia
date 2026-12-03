class_name PlayerCharacter
extends ElevationBody
## Personagem do jogador: movimento livre em 8 direções (MOV-001 a MOV-003) e mira.

const SAVE_KEY := "player"
const SAVE_VERSION := 2
## Distância da mira pelo analógico, em pixels.
const STICK_AIM_DISTANCE := 56.0

## Ponto mirado no plano da tela (posição do mouse ou do analógico).
var aim_screen_point := Vector2.ZERO
var input_enabled: bool = true
## Região onde o jogador está (MUN-009).
var region_id: StringName = &""
## Quando verdadeiro, a mira não é atualizada pela entrada (ferramentas de captura e testes).
var aim_locked: bool = false


func _ready() -> void:
	super._ready()
	sprite.sprite_frames = SpriteSheetFrames.build(load("res://assets/prototype/character.png") as Texture2D, Vector2i(16, 28), 4, 8.0)
	sprite.play(&"idle_2")
	GameSession.register_saveable(SAVE_KEY, self)


func _exit_tree() -> void:
	GameSession.unregister_saveable(SAVE_KEY)


func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if input_enabled:
		input = InputRouter.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity = IsoMath.ground_direction_to_screen(input) * _ground_speed(input, delta) * input.length()
	move_and_slide()
	update_elevation()
	update_animation(velocity)
	_update_aim()


## Velocidade no chão: base dos dados × movimento do personagem (Agilidade, equipamento).
## Correr gasta Vigor; sem Vigor, anda (CMB-002, CMB-008).
func _ground_speed(input: Vector2, delta: float) -> float:
	var stats := GameSession.character
	var multiplier := stats.get_stat(&"move_speed") if stats != null else 1.0
	var running := input_enabled and not input.is_zero_approx() and InputRouter.is_held(&"sprint")
	if running and stats != null:
		running = stats.drain(CharacterStats.Pool.VIGOR, stats.settings.sprint_vigor_per_second * delta)
	return (movement.run_speed if running else movement.walk_speed) * multiplier


func _update_aim() -> void:
	if aim_locked:
		return
	if Settings.using_gamepad:
		var stick := InputRouter.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
		if stick.is_zero_approx():
			stick = Vector2.from_angle(facing * TAU / Direction8.COUNT)
		aim_screen_point = get_visual_center() + stick.normalized() * STICK_AIM_DISTANCE
	else:
		aim_screen_point = get_global_mouse_position()


## Formato 2 (F2): a posição vale dentro de uma região (MUN-009).
func to_save_data() -> Dictionary:
	var data := position_save_data()
	data["version"] = SAVE_VERSION
	data["region_id"] = String(region_id)
	return data


func validate_save_data(data: Dictionary) -> Error:
	if not data.get("region_id") is String or (region_id != &"" and StringName(data["region_id"]) != region_id):
		return ERR_INVALID_DATA
	return validate_position_data(data)


func load_save_data(data: Dictionary) -> Error:
	return load_position_data(data)
