class_name QuestLog
extends RefCounted
## Missões do jogador (MUN-004, MUN-010, INV-006): as ativas com o progresso de cada objetivo, as
## concluídas e os itens de missão, que ficam aqui (aba própria, sem ocupar espaços, sem largar
## nem vender). Avança só por `on_event`, ligado pela sessão aos eventos do jogo; nenhum sistema
## chama as missões diretamente. Só eventos depois de a missão começar contam.

signal quest_started(quest_id: StringName)
signal progressed(quest_id: StringName)
## `overflow`: recompensas que não couberam no inventário (quem escuta põe no chão, COL-004).
signal quest_completed(quest_id: StringName, overflow: Array[ItemStack])

const SAVE_KEY := "quests"
const SAVE_VERSION := 1

var _registry: DefinitionRegistry
var _inventory: Inventory
## quest_id → progresso por objetivo (DELIVER usa os itens guardados, não o progresso).
var _active: Dictionary[StringName, Array] = {}
var _completed: Array[StringName] = []
var _quest_items: Dictionary[StringName, int] = {}
var _id_source: Callable


func _init(registry: DefinitionRegistry, inventory: Inventory, id_source: Callable = InstanceId.generate) -> void:
	_registry = registry
	_inventory = inventory
	_id_source = id_source


## Missões que começam sozinhas numa partida nova.
static func initial_save_data(registry: DefinitionRegistry) -> Dictionary:
	var active := {}
	for definition: GameDefinition in registry.get_all("quest"):
		var quest := definition as QuestDefinition
		if quest.starts_active:
			var progress: Array = []
			progress.resize(quest.objectives.size())
			progress.fill(0)
			active[String(quest.id)] = progress
	return {"version": SAVE_VERSION, "active": active, "completed": [], "quest_items": {}}


func get_definition(quest_id: StringName) -> QuestDefinition:
	return _registry.get_definition(quest_id) as QuestDefinition


func get_active() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(_active.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids


func is_completed(quest_id: StringName) -> bool:
	return quest_id in _completed


## Progresso atual do objetivo (para DELIVER, os itens de missão guardados).
func get_progress(quest_id: StringName, objective_index: int) -> int:
	var quest := get_definition(quest_id)
	var objective := quest.objectives[objective_index]
	if objective.kind == QuestObjective.Kind.DELIVER:
		return mini(quest_item_count(objective.target_id), objective.count)
	return int(_active[quest_id][objective_index]) if _active.has(quest_id) else objective.count


func quest_item_count(item_id: StringName) -> int:
	return _quest_items.get(item_id, 0)


func get_quest_items() -> Dictionary[StringName, int]:
	return _quest_items.duplicate()


func start(quest_id: StringName) -> bool:
	var quest := get_definition(quest_id)
	if quest == null or _active.has(quest_id) or quest_id in _completed:
		return false
	var progress: Array = []
	progress.resize(quest.objectives.size())
	progress.fill(0)
	_active[quest_id] = progress
	quest_started.emit(quest_id)
	_check_completion(quest_id)
	return true


## Um acontecimento do jogo (ver QuestObjective.EVENTS). Devolve se alguma missão avançou.
func on_event(event: StringName, target: StringName, amount: int = 1) -> bool:
	var advanced := false
	for quest_id: StringName in get_active():
		var quest := get_definition(quest_id)
		var progress: Array = _active[quest_id]
		var changed := false
		for index: int in quest.objectives.size():
			var objective := quest.objectives[index]
			if not objective.accepts(event, target) or int(progress[index]) >= objective.count:
				continue
			var gained := mini(amount, objective.count - int(progress[index]))
			progress[index] = int(progress[index]) + gained
			if objective.grants_quest_item != &"":
				_quest_items[objective.grants_quest_item] = quest_item_count(objective.grants_quest_item) + gained
			changed = true
		if changed:
			advanced = true
			progressed.emit(quest_id)
			_check_completion(quest_id)
	return advanced


func _check_completion(quest_id: StringName) -> void:
	var quest := get_definition(quest_id)
	for index: int in quest.objectives.size():
		if get_progress(quest_id, index) < quest.objectives[index].count:
			return
	for objective: QuestObjective in quest.objectives:
		if objective.kind == QuestObjective.Kind.DELIVER:
			_quest_items[objective.target_id] = quest_item_count(objective.target_id) - objective.count
			if _quest_items[objective.target_id] <= 0:
				_quest_items.erase(objective.target_id)
	_active.erase(quest_id)
	_completed.append(quest_id)
	var overflow: Array[ItemStack] = []
	for reward: ItemAmount in quest.rewards:
		for stack: ItemStack in ItemStack.create(_registry.get_definition(reward.item_id) as ItemDefinition, reward.count, _id_source):
			var remainder := _inventory.add(stack)
			if remainder != null:
				overflow.append(remainder)
	quest_completed.emit(quest_id, overflow)
	if quest.next_quest_id != &"":
		start(quest.next_quest_id)


func to_save_data() -> Dictionary:
	var active := {}
	for quest_id: StringName in _active:
		active[String(quest_id)] = _active[quest_id].duplicate()
	var items := {}
	for item_id: StringName in _quest_items:
		items[String(item_id)] = _quest_items[item_id]
	var completed: Array = []
	for quest_id: StringName in _completed:
		completed.append(String(quest_id))
	return {"version": SAVE_VERSION, "active": active, "completed": completed, "quest_items": items}


func validate_save_data(data: Dictionary) -> Error:
	if not data.get("active") is Dictionary or not data.get("completed") is Array or not data.get("quest_items") is Dictionary:
		return ERR_INVALID_DATA
	for quest_id: Variant in data["active"]:
		var quest := get_definition(StringName(str(quest_id)))
		var progress: Variant = data["active"][quest_id]
		if quest == null or not progress is Array or (progress as Array).size() != quest.objectives.size():
			return ERR_INVALID_DATA
		for value: Variant in progress:
			if not SaveCodec.is_integer(value) or int(value) < 0:
				return ERR_INVALID_DATA
	for quest_id: Variant in data["completed"]:
		if not quest_id is String or get_definition(StringName(quest_id)) == null:
			return ERR_INVALID_DATA
	for item_id: Variant in data["quest_items"]:
		var item := _registry.get_definition(StringName(str(item_id))) as ItemDefinition
		var count: Variant = data["quest_items"][item_id]
		if item == null or item.kind != ItemDefinition.Kind.QUEST or not SaveCodec.is_integer(count) or int(count) < 1:
			return ERR_INVALID_DATA
	return OK


func load_save_data(data: Dictionary) -> Error:
	var error := validate_save_data(data)
	if error != OK:
		return error
	_active.clear()
	_completed.clear()
	_quest_items.clear()
	for quest_id: Variant in data["active"]:
		var quest := get_definition(StringName(str(quest_id)))
		var progress: Array = []
		for index: int in quest.objectives.size():
			progress.append(mini(int(data["active"][quest_id][index]), quest.objectives[index].count))
		_active[StringName(str(quest_id))] = progress
	for quest_id: String in data["completed"]:
		_completed.append(StringName(quest_id))
	for item_id: Variant in data["quest_items"]:
		_quest_items[StringName(str(item_id))] = int(data["quest_items"][item_id])
	return OK
