class_name PlayerCharacter
extends ElevationBody
## Personagem do jogador: movimento livre em 8 direções (MOV-001 a MOV-003) e mira.

const SAVE_KEY := "player"
const ART_NAME := "player"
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
## Combate (criado pela cena do mundo); sem ele, o jogador só anda.
var combat: PlayerCombat


func _ready() -> void:
	super._ready()
	apply_actor_art(ART_NAME)
	GameSession.register_saveable(SAVE_KEY, self)
	GameSession.player_cell_source = func() -> Vector2i: return IsoMath.screen_to_cell(position)


func _exit_tree() -> void:
	GameSession.unregister_saveable(SAVE_KEY)


func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if input_enabled:
		input = InputRouter.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity = IsoMath.ground_direction_to_screen(input) * _ground_speed(input, delta) * input.length()
	if combat != null and combat.is_dodging():
		velocity = combat.dodge_velocity()
	elif combat != null and combat.is_attacking():
		velocity *= 0.35
	move_and_slide()
	update_elevation()
	update_animation(velocity)
	_update_aim()


## Velocidade no chão: base dos dados × movimento do personagem (Agilidade, equipamento).
## Correr gasta Vigor; sem Vigor, anda (CMB-002, CMB-008).
func _ground_speed(input: Vector2, delta: float) -> float:
	var stats := GameSession.character
	var multiplier := stats.get_stat(&"move_speed") if stats != null else 1.0
	# Parado contra uma parede não gasta Vigor: só corre quem se moveu no último quadro.
	var moving := not input.is_zero_approx() and (get_real_velocity().length_squared() > 1.0 or velocity.is_zero_approx())
	var running := input_enabled and moving and InputRouter.is_held(&"sprint")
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
