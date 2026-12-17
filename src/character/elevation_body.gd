class_name ElevationBody
extends CharacterBody2D
## Base dos atores que andam no terreno com elevação (VIS-002, VIS-003).
##
## A posição do nó é o ponto de chão, usado por física e navegação.
## O nó `Visual` sobe conforme a altura do terreno; a colisão nunca sai do chão.

@export var movement_id: StringName = &"config.player_movement"

var terrain: TerrainMap
var movement: MovementSettings
## Nível lógico atual (inteiro) e altura contínua (fracionária nas rampas).
var elevation: int = 0
var height: float = 0.0
var facing: int = 2
var _frame_size := Vector2.ZERO

@onready var visual: Node2D = $Visual
@onready var sprite: AnimatedSprite2D = $Visual/Sprite


func _ready() -> void:
	add_to_group(OcclusionFader.SUBJECT_GROUP)
	# Ninguém fica preso dentro de uma estrutura: a construção recusa a célula do ator (P-33).
	var actor_key := "actor:%d" % get_instance_id()
	GameSession.register_actor(actor_key, func() -> Vector2i: return IsoMath.screen_to_cell(position))
	tree_exiting.connect(GameSession.unregister_actor.bind(actor_key))
	movement = GameSession.registry.get_definition(movement_id) as MovementSettings if GameSession.registry != null else null
	if movement == null:
		push_error("%s: definição '%s' ausente" % [name, movement_id])
		movement = MovementSettings.new()


## Centro do desenho no espaço global, para a oclusão.
func get_visual_center() -> Vector2:
	return sprite.global_position + sprite.offset + _frame_size * 0.5


## Usa a arte gerada do ator (ADR 0014): animações por direção, com os pés no ponto de chão.
func apply_actor_art(art_name: String) -> void:
	var art := GeneratedArt.actor(art_name)
	if art == null:
		return
	sprite.sprite_frames = art.frames
	sprite.centered = false
	sprite.offset = art.offset
	_frame_size = art.frame_size
	sprite.play(&"idle_2")


func update_elevation() -> void:
	if terrain == null:
		return
	height = terrain.height_at(position)
	elevation = terrain.level_at(position)
	visual.position = Vector2(0.0, -height * IsoMath.ELEVATION_STEP_PX)


func update_animation(screen_velocity: Vector2) -> void:
	var direction := Direction8.from_vector(screen_velocity)
	if direction >= 0:
		facing = direction
	var animation := StringName(("walk_%d" if direction >= 0 else "idle_%d") % facing)
	if sprite.animation != animation:
		sprite.play(animation)


## Velocidade na tela que mantém `ground_speed` no chão ao longo de `screen_direction`.
static func screen_velocity_for(screen_direction: Vector2, ground_speed: float) -> Vector2:
	if screen_direction.is_zero_approx():
		return Vector2.ZERO
	var unit := screen_direction.normalized()
	return unit * ground_speed / Vector2(unit.x, unit.y * 2.0).length()


## Pisca ao levar dano (só apresentação: não muda colisão nem dano, CMB-001).
func flash_hit() -> void:
	var tween := create_tween()
	sprite.modulate = Color(1.8, 1.4, 1.4)
	tween.tween_property(sprite, ^"modulate", Color.WHITE, 0.18)


## Barrinha de Vida acima do desenho, criada na primeira vez.
func show_life(fraction: float) -> void:
	var bar := visual.get_node_or_null(^"LifeBar") as LifeBar
	if bar == null:
		bar = LifeBar.new()
		bar.name = "LifeBar"
		bar.position = sprite.offset + Vector2(_frame_size.x * 0.5, -4.0)
		visual.add_child(bar)
	bar.fraction = fraction


func position_save_data() -> Dictionary:
	return {"version": 1, "position": SaveCodec.vector2_to_data(position), "facing": facing}


func validate_position_data(data: Dictionary) -> Error:
	if not SaveCodec.is_vector2(data.get("position")) or not SaveCodec.is_integer(data.get("facing")):
		return ERR_INVALID_DATA
	var point := SaveCodec.data_to_vector2(data["position"])
	if terrain != null and not terrain.has_cell(IsoMath.screen_to_cell(point)):
		return ERR_INVALID_DATA
	return OK


func load_position_data(data: Dictionary) -> Error:
	var error := validate_position_data(data)
	if error != OK:
		return error
	position = SaveCodec.data_to_vector2(data["position"])
	facing = posmod(int(data["facing"]), Direction8.COUNT)
	velocity = Vector2.ZERO
	update_elevation()
	return OK
