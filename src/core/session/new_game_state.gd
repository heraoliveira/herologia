class_name NewGameState
extends RefCounted
## Estado inicial dos módulos de uma partida, a partir dos dados (config.new_game e afins).
## Usado pela partida nova e pela migração de saves antigos, para os dois começarem iguais.

const CLOCK_SETTINGS_ID := &"config.world_clock"
const CHARACTER_SETTINGS_ID := &"config.character"
const INVENTORY_SETTINGS_ID := &"config.inventory"
const NEW_GAME_ID := &"config.new_game"


## Personagem com recursos cheios, inventário com os itens iniciais, equipamento vazio, nada
## no chão e a região inicial intacta. Determinístico para o mesmo `id_source` (PER-002).
static func modules(source: DefinitionRegistry, now: float, id_source: Callable) -> Dictionary:
	var new_game := source.get_definition(NEW_GAME_ID) as NewGameSettings
	var inventory_settings := source.get_definition(INVENTORY_SETTINGS_ID) as InventorySettings
	var starting := Inventory.new(source, inventory_settings)
	for grant: ItemAmount in new_game.starting_items:
		for stack: ItemStack in ItemStack.create(source.get_definition(grant.item_id) as ItemDefinition, grant.count, id_source):
			starting.add(stack)
	return {
		CharacterStats.SAVE_KEY: CharacterStats.initial_save_data(source.get_definition(CHARACTER_SETTINGS_ID) as CharacterSettings, now),
		Inventory.SAVE_KEY: starting.to_save_data(),
		Equipment.SAVE_KEY: {"version": Equipment.SAVE_VERSION, "slots": {}},
		WorldItems.SAVE_KEY: {"version": WorldItems.SAVE_VERSION, "piles": []},
		RegionState.SAVE_KEY: {"version": RegionState.SAVE_VERSION, "region_id": String(new_game.region_id), "progress": {}, "depleted": {}},
	}
