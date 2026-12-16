class_name Interaction
extends RefCounted
## Escolhe com o que o jogador interage (COL-007, INV-009): o alvo precisa estar ao alcance, em
## células (distância de Chebyshev, então as oito vizinhas contam), e no mesmo nível lógico do
## jogador (VIS-003): do alto do penhasco não se alcança o que está embaixo; quem está numa rampa
## alcança os dois níveis. A ordem é monte no chão, baú, recurso: o jogador sempre consegue
## recolher o que deixou cair. Entre alvos do mesmo tipo vale o mais próximo e, no empate, o de
## menor ID (determinístico).


class Target:
	var pile_id: String = ""
	var building_id: String = ""
	var placement_id: StringName = &""

	func is_empty() -> bool:
		return pile_id.is_empty() and building_id.is_empty() and placement_id == &""


static func find_target(region: RegionDefinition, state: RegionState, items: WorldItems, base: BaseState, terrain: TerrainMap, cell: Vector2i, reach: int) -> Target:
	var target := Target.new()
	var best := INF
	for pile_id: String in items.get_pile_ids(region.id):
		var pile_cell := items.get_cell(pile_id)
		if can_reach(terrain, cell, pile_cell, reach) and Vector2(cell).distance_to(pile_cell) < best:
			best = Vector2(cell).distance_to(pile_cell)
			target.pile_id = pile_id
	if not target.pile_id.is_empty():
		return target
	if base != null:
		var ids: Array[String] = []
		for building: BuildingInstance in base.get_buildings():
			if base.is_interactable(building):
				ids.append(building.id)
		ids.sort()
		for building_id: String in ids:
			for occupied: Vector2i in base.grid.get_occupied_cells(building_id):
				var distance := _chebyshev(cell, occupied)
				if can_reach(terrain, cell, occupied, reach) and distance < best:
					best = distance
					target.building_id = building_id
		if not target.building_id.is_empty():
			return target
	var placement_ids: Array[StringName] = []
	for placement: RegionResource in region.resources:
		placement_ids.append(placement.placement_id)
	placement_ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for placement_id: StringName in placement_ids:
		var placement := region.get_resource_placement(placement_id)
		if state.is_available(placement_id) and can_reach(terrain, cell, placement.cell, reach) and Vector2(cell).distance_to(placement.cell) < best:
			best = Vector2(cell).distance_to(placement.cell)
			target.placement_id = placement_id
	return target


## Ao alcance e no mesmo nível (ou passando por uma rampa). Sem terreno, só a distância conta.
static func can_reach(terrain: TerrainMap, from: Vector2i, to: Vector2i, reach: int) -> bool:
	if _chebyshev(from, to) > reach:
		return false
	if terrain == null or not terrain.has_cell(from) or not terrain.has_cell(to):
		return terrain == null
	return terrain.is_ramp(from) or terrain.is_ramp(to) or terrain.get_level(from) == terrain.get_level(to)


static func _chebyshev(from: Vector2i, to: Vector2i) -> int:
	return maxi(absi(from.x - to.x), absi(from.y - to.y))
