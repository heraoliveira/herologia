extends Node
## Autoload `GameSession`: raiz de composição de uma partida (ARQUITETURA, seção 9).
##
## Cria os serviços de domínio, liga os contratos, avança o relógio e coordena o save.
## Serviços de domínio não são autoloads: pertencem à sessão e são recriados a cada partida.

signal session_started()

const QUICK_SLOT := "quick"
## Fonte dos modificadores do equipamento no personagem (PRG-010).
const EQUIPMENT_SOURCE := "equipment"
const COMBAT_SETTINGS_ID := &"config.combat"
const EXHAUSTED_SOURCE := "exhausted"

var registry: DefinitionRegistry
var clock: WorldClock
var base: BaseState
var character: CharacterStats
var inventory: Inventory
var equipment: Equipment
var world_items: WorldItems
var region: RegionState
## Terreno lógico da região atual (MUN-009): níveis, rampas e células bloqueadas. A grade da
## base e a interação o consultam; a cena só o desenha.
var terrain: TerrainMap
var creatures: CreatureRoster
var fauna: FaunaState
var combat: CombatService
var quests: QuestLog
## Callable() -> Vector2i: célula atual do jogador (a cena liga). Sem ela, o ponto de partida.
var player_cell_source: Callable
var gathering: GatheringService
var save_store := SaveStore.new()
## Células ocupadas por atores de cena (jogador, criaturas), para o posicionamento recusar a
## área com alguém em cima (CON-002, P-33). Chave → Callable() -> Vector2i.
var _actor_cells: Dictionary[String, Callable] = {}
var active: bool = false

## Chave → objeto com `to_save_data()`, `validate_save_data(data)` e `load_save_data(data)`.
var _saveables: Dictionary[String, Object] = {}


## Começa uma partida nova, descartando a anterior. Os módulos começam pelos mesmos dados
## iniciais que a migração de saves antigos usa (`NewGameState`).
func start_new_game(source_registry: DefinitionRegistry = null) -> void:
	if active:
		end_game()
	registry = source_registry if source_registry != null else _default_registry()
	var new_game := _require(NewGameState.NEW_GAME_ID) as NewGameSettings
	var region_definition := registry.get_definition(new_game.region_id) as RegionDefinition
	clock = WorldClock.new(_require(NewGameState.CLOCK_SETTINGS_ID) as ClockSettings)
	base = BaseState.new(registry)
	character = CharacterStats.new(_require(NewGameState.CHARACTER_SETTINGS_ID) as CharacterSettings)
	inventory = Inventory.new(registry, _require(NewGameState.INVENTORY_SETTINGS_ID) as InventorySettings)
	equipment = Equipment.new(registry)
	world_items = WorldItems.new(registry, inventory.settings)
	region = RegionState.new(region_definition)
	terrain = RegionBuilder.build_terrain(region_definition)
	RegionBuilder.apply_resources(terrain, region_definition)
	terrain.apply_to_grid(base.grid)
	gathering = GatheringService.new(registry, region, inventory, world_items, clock, _gather_speed)
	creatures = CreatureRoster.new(registry, _require(NewGameState.CREATURE_SETTINGS_ID) as CreatureSettings)
	fauna = FaunaState.new(region_definition, clock.settings.day_length_seconds)
	combat = CombatService.new(registry, _require(COMBAT_SETTINGS_ID) as CombatSettings, terrain, randi())
	quests = QuestLog.new(registry, inventory)
	_connect_events()
	equipment.changed.connect(_apply_equipment_modifiers)
	base.obstruction = _obstruction_at
	clock.add_consumer(region)
	clock.add_consumer(character)
	clock.add_consumer(base)
	clock.add_consumer(creatures)
	clock.add_consumer(fauna)
	_sync_now()
	var initial := NewGameState.modules(registry, clock.elapsed_seconds, InstanceId.generate)
	var targets := _domain_saveables()
	targets[BaseState.SAVE_KEY] = base
	for key: String in initial:
		if not targets.has(key):
			continue
		var error: Error = targets[key].call("load_save_data", initial[key])
		assert(error == OK, "dados iniciais inválidos em '%s'" % key)
	# Participantes de cena (jogador, criatura) continuam registrados: eles entram e saem
	# do save pelo próprio ciclo de vida. Só os serviços de domínio são trocados.
	var services := _domain_saveables()
	services[WorldClock.SAVE_KEY] = clock
	services[BaseState.SAVE_KEY] = base
	for key: String in services:
		register_saveable(key, services[key])
	save_store.migrations = SaveMigrations.build(registry)
	active = true
	session_started.emit()


