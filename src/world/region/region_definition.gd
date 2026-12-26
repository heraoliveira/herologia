class_name RegionDefinition
extends GameDefinition
## Definição estática de uma região (MUN-001, MUN-009): terreno, rampas, objetos fixos, recursos,
## estruturas iniciais e pontos de partida. O estado que muda em jogo fica em `RegionState`.

@export var name_key: String = ""
@export var size: Vector2i = Vector2i(16, 16)
## Semente da variação procedural (flores, arbustos decorativos).
@export var variation_seed: int = 0
## Chance de uma célula de grama ganhar flores.
@export_range(0.0, 1.0, 0.01) var flower_chance: float = 0.0
## Aplicadas em ordem: as de depois sobrescrevem as de antes.
@export var areas: Array[RegionArea] = []
@export var ramps: Array[RegionRamp] = []
@export var props: Array[RegionProp] = []
@export var resources: Array[RegionResource] = []
@export var buildings: Array[RegionBuilding] = []
## Criaturas selvagens (CMB-009), cada uma com seu ponto de surgimento.
@export var spawns: Array[RegionSpawn] = []
## Arbustos decorativos (sem colisão) espalhados pela semente.
@export_range(0, 500, 1) var bush_count: int = 0
@export var player_start: Vector2i = Vector2i.ZERO
@export var companion_start: Vector2i = Vector2i.ZERO


func get_category() -> String:
	return "region"


func has_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


func get_resource_placement(placement_id: StringName) -> RegionResource:
	for placement: RegionResource in resources:
		if placement.placement_id == placement_id:
			return placement
	return null


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if name_key.is_empty():
		problems.append("name_key vazio (GER-006)")
	if size.x < 1 or size.y < 1:
		problems.append("size precisa ter pelo menos 1 × 1")
	var bounds := Rect2i(Vector2i.ZERO, size)
	for index: int in areas.size():
		if areas[index] == null or not bounds.encloses(areas[index].rect):
			problems.append("areas[%d] fora da região" % index)
	for index: int in ramps.size():
		var ramp := ramps[index]
		if ramp == null or not bounds.encloses(ramp.rect) or ramp.to_level == ramp.from_level or ramp.length <= 0.0:
			problems.append("ramps[%d] inválida" % index)
	var used: Dictionary[Vector2i, String] = {}
	for index: int in props.size():
		var prop := props[index]
		if prop == null or not prop.kind in RegionProp.KINDS or not has_cell(prop.cell):
			problems.append("props[%d] inválido (tipo ou célula)" % index)
		elif used.has(prop.cell):
			problems.append("props[%d] na mesma célula que %s" % [index, used[prop.cell]])
		else:
			used[prop.cell] = "props[%d]" % index
	var ids: Dictionary[StringName, bool] = {}
	for index: int in resources.size():
		var placement := resources[index]
		if placement == null or placement.placement_id == &"" or not has_cell(placement.cell):
			problems.append("resources[%d] inválido (id ou célula)" % index)
			continue
		if ids.has(placement.placement_id):
			problems.append("resources[%d]: placement_id '%s' repetido" % [index, placement.placement_id])
		ids[placement.placement_id] = true
		if used.has(placement.cell):
			problems.append("resources[%d] na mesma célula que %s" % [index, used[placement.cell]])
		used[placement.cell] = "resources[%d]" % index
	for index: int in buildings.size():
		if buildings[index] == null or buildings[index].building_id == &"" or not has_cell(buildings[index].origin):
			problems.append("buildings[%d] inválido (estrutura ou célula)" % index)
	var spawn_ids: Dictionary[StringName, bool] = {}
	for index: int in spawns.size():
		var spawn := spawns[index]
		if spawn == null or spawn.spawn_id == &"" or spawn.species_id == &"" or not has_cell(spawn.cell):
			problems.append("spawns[%d] inválido (id, espécie ou célula)" % index)
		elif spawn_ids.has(spawn.spawn_id):
			problems.append("spawns[%d]: spawn_id '%s' repetido" % [index, spawn.spawn_id])
		else:
			spawn_ids[spawn.spawn_id] = true
	if not has_cell(player_start) or not has_cell(companion_start):
		problems.append("player_start ou companion_start fora da região")
	return problems


## Etapa 2: recursos e estruturas citados existem (GER-007).
func validate_references(registry: DefinitionRegistry) -> PackedStringArray:
	var problems := PackedStringArray()
	for index: int in resources.size():
		var problem := check_reference(registry, resources[index].resource_id, "resource", "resources[%d].resource_id" % index)
		if not problem.is_empty():
			problems.append(problem)
	for index: int in buildings.size():
		var problem := check_reference(registry, buildings[index].building_id, "building", "buildings[%d].building_id" % index)
		if not problem.is_empty():
			problems.append(problem)
	for index: int in spawns.size():
		var problem := check_reference(registry, spawns[index].species_id, "species", "spawns[%d].species_id" % index)
		if not problem.is_empty():
			problems.append(problem)
	return problems


func get_spawn(spawn_id: StringName) -> RegionSpawn:
	for spawn: RegionSpawn in spawns:
		if spawn.spawn_id == spawn_id:
			return spawn
	return null
