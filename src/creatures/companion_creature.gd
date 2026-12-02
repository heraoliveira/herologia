class_name CompanionCreature
extends ElevationBody
## Criatura companheira do protótipo: segue o jogador, vai até um ponto ordenado e espera lá,
## usando a malha de navegação (§3.4). Valida a navegação antes do sistema de trabalhadores.

enum Mode { FOLLOW, MOVE_TO, HOLD }

const SAVE_KEY := "companion"
## A partir desta distância do jogador (px) ela volta a segui-lo.
const FOLLOW_DISTANCE := 44.0
const FOLLOW_REPATH_INTERVAL := 0.5
## Esperando num ponto, ela volta a seguir se o jogador se afastar mais que isto (px).
const LEASH_DISTANCE := 220.0
## Mandada para longe, a distância de quando ela chegou vale como base: só volta se o
## jogador se afastar mais esta margem (px) além dela.
const LEASH_MARGIN := 120.0

## Se a criatura participa do save. Instâncias extras (medição de desempenho) ficam fora.
@export var saved: bool = true

var leader: Node2D
var mode: Mode = Mode.FOLLOW
var _repath_timer: float = 0.0
var _hold_leash: float = LEASH_DISTANCE

@onready var agent: NavigationAgent2D = $Agent


func _ready() -> void:
	super._ready()
	sprite.sprite_frames = SpriteSheetFrames.build(load("res://assets/prototype/creature.png") as Texture2D, Vector2i(16, 14), 4, 10.0)
	sprite.play(&"idle_2")
	if saved:
		GameSession.register_saveable(SAVE_KEY, self)


func _exit_tree() -> void:
	if saved:
		GameSession.unregister_saveable(SAVE_KEY)


## Manda a criatura até um ponto de chão; ao chegar, ela espera lá.
func command_to(ground_point: Vector2) -> void:
	mode = Mode.MOVE_TO
	agent.target_position = ground_point


## Volta a seguir o jogador.
func follow() -> void:
	mode = Mode.FOLLOW
	_repath_timer = 0.0


func _physics_process(delta: float) -> void:
	_repath_timer -= delta
	var leader_distance := position.distance_to(leader.position) if leader != null else 0.0
	if mode == Mode.HOLD and leader_distance > _hold_leash:
		follow()
	if mode == Mode.FOLLOW and leader != null and _repath_timer <= 0.0:
		_repath_timer = FOLLOW_REPATH_INTERVAL
		if leader_distance > FOLLOW_DISTANCE:
			agent.target_position = leader.position + Vector2(-12, 6)
	# get_next_path_position() atualiza a rota; só depois dá para saber se ela terminou.
	var next := agent.get_next_path_position()
	if mode == Mode.HOLD or agent.is_navigation_finished():
		if mode == Mode.MOVE_TO:
			mode = Mode.HOLD
			_hold_leash = maxf(LEASH_DISTANCE, leader_distance + LEASH_MARGIN)
		velocity = Vector2.ZERO
	else:
		var hurry := mode == Mode.MOVE_TO or leader_distance > FOLLOW_DISTANCE * 2.5
		velocity = screen_velocity_for(next - position, movement.run_speed if hurry else movement.walk_speed)
	move_and_slide()
	update_elevation()
	update_animation(velocity)


func to_save_data() -> Dictionary:
	return position_save_data()


func validate_save_data(data: Dictionary) -> Error:
	return validate_position_data(data)


func load_save_data(data: Dictionary) -> Error:
	var error := load_position_data(data)
	if error == OK:
		agent.target_position = position
		follow()
	return error
