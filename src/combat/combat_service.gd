class_name CombatService
extends RefCounted
## Resolve golpes (CMB-001, CMB-010): quem está no arco, do outro lado e no mesmo nível leva o
## dano do calculador central. Sem dano entre aliados. Quem chega a zero de Vida é anunciado;
## a sessão decide a consequência (derrota do jogador, criatura descansando, selvagem derrotada).

signal struck(attacker_id: String, target_id: String, hit: DamageCalculator.Hit)
signal defeated(target_id: String, attacker_id: String)

var settings: CombatSettings
var terrain: TerrainMap
var rng := RandomNumberGenerator.new()
var _registry: DefinitionRegistry
var _combatants: Dictionary[String, Combatant] = {}


func _init(registry: DefinitionRegistry, combat_settings: CombatSettings, region_terrain: TerrainMap, seed_value: int = 0) -> void:
	_registry = registry
	settings = combat_settings
	terrain = region_terrain
	rng.seed = seed_value


func register(combatant: Combatant) -> void:
	_combatants[combatant.id] = combatant


## Tira o participante. Com `only`, tira só se o registrado for ele: um nó antigo que sai da
## árvore depois de carregar não remove o substituto de mesmo ID.
func unregister(combatant_id: String, only: Combatant = null) -> void:
	if only != null and _combatants.get(combatant_id) != only:
		return
	_combatants.erase(combatant_id)


func get_combatant(combatant_id: String) -> Combatant:
	return _combatants.get(combatant_id)


## Golpe de `attacker_id` com o ataque, da posição atual dele na direção `facing` (tela).
## Devolve os IDs atingidos, em ordem de ID (determinístico).
func strike(attacker_id: String, attack: AttackDefinition, facing: Vector2) -> Array[String]:
	var hits: Array[String] = []
	var attacker: Combatant = _combatants.get(attacker_id)
	if attacker == null or attacker.is_defeated():
		return hits
	var origin: Vector2 = attacker.position.call()
	var ids: Array[String] = _combatants.keys()
	ids.sort()
	for target_id: String in ids:
		var target := _combatants[target_id]
		if target.side == attacker.side or target.is_defeated() or target.untouchable.call():
			continue
		var point: Vector2 = target.position.call()
		if not CombatGeometry.in_arc(origin, facing, point, attack.reach_cells, attack.arc_degrees):
			continue
		if not CombatGeometry.same_height(terrain, origin, point):
			continue
		var hit := DamageCalculator.compute(attack, attacker.stat.call(attack.power_stat), settings, target.affinities,
			target.stat.call(&"defense"), 1.0, rng.randf())
		target.pools.take_damage(hit.amount)
		hits.append(target_id)
		struck.emit(attacker_id, target_id, hit)
		if target.is_defeated():
			defeated.emit(target_id, attacker_id)
	return hits


## Quem do lado oposto está mais perto do ponto, dentro de `max_cells` (alvo da IA e da mira).
func nearest_enemy(side: Combatant.Side, point: Vector2, max_cells: float) -> Combatant:
	var best: Combatant = null
	var best_distance := max_cells
	var ids: Array[String] = _combatants.keys()
	ids.sort()
	for combatant_id: String in ids:
		var other := _combatants[combatant_id]
		if other.side == side or other.is_defeated() or other.untouchable.call():
			continue
		var distance := IsoMath.screen_to_cell_continuous(point).distance_to(IsoMath.screen_to_cell_continuous(other.position.call()))
		if distance <= best_distance and CombatGeometry.same_height(terrain, point, other.position.call()):
			best_distance = distance
			best = other
	return best