func end_game() -> void:
	active = false
	_disconnect_events()
	for key: String in [WorldClock.SAVE_KEY, BaseState.SAVE_KEY, CharacterStats.SAVE_KEY, Inventory.SAVE_KEY,
			Equipment.SAVE_KEY, WorldItems.SAVE_KEY, RegionState.SAVE_KEY, CreatureRoster.SAVE_KEY,
			FaunaState.SAVE_KEY, QuestLog.SAVE_KEY]:
		unregister_saveable(key)
	clock = null
	base = null
	character = null
	inventory = null
	equipment = null
	world_items = null
	region = null
	terrain = null
	gathering = null
	creatures = null
	fauna = null
	combat = null
	quests = null


## Desfaz uma estrutura (CON-006): obra não pronta devolve tudo o que foi entregue; pronta
## devolve a parte de demolição. A devolução entra no inventário; o que não couber e o que a
## estrutura guardava caem num monte na célula dela (INV-009, COL-004). Se o chão recusar, nada
## muda. Devolve se a estrutura saiu.
func remove_building(instance_id: String) -> bool:
	var instance := base.get_building(instance_id)
	if instance == null:
		return false
	var inventory_before := inventory.to_save_data()
	var storage_before := instance.storage.to_save_data() if instance.storage != null else {}
	var to_ground := base.take_all_stored(instance_id)
	for stack: ItemStack in base.refund_for(instance_id):
		var remainder := inventory.add(stack)
		if remainder != null:
			to_ground.append(remainder)
	if not to_ground.is_empty() and world_items.drop(region.region.id, instance.origin, to_ground).is_empty():
		inventory.load_save_data(inventory_before)
		if instance.storage != null:
			instance.storage.load_save_data(storage_before)
		push_error("GameSession: o chão recusou o que %s devolveria; nada mudou" % instance_id)
		return false
	return base.remove(instance_id)


## Materiais para obras e receitas: o inventário do jogador e, depois, os baús prontos da base
## (CON-008, PRD-004), na ordem dos IDs.
func material_provider() -> MaterialProvider:
	var sources: Array[Inventory] = [inventory]
	var buildings := base.get_buildings()
	buildings.sort_custom(func(a: BuildingInstance, b: BuildingInstance) -> bool: return a.id < b.id)
	for building: BuildingInstance in buildings:
		if building.storage != null and building.is_complete():
			sources.append(building.storage)
	return MaterialProvider.new(sources)


## Registra um ator cuja célula a construção deve respeitar (o jogador, a criatura).
func register_actor(key: String, cell_of: Callable) -> void:
	_actor_cells[key] = cell_of


func unregister_actor(key: String) -> void:
	_actor_cells.erase(key)


func _obstruction_at(cell: Vector2i) -> BuildGrid.PlacementError:
	for key: String in _actor_cells:
		if _actor_cells[key].call() == cell:
			return BuildGrid.PlacementError.ACTOR_IN_THE_WAY
	if not world_items.find_pile_at(region.region.id, cell).is_empty():
		return BuildGrid.PlacementError.ITEMS_ON_GROUND
	return BuildGrid.PlacementError.NONE


func get_region_definition() -> RegionDefinition:
	return region.region if region != null else null


# --- Acontecimentos de jogo e missões (MUN-004) ----------------------------------------------

## Serviços de domínio → EventBus → missões. Nenhum serviço conhece as missões.
func _connect_events() -> void:
	gathering.gathered.connect(EventBus.gathered.emit)
	base.building_changed.connect(_on_building_changed)
	quests.quest_completed.connect(_on_quest_completed)
	for pair: Array in _event_routes():
		(pair[0] as Signal).connect(pair[1])


