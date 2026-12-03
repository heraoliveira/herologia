class_name RegionBuilder
extends RefCounted
## Monta o terreno lógico e a disposição de uma região a partir da definição em dados (MUN-009).
## Determinístico: a mesma definição dá sempre o mesmo resultado (testado em regressão).

## Arbustos decorativos ficam longe do ponto de partida e das estruturas iniciais (células).
const BUSH_DISTANCE_FROM_START := 3.0
const BUSH_DISTANCE_FROM_BUILDINGS := 4.0
const BUSH_MAX_ATTEMPTS := 1000


## Terreno com chão, níveis, rampas e objetos fixos. Recursos entram com `apply_resources`.
static func build_terrain(region: RegionDefinition) -> TerrainMap:
	var terrain := TerrainMap.new(region.size)
	var rng := RandomNumberGenerator.new()
	rng.seed = region.variation_seed
	for cell: Vector2i in terrain.get_cells():
		if rng.randf() < region.flower_chance:
			terrain.set_ground(cell, TerrainMap.Ground.FLOWERS)
	for area: RegionArea in region.areas:
		for y: int in range(area.rect.position.y, area.rect.end.y):
			for x: int in range(area.rect.position.x, area.rect.end.x):
				if area.level >= 0:
					terrain.set_level(Vector2i(x, y), area.level)
				if area.ground >= 0:
					terrain.set_ground(Vector2i(x, y), area.ground as TerrainMap.Ground)
	for ramp: RegionRamp in region.ramps:
		var cells: Array[Vector2i] = []
		for y: int in range(ramp.rect.position.y, ramp.rect.end.y):
			for x: int in range(ramp.rect.position.x, ramp.rect.end.x):
				cells.append(Vector2i(x, y))
		terrain.add_ramp(cells, TerrainMap.Ramp.new(ramp.from_level, ramp.to_level, ramp.axis, ramp.start, ramp.length))
	for prop: RegionProp in region.props:
		terrain.set_blocked(prop.cell)
	return terrain


## Recursos bloqueiam a célula: não se constrói nem se anda por cima deles.
static func apply_resources(terrain: TerrainMap, region: RegionDefinition) -> void:
	for placement: RegionResource in region.resources:
		terrain.set_blocked(placement.cell)


## Células dos arbustos decorativos: grama livre, fora de rampas, objetos, terra e pedra.
static func bush_cells(region: RegionDefinition, terrain: TerrainMap) -> Array[Vector2i]:
	var rng := RandomNumberGenerator.new()
	rng.seed = region.variation_seed + 1
	var cells: Array[Vector2i] = []
	var attempts := 0
	while cells.size() < region.bush_count and attempts < BUSH_MAX_ATTEMPTS:
		attempts += 1
		var cell := Vector2i(rng.randi_range(0, region.size.x - 1), rng.randi_range(0, region.size.y - 1))
		if terrain.is_blocked(cell) or terrain.is_ramp(cell) or cell in cells:
			continue
		var ground := terrain.get_ground(cell)
		if ground == TerrainMap.Ground.DIRT or ground == TerrainMap.Ground.STONE:
			continue
		if cell.distance_to(region.player_start) < BUSH_DISTANCE_FROM_START or _near_building(region, cell):
			continue
		cells.append(cell)
	return cells


static func _near_building(region: RegionDefinition, cell: Vector2i) -> bool:
	for building: RegionBuilding in region.buildings:
		if cell.distance_to(building.origin) < BUSH_DISTANCE_FROM_BUILDINGS:
			return true
	return false
