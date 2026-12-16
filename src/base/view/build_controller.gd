class_name BuildController
extends Node2D
## Modo de construção do protótipo: prévia com motivo de recusa, rotação e posicionamento
## (CON-001 a CON-004), e um modo de remover estruturas. Toda regra vem de BaseState; aqui só
## entrada e apresentação. Remover aqui é imediato e não devolve nada: ainda não há materiais.
## A demolição de verdade (estados e devolução, CON-005 e CON-006) entra com a construção real.

signal mode_changed(active: bool)

const VALID_COLOR := Color(0.4, 1.0, 0.45, 0.45)
const INVALID_COLOR := Color(1.0, 0.35, 0.3, 0.5)
const REMOVE_COLOR := Color(1.0, 0.55, 0.1, 0.5)
const NOTHING_COLOR := Color(0.8, 0.8, 0.8, 0.3)
const REMOVE_TARGET_KEY := "build.remove.target"
const REMOVE_NOTHING_KEY := "build.remove.nothing"
const ACTOR_KEY := "build.error.actor_in_the_way"

var world: TechPrototype
var active: bool = false
var rotation_index: int = 0
var selected_index: int = 0
var cursor_cell := Vector2i.ZERO
## Modo remover: o clique tira a estrutura sob o cursor em vez de posicionar.
var remove_mode: bool = false
## Chave de tradução do resultado da prévia (CON-002).
var reason_key: String = BuildGrid.ERROR_KEYS[BuildGrid.PlacementError.NONE]

var _definition_ids: Array[StringName] = []
var _cells: Array[Vector2i] = []
var _valid: bool = false
var _remove_target: String = ""


func _ready() -> void:
	for definition: GameDefinition in DataRegistry.get_all("building"):
		_definition_ids.append(definition.id)
	InputRouter.action_pressed.connect(handle_action)


func get_selected_id() -> StringName:
	return _definition_ids[selected_index] if not _definition_ids.is_empty() else &""


func get_selected_name_key() -> String:
	var definition := DataRegistry.get_definition(get_selected_id()) as BuildingDefinition
	return definition.name_key if definition != null else ""


func set_active(value: bool) -> void:
	if active == value:
		return
	active = value
	remove_mode = false
	if active:
		InputRouter.contexts.push(InputActions.Context.BUILD, self)
	else:
		InputRouter.contexts.pop(self)
	queue_redraw()
	mode_changed.emit(active)


func _exit_tree() -> void:
	InputRouter.contexts.pop(self)


## Ações do contexto de construção (o roteador só entrega as do contexto ativo, ACE-008).
func handle_action(action: StringName) -> void:
	if action == &"build_toggle" and InputRouter.contexts.current() != InputActions.Context.MODAL:
		set_active(not active)
		return
	if not active:
		return
	match action:
		&"build_rotate":
			rotation_index = posmod(rotation_index + 1, 4)
		&"build_remove_mode":
			remove_mode = not remove_mode
		&"build_next":
			if not _definition_ids.is_empty():
				remove_mode = false
				selected_index = posmod(selected_index + 1, _definition_ids.size())
		&"build_confirm":
			_try_place()
		&"build_cancel":
			set_active(false)


func _process(_delta: float) -> void:
	if not active or world == null:
		return
	cursor_cell = world.pick_cell(world.player.aim_screen_point)
	_refresh_preview()
	queue_redraw()


func _refresh_preview() -> void:
	var base := GameSession.base
	if remove_mode:
		_refresh_remove_target()
		return
	_cells = base.preview_cells(get_selected_id(), cursor_cell, rotation_index)
	var error := base.check_placement(get_selected_id(), cursor_cell, rotation_index)
	reason_key = BuildGrid.ERROR_KEYS[error]
	_valid = error == BuildGrid.PlacementError.NONE
	if _valid and _actor_in_cells():
		_valid = false
		reason_key = ACTOR_KEY


func _refresh_remove_target() -> void:
	var base := GameSession.base
	_remove_target = base.grid.get_occupant(cursor_cell)
	var instance := base.get_building(_remove_target) if not _remove_target.is_empty() else null
	_valid = instance != null
	if _valid:
		_cells = base.grid.get_occupied_cells(_remove_target)
		reason_key = REMOVE_TARGET_KEY
	else:
		_remove_target = ""
		_cells = [cursor_cell]
		reason_key = REMOVE_NOTHING_KEY


func _actor_in_cells() -> bool:
	for actor: Node2D in [world.player, world.companion] as Array[Node2D]:
		if IsoMath.screen_to_cell(actor.position) in _cells:
			return true
	return false


func _try_place() -> void:
	_refresh_preview()
	if not _valid:
		return
	if remove_mode:
		GameSession.remove_building(_remove_target)
	else:
		GameSession.base.place(get_selected_id(), cursor_cell, rotation_index)


func _draw() -> void:
	if not active:
		return
	var color := VALID_COLOR if _valid else INVALID_COLOR
	if remove_mode:
		color = REMOVE_COLOR if _valid else NOTHING_COLOR
	for cell: Vector2i in _cells:
		var level := world.terrain.get_level(cell) if world.terrain.has_cell(cell) else 0
		var offset := IsoMath.cell_to_screen(cell) + IsoMath.elevation_offset(level)
		var diamond := PackedVector2Array([offset + Vector2(0, -8), offset + Vector2(16, 0), offset + Vector2(0, 8), offset + Vector2(-16, 0)])
		draw_colored_polygon(diamond, color)
		diamond.append(diamond[0])
		draw_polyline(diamond, color.darkened(0.5))