func _disconnect_events() -> void:
	for pair: Array in _event_routes():
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])


func _event_routes() -> Array:
	return [
		[EventBus.gathered, _quest_event.bind(&"gathered")],
		[EventBus.structure_completed, _quest_event_one.bind(&"structure_completed")],
		[EventBus.crafted, _quest_event_one.bind(&"crafted")],
		[EventBus.creature_defeated, _quest_event_one.bind(&"creature_defeated")],
		[EventBus.creature_bound, _quest_event_one.bind(&"creature_bound")],
	]


func _quest_event(target: StringName, amount: int, event: StringName) -> void:
	if quests != null:
		quests.on_event(event, target, amount)


func _quest_event_one(target: StringName, event: StringName) -> void:
	_quest_event(target, 1, event)


func _on_building_changed(instance: BuildingInstance) -> void:
	if instance.is_complete():
		EventBus.structure_completed.emit(instance.definition_id)


func _on_quest_completed(_quest_id: StringName, overflow: Array[ItemStack]) -> void:
	if not overflow.is_empty():
		world_items.drop(region.region.id, get_player_cell(), overflow)


func get_player_cell() -> Vector2i:
	return player_cell_source.call() if player_cell_source.is_valid() else region.region.player_start


func _sync_now() -> void:
	base.set_now(clock.processed_seconds)
	creatures.set_now(clock.processed_seconds)
	fauna.set_now(clock.processed_seconds)


# --- Fabricação (PRD-004) ---------------------------------------------------------------------

## Fabrica com os materiais do inventário e dos baús; o que não couber cai na célula do jogador.
func craft(recipe_id: StringName) -> Crafting.Result:
	var result := Crafting.craft(registry, recipe_id, material_provider(), inventory)
	if result.status == Crafting.Status.CRAFTED:
		if not result.overflow.is_empty():
			world_items.drop(region.region.id, get_player_cell(), result.overflow)
		EventBus.crafted.emit(recipe_id)
	return result


# --- Vínculo e derrotas (CRI-002, CRI-003, CMB-006, CMB-009) ---------------------------------

## Melhor dispositivo de vínculo do inventário (maior bônus; empate, o primeiro), ou -1.
func find_binding_device() -> int:
	var best := -1
	var best_bonus := -1.0
	for index: int in inventory.get_capacity():
		var stack := inventory.get_slot(index)
		var definition := inventory.get_definition(stack.item_id) if stack != null else null
		if definition != null and definition.kind == ItemDefinition.Kind.DEVICE and definition.bind_bonus > best_bonus:
			best = index
			best_bonus = definition.bind_bonus
	return best


## Tenta vincular a criatura selvagem do ponto `spawn_id` com `life_fraction` de Vida. Gasta o
## dispositivo em toda tentativa (CRI-003). Vinculada, entra na equipe ou vai para a base; se
## fugir, some até voltar ao ponto dela.
func try_bind(spawn_id: StringName, life_fraction: float) -> Binding.Outcome:
	var spawn := region.region.get_spawn(spawn_id)
	var device := find_binding_device()
	assert(spawn != null and device >= 0, "try_bind sem criatura ou sem dispositivo")
	var species := registry.get_definition(spawn.species_id) as SpeciesDefinition
	if not species.bindable:
		return Binding.Outcome.NOT_BINDABLE
	var bonus := inventory.get_definition(inventory.get_slot(device).item_id).bind_bonus
	inventory.take(device, 1)
	var outcome := Binding.attempt(species, life_fraction, bonus, character.get_stat(&"capture_bonus"), creatures.settings, combat.rng)
	match outcome:
		Binding.Outcome.BOUND:
			var creature := CreatureInstance.create(InstanceId.generate(), species, creatures.settings, combat.rng)
			creatures.add(creature)
			fauna.remove(spawn_id)
			EventBus.creature_bound.emit(species.id)
		Binding.Outcome.FLED:
			fauna.remove(spawn_id)
	return outcome


