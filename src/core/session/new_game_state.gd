class_name NewGameState
extends RefCounted
## Estado inicial dos módulos de uma partida, a partir dos dados (config.new_game e afins).
## Usado pela partida nova e pela migração de saves antigos, para os dois começarem iguais.

const CLOCK_SETTINGS_ID := &"config.world_clock"
const CHARACTER_SETTINGS_ID := &"config.character"
const INVENTORY_SETTINGS_ID := &"config.inventory"
const NEW_GAME_ID := &"config.new_game"
const CREATURE_SETTINGS_ID := &"config.creatures"
const CLOCK_ID := CLOCK_SETTINGS_ID


## Personagem com recursos cheios, inventário com os itens iniciais, equipamento vazio, nada
## no chão, a região inicial intacta, as estruturas iniciais dela já construídas, as criaturas
## iniciais na equipe, as selvagens nos seus pontos e as missões iniciais ativas.
## Determinístico para o mesmo `id_source` (PER-002).
static func modules(source: DefinitionRegistry, now: float, id_source: Callable) -> Dictionary:
	var new_game := source.get_definition(NEW_GAME_ID) as NewGameSettings
	var inventory_settings := source.get_definition(INVENTORY_SETTINGS_ID) as InventorySettings
	var starting := Inventory.new(source, inventory_settings)
	for grant: ItemAmount in new_game.starting_items:
		for stack: ItemStack in ItemStack.create(source.get_definition(grant.item_id) as ItemDefinition, grant.count, id_source):
			var remainder := starting.add(stack)
			assert(remainder == null, "itens iniciais além da capacidade (validado em NewGameSettings)")
	var region := source.get_definition(new_game.region_id) as RegionDefinition
	var buildings: Array = []
	for placed: RegionBuilding in region.buildings:
		var instance := BuildingInstance.new(id_source.call(), placed.building_id, placed.origin, placed.rotation)
		var definition := source.get_definition(placed.building_id) as BuildingDefinition
		if definition.storage_slots > 0:
			instance.storage = Inventory.new(source, inventory_settings, definition.storage_slots)
		buildings.append(instance.to_save_data())
	var creature_settings := source.get_definition(CREATURE_SETTINGS_ID) as CreatureSettings
	var roster := CreatureRoster.new(source, creature_settings)
	for species_id: StringName in new_game.starting_creatures:
		var creature_id: String = id_source.call()
		# Números individuais derivados do ID: a mesma partida começa sempre igual (PER-002).
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(creature_id)
		var creature := CreatureInstance.create(creature_id, source.get_definition(species_id) as SpeciesDefinition, creature_settings, rng)
		creature.pools.now = now
		roster.add(creature)
	var fauna := FaunaState.new(region)
	fauna.set_now(now)
	return {
		BaseState.SAVE_KEY: {"version": BaseState.SAVE_VERSION, "buildings": buildings},
		CreatureRoster.SAVE_KEY: roster.to_save_data(),
		FaunaState.SAVE_KEY: fauna.to_save_data(),
		QuestLog.SAVE_KEY: QuestLog.initial_save_data(source),
		CharacterStats.SAVE_KEY: CharacterStats.initial_save_data(source.get_definition(CHARACTER_SETTINGS_ID) as CharacterSettings, now),
		Inventory.SAVE_KEY: starting.to_save_data(),
		Equipment.SAVE_KEY: {"version": Equipment.SAVE_VERSION, "slots": {}},
		WorldItems.SAVE_KEY: {"version": WorldItems.SAVE_VERSION, "piles": []},
		RegionState.SAVE_KEY: {"version": RegionState.SAVE_VERSION, "region_id": String(new_game.region_id), "progress": {}, "depleted": {}},
	}
