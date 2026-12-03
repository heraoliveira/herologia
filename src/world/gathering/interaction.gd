class_name Interaction
extends RefCounted
## Escolhe com o que o jogador interage (COL-007): o alvo precisa estar ao alcance, em células
## (distância de Chebyshev, então as oito vizinhas contam). Montes no chão têm prioridade sobre
## recursos, para o jogador sempre conseguir recolher o que deixou cair; entre alvos do mesmo
## tipo, vale o mais próximo, e no empate o de menor ID (determinístico).


class Target:
	var pile_id: String = ""
	var placement_id: StringName = &""

	func is_empty() -> bool:
		return pile_id.is_empty() and placement_id == &""


static func find_target(region: RegionDefinition, state: RegionState, items: WorldItems, cell: Vector2i, reach: int) -> Target:
	var target := Target.new()
	var best := INF
	for pile_id: String in items.get_pile_ids(region.id):
		var pile_cell := items.get_cell(pile_id)
		if _in_reach(cell, pile_cell, reach) and Vector2(cell).distance_to(pile_cell) < best:
			best = Vector2(cell).distance_to(pile_cell)
			target.pile_id = pile_id
	if not target.pile_id.is_empty():
		return target
	var ids: Array[StringName] = []
	for placement: RegionResource in region.resources:
		ids.append(placement.placement_id)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for placement_id: StringName in ids:
		var placement := region.get_resource_placement(placement_id)
		if state.is_available(placement_id) and _in_reach(cell, placement.cell, reach) and Vector2(cell).distance_to(placement.cell) < best:
			best = Vector2(cell).distance_to(placement.cell)
			target.placement_id = placement_id
	return target


static func _in_reach(from: Vector2i, to: Vector2i, reach: int) -> bool:
	return maxi(absi(from.x - to.x), absi(from.y - to.y)) <= reach