## Criatura selvagem derrotada: o que ela deixa cai num monte onde estava, a equipe ganha
## experiência (CRI-001) e ela volta ao ponto dela depois do tempo de surgimento.
func defeat_wild(spawn_id: StringName, cell: Vector2i) -> void:
	var spawn := region.region.get_spawn(spawn_id)
	if spawn == null or not fauna.is_present(spawn_id):
		return
	var species := registry.get_definition(spawn.species_id) as SpeciesDefinition
	var stacks: Array[ItemStack] = []
	for drop: ItemAmount in species.drops:
		stacks.append_array(ItemStack.create(registry.get_definition(drop.item_id) as ItemDefinition, drop.count))
	if not stacks.is_empty():
		world_items.drop(region.region.id, cell, stacks)
	for creature: CreatureInstance in creatures.get_team():
		if not creature.resting:
			creature.gain_experience(species.experience_reward)
	fauna.remove(spawn_id)
	EventBus.creature_defeated.emit(species.id)


## Derrota do jogador (CMB-006): mantém inventário e equipamento, perde parte da durabilidade do
## equipado, volta com tudo cheio e "Exausto" por um tempo; a equipe também descansa. Devolve a
## célula onde o jogador reaparece (último ponto de descanso, ou o começo da região).
func defeat_player() -> Vector2i:
	var settings := combat.settings
	equipment.wear_all(settings.defeat_durability_loss)
	character.pools.fill()
	character.add_effect(EXHAUSTED_SOURCE, settings.exhausted_modifiers, settings.exhausted_seconds, true)
	for creature: CreatureInstance in creatures.get_team():
		creature.resting = true
		creature.changed.emit()
	return respawn_cell()


## Célula livre ao lado do ponto de descanso pronto escolhido; sem ele, o começo da região.
func respawn_cell() -> Vector2i:
	var rest := base.get_building(base.rest_point_id)
	if rest == null or not rest.is_complete():
		return region.region.player_start
	for occupied: Vector2i in base.grid.get_occupied_cells(rest.id):
		for offset: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 1), Vector2i(-1, -1)]:
			var cell := occupied + offset
			if terrain.has_cell(cell) and base.grid.check_cells([cell] as Array[Vector2i]) == BuildGrid.PlacementError.NONE:
				return cell
	return region.region.player_start


func _domain_saveables() -> Dictionary:
	return {
		CharacterStats.SAVE_KEY: character, Inventory.SAVE_KEY: inventory, Equipment.SAVE_KEY: equipment,
		WorldItems.SAVE_KEY: world_items, RegionState.SAVE_KEY: region,
		CreatureRoster.SAVE_KEY: creatures, FaunaState.SAVE_KEY: fauna, QuestLog.SAVE_KEY: quests,
	}


func _apply_equipment_modifiers() -> void:
	character.set_source_modifiers(EQUIPMENT_SOURCE, equipment.get_modifiers())


func _gather_speed(heavy: bool) -> float:
	return character.get_stat(&"heavy_gather_speed" if heavy else &"gather_speed")


func _require(definition_id: StringName) -> GameDefinition:
	var definition := registry.get_definition(definition_id)
	if definition == null:
		# Em build de distribuição o assert some: o erro fica no log antes da falha.
		push_error("GameSession: definição obrigatória '%s' ausente ou inválida" % definition_id)
		assert(false, "definição obrigatória ausente: %s" % definition_id)
	return definition


## Registra um participante do save. Cenas (ex.: o jogador) se registram ao entrar.
func register_saveable(key: String, saveable: Object) -> void:
	assert(saveable.has_method("to_save_data") and saveable.has_method("validate_save_data") and saveable.has_method("load_save_data"),
		"saveable '%s' não implementa o contrato de save" % key)
	_saveables[key] = saveable


func unregister_saveable(key: String) -> void:
	_saveables.erase(key)


func collect_save_data() -> Dictionary:
	var modules := {}
	var keys: Array[String] = _saveables.keys()
	keys.sort()
	for key: String in keys:
		modules[key] = _saveables[key].call("to_save_data")
	return modules


