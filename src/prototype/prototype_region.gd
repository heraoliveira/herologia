class_name PrototypeRegion
extends RefCounted
## Região de teste do protótipo técnico (F1): uma área pequena com dois níveis de elevação,
## rampa, pedras, árvores, poste de luz e estruturas iniciais (P-31, escala de protótipo).

const SIZE := Vector2i(26, 26)
const PLATEAU := Rect2i(15, 5, 7, 7)
const RAMP_CELLS: Array[Vector2i] = [Vector2i(13, 7), Vector2i(14, 7), Vector2i(13, 8), Vector2i(14, 8)]
const STONE := Rect2i(3, 15, 2, 2)
const PLAYER_START := Vector2i(10, 12)
const COMPANION_START := Vector2i(11, 13)
const TREES: Array[Vector2i] = [Vector2i(8, 4), Vector2i(3, 10), Vector2i(10, 18), Vector2i(17, 16), Vector2i(19, 3), Vector2i(20, 9), Vector2i(22, 14), Vector2i(6, 20)]
const LAMPS: Array[Vector2i] = [Vector2i(9, 9)]
## [definição, origem, rotação]
const INITIAL_BUILDINGS: Array = [
	[&"building.small_hut", Vector2i(5, 8), 0],
	[&"building.low_wall", Vector2i(12, 15), 1],
	[&"building.wooden_crate", Vector2i(17, 7), 0],
]
const SEED := 20261201


static func build_terrain() -> TerrainMap:
	var terrain := TerrainMap.new(SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for cell: Vector2i in terrain.get_cells():
		if rng.randf() < 0.12:
			terrain.set_ground(cell, TerrainMap.Ground.FLOWERS)
	for y: int in range(PLATEAU.position.y, PLATEAU.end.y):
		for x: int in range(PLATEAU.position.x, PLATEAU.end.x):
			terrain.set_level(Vector2i(x, y), 1)
	terrain.add_ramp(RAMP_CELLS, TerrainMap.Ramp.new(0, 1, Vector2i(1, 0), 12.5, 2.0))
	for x: int in range(8, 13):
		for y: int in range(7, 10):
			terrain.set_ground(Vector2i(x, y), TerrainMap.Ground.DIRT)
	for y: int in range(STONE.position.y, STONE.end.y):
		for x: int in range(STONE.position.x, STONE.end.x):
			terrain.set_ground(Vector2i(x, y), TerrainMap.Ground.STONE)
	for cell: Vector2i in TREES + LAMPS:
		terrain.set_blocked(cell)
	return terrain
