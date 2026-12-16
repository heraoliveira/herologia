class_name BuildGrid
extends RefCounted
## Grade lógica de construção: ocupação própria, independente do TileMapLayer (CON-001, CON-003).
##
## O terreno informa só se cada célula aceita construção e em que nível de elevação está.

enum PlacementError {
	NONE,
	OUT_OF_BOUNDS,
	TERRAIN_BLOCKED,
	UNEVEN_ELEVATION,
	OCCUPIED,
	## Personagem ou criatura em cima da área (CON-002, P-33).
	ACTOR_IN_THE_WAY,
	## Monte de itens no chão na área: ficaria embaixo da estrutura (CON-002, COL-006).
	ITEMS_ON_GROUND,
}

## Chaves de tradução do motivo de recusa, para a prévia mostrar ao jogador (CON-002).
const ERROR_KEYS := {
	PlacementError.NONE: "build.ok",
	PlacementError.OUT_OF_BOUNDS: "build.error.out_of_bounds",
	PlacementError.TERRAIN_BLOCKED: "build.error.terrain_blocked",
	PlacementError.UNEVEN_ELEVATION: "build.error.uneven_elevation",
	PlacementError.OCCUPIED: "build.error.occupied",
	PlacementError.ACTOR_IN_THE_WAY: "build.error.actor_in_the_way",
	PlacementError.ITEMS_ON_GROUND: "build.error.items_on_ground",
}

var _buildable: Dictionary[Vector2i, bool] = {}
var _elevation: Dictionary[Vector2i, int] = {}
var _occupant: Dictionary[Vector2i, String] = {}
var _cells_by_occupant: Dictionary[String, Array] = {}


## Área ocupada por uma estrutura: retângulo a partir de `origin`, com os lados trocados
## nas orientações 1 e 3 (rotação de 90°, PA-05, CON-004).
static func footprint_cells(origin: Vector2i, size: Vector2i, rotation: int) -> Array[Vector2i]:
	var rotated := rotated_size(size, rotation)
	var cells: Array[Vector2i] = []
	for y: int in rotated.y:
		for x: int in rotated.x:
			cells.append(origin + Vector2i(x, y))
	return cells


static func rotated_size(size: Vector2i, rotation: int) -> Vector2i:
	return Vector2i(size.y, size.x) if posmod(rotation, 2) == 1 else size


## Define uma célula do terreno. Células nunca definidas ficam fora dos limites.
func set_terrain_cell(cell: Vector2i, buildable: bool, elevation: int = 0) -> void:
	_buildable[cell] = buildable
	_elevation[cell] = elevation


func has_cell(cell: Vector2i) -> bool:
	return _buildable.has(cell)


func get_elevation(cell: Vector2i) -> int:
	return _elevation.get(cell, 0)


func is_occupied(cell: Vector2i) -> bool:
	return _occupant.has(cell)


func get_occupant(cell: Vector2i) -> String:
	return _occupant.get(cell, "")


## Confere se a área pode receber uma estrutura. Devolve o primeiro motivo de recusa (CON-002).
func check_cells(cells: Array[Vector2i]) -> PlacementError:
	if cells.is_empty():
		return PlacementError.OUT_OF_BOUNDS
	for cell: Vector2i in cells:
		if not _buildable.has(cell):
			return PlacementError.OUT_OF_BOUNDS
	for cell: Vector2i in cells:
		if not _buildable[cell]:
			return PlacementError.TERRAIN_BLOCKED
	var level := get_elevation(cells[0])
	for cell: Vector2i in cells:
		if get_elevation(cell) != level:
			return PlacementError.UNEVEN_ELEVATION
	for cell: Vector2i in cells:
		if _occupant.has(cell):
			return PlacementError.OCCUPIED
	return PlacementError.NONE


## Marca as células como ocupadas. Falha sem alterar nada se a área não for válida (GER-005).
func occupy(cells: Array[Vector2i], occupant_id: String) -> PlacementError:
	assert(not occupant_id.is_empty(), "occupant_id vazio")
	var error := check_cells(cells)
	if error != PlacementError.NONE:
		return error
	if _cells_by_occupant.has(occupant_id):
		return PlacementError.OCCUPIED
	for cell: Vector2i in cells:
		_occupant[cell] = occupant_id
	_cells_by_occupant[occupant_id] = cells.duplicate()
	return PlacementError.NONE


## Libera as células de um ocupante. Devolve `false` se ele não existir.
func release(occupant_id: String) -> bool:
	if not _cells_by_occupant.has(occupant_id):
		return false
	for cell: Vector2i in _cells_by_occupant[occupant_id]:
		_occupant.erase(cell)
	_cells_by_occupant.erase(occupant_id)
	return true


## Cópia só do terreno, sem ocupações. Usada para validar saves sem tocar o estado atual.
func duplicate_terrain() -> BuildGrid:
	var copy := BuildGrid.new()
	copy._buildable = _buildable.duplicate()
	copy._elevation = _elevation.duplicate()
	return copy


## Remove todas as ocupações, mantendo o terreno.
func clear_occupants() -> void:
	_occupant.clear()
	_cells_by_occupant.clear()


func get_occupied_cells(occupant_id: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if _cells_by_occupant.has(occupant_id):
		cells.assign(_cells_by_occupant[occupant_id])
	return cells