## Aplica um save inteiro ou nada: tudo é validado antes de qualquer módulo mudar (PER-004).
func apply_save_data(modules: Dictionary) -> Error:
	for key: String in _saveables:
		if not modules.get(key) is Dictionary:
			return ERR_INVALID_DATA
		var error: Error = _saveables[key].call("validate_save_data", modules[key])
		if error != OK:
			return error
	if not _instance_ids_are_unique(modules):
		return ERR_INVALID_DATA
	for key: String in _saveables:
		var error: Error = _saveables[key].call("load_save_data", modules[key])
		if error != OK:
			push_error("GameSession: '%s' falhou depois de validado" % key)
			return error
	_drop_load_overflow(modules)
	_sync_now()
	if gathering != null:
		gathering.reset_cooldown()
	return OK


## Um ID de instância de item é único no jogo inteiro (GER-003): o mesmo item não pode estar no
## inventário e num baú, no equipamento ou no chão ao mesmo tempo.
func _instance_ids_are_unique(modules: Dictionary) -> bool:
	var ids: Array[String] = []
	ids.append_array(Inventory.instance_ids_in(modules.get(Inventory.SAVE_KEY, {})))
	ids.append_array(Equipment.instance_ids_in(modules.get(Equipment.SAVE_KEY, {})))
	ids.append_array(WorldItems.instance_ids_in(modules.get(WorldItems.SAVE_KEY, {})))
	ids.append_array(BaseState.instance_ids_in(modules.get(BaseState.SAVE_KEY, {})))
	var seen: Dictionary[String, bool] = {}
	for id: String in ids:
		if seen.has(id):
			return false
		seen[id] = true
	return true


## O que não coube depois de os dados mudarem (PER-006) vai para o chão: o do inventário na
## célula do jogador salvo, o dos baús na célula deles (COL-004). Nada se perde.
func _drop_load_overflow(modules: Dictionary) -> void:
	var player_cell := region.region.player_start
	var player: Variant = modules.get("player", {})
	if player is Dictionary and SaveCodec.is_vector2((player as Dictionary).get("position")):
		player_cell = IsoMath.screen_to_cell(SaveCodec.data_to_vector2((player as Dictionary)["position"]))
	var drops: Array[Dictionary] = [{"cell": player_cell, "stacks": inventory.take_load_overflow()}]
	drops.append_array(base.take_load_overflow())
	for drop: Dictionary in drops:
		var stacks: Array[ItemStack] = []
		stacks.assign(drop["stacks"])
		if not stacks.is_empty() and world_items.drop(region.region.id, drop["cell"], stacks).is_empty():
			push_error("GameSession: o chão recusou itens ajustados no carregamento em %s" % drop["cell"])


func save_game(slot: String = QUICK_SLOT) -> Error:
	if not active:
		return ERR_UNCONFIGURED
	# O save reflete o estado real: todo o tempo decorrido já foi entregue aos sistemas (R9).
	clock.catch_up()
	var error := save_store.write(slot, collect_save_data(), str(ProjectSettings.get_setting("application/config/version")))
	if error == OK:
		EventBus.game_saved.emit(slot)
	else:
		EventBus.persistence_failed.emit(slot, "save.error.write_failed")
	return error


## Carrega o save principal do espaço. Se ele estiver ausente, ilegível ou não passar na validação
## dos módulos, usa o backup mais recente que passar, e avisa (PER-004). Nada muda se nenhum servir.
func load_game(slot: String = QUICK_SLOT) -> Error:
	if not active:
		return ERR_UNCONFIGURED
	if not SaveStore.is_valid_slot(slot):
		EventBus.persistence_failed.emit(slot, "save.error.invalid_slot")
		return ERR_INVALID_PARAMETER
	var result := save_store.read(slot, apply_save_data)
	if result.error == OK:
		EventBus.game_loaded.emit(slot, result.used_backup)
	else:
		EventBus.persistence_failed.emit(slot, result.message)
	return result.error


func _process(delta: float) -> void:
	if active and clock != null and not get_tree().paused:
		clock.advance(delta)


func _default_registry() -> DefinitionRegistry:
	return DataRegistry.registry
