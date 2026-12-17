class_name CreatureDirector
extends Node
## Põe no mundo as criaturas do estado (CRI-005, CMB-009): uma companheira por criatura da
## equipe e uma selvagem por ponto de surgimento presente. Refaz quando a equipe muda, quando uma
## selvagem sai ou volta e depois de carregar. Não decide regras: só cria e tira nós.

const COMPANION_SCENE := preload("res://src/creatures/companion_creature.tscn")
const WILD_SCENE := preload("res://src/creatures/wild_creature.tscn")

var world_root: Node2D
var terrain: TerrainMap
var leader: Node2D
var companions: Dictionary[String, CompanionCreature] = {}
var wilds: Dictionary[StringName, WildCreature] = {}


func _ready() -> void:
	GameSession.creatures.team_changed.connect(rebuild_team)
	GameSession.fauna.spawn_changed.connect(_on_spawn_changed)
	EventBus.game_loaded.connect(func(_slot: String, _backup: bool) -> void: rebuild_all())
	rebuild_all()


func rebuild_all() -> void:
	rebuild_team()
	for spawn_id: StringName in wilds.keys():
		_remove_wild(spawn_id)
	for spawn: RegionSpawn in GameSession.get_region_definition().spawns:
		_on_spawn_changed(spawn.spawn_id)


## Uma companheira por criatura da equipe; as que saíram da equipe somem.
func rebuild_team() -> void:
	var team := GameSession.creatures.get_team()
	var ids: Array[String] = []
	for creature: CreatureInstance in team:
		ids.append(creature.id)
	for creature_id: String in companions.keys():
		if not creature_id in ids or companions[creature_id].creature != GameSession.creatures.get_creature(creature_id):
			companions[creature_id].queue_free()
			companions.erase(creature_id)
	for index: int in team.size():
		var creature := team[index]
		if companions.has(creature.id):
			continue
		var node := COMPANION_SCENE.instantiate() as CompanionCreature
		node.setup(creature, terrain)
		node.leader = leader
		node.position = leader.position + Vector2(-14 - 10 * index, 8 + 4 * index)
		world_root.add_child(node)
		companions[creature.id] = node


## A primeira companheira que não está descansando (recebe os comandos do jogador).
func first_companion() -> CompanionCreature:
	for creature: CreatureInstance in GameSession.creatures.get_team():
		var node: CompanionCreature = companions.get(creature.id)
		if node != null and not creature.resting:
			return node
	return null


func _on_spawn_changed(spawn_id: StringName) -> void:
	var present := GameSession.fauna.is_present(spawn_id)
	if present and not wilds.has(spawn_id):
		var spawn := GameSession.get_region_definition().get_spawn(spawn_id)
		var node := WILD_SCENE.instantiate() as WildCreature
		node.setup(spawn, GameSession.registry.get_definition(spawn.species_id) as SpeciesDefinition, terrain)
		node.defeated.connect(_on_wild_defeated)
		world_root.add_child(node)
		wilds[spawn_id] = node
	elif not present and wilds.has(spawn_id):
		_remove_wild(spawn_id)


func _remove_wild(spawn_id: StringName) -> void:
	wilds[spawn_id].queue_free()
	wilds.erase(spawn_id)


func _on_wild_defeated(spawn_id: StringName, cell: Vector2i) -> void:
	GameSession.defeat_wild(spawn_id, cell)


## A selvagem viva mais perto de um ponto, dentro de `max_cells` e no mesmo nível (alvo do vínculo).
func nearest_wild(point: Vector2, max_cells: float) -> WildCreature:
	var best: WildCreature = null
	var best_distance := max_cells
	for spawn_id: StringName in wilds:
		var node := wilds[spawn_id]
		if node.combatant == null or node.combatant.is_defeated():
			continue
		var distance := IsoMath.screen_to_cell_continuous(point).distance_to(IsoMath.screen_to_cell_continuous(node.position))
		if distance <= best_distance and CombatGeometry.same_height(terrain, point, node.position):
			best = node
			best_distance = distance
	return best
