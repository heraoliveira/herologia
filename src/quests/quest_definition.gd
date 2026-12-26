class_name QuestDefinition
extends GameDefinition
## Missão em dados (MUN-010): objetivos, recompensa e a missão seguinte da cadeia.

@export var name_key: String = ""
@export var objectives: Array[QuestObjective] = []
@export var rewards: Array[ItemAmount] = []
## Começa sozinha numa partida nova.
@export var starts_active: bool = false
## Aberta ao concluir esta (vazio: fim da cadeia).
@export var next_quest_id: StringName = &""


func get_category() -> String:
	return "quest"


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if name_key.is_empty():
		problems.append("name_key vazio (GER-006)")
	if objectives.is_empty():
		problems.append("missão sem objetivos")
	for index: int in objectives.size():
		var objective := objectives[index]
		if objective == null or objective.text_key.is_empty():
			problems.append("objectives[%d] vazio ou sem texto" % index)
		elif objective.kind in [QuestObjective.Kind.GATHER, QuestObjective.Kind.BUILD, QuestObjective.Kind.CRAFT, QuestObjective.Kind.DELIVER] and objective.target_id == &"":
			problems.append("objectives[%d] precisa de alvo" % index)
	for index: int in rewards.size():
		if rewards[index] == null or rewards[index].item_id == &"" or rewards[index].count < 1:
			problems.append("rewards[%d] vazio" % index)
	return problems


func validate_references(registry: DefinitionRegistry) -> PackedStringArray:
	const CATEGORY := {
		QuestObjective.Kind.GATHER: "item", QuestObjective.Kind.BUILD: "building", QuestObjective.Kind.CRAFT: "recipe",
		QuestObjective.Kind.DEFEAT: "species", QuestObjective.Kind.BIND: "species", QuestObjective.Kind.DELIVER: "item",
	}
	var problems := PackedStringArray()
	for index: int in objectives.size():
		var objective := objectives[index]
		if objective.target_id != &"":
			var problem := check_reference(registry, objective.target_id, CATEGORY[objective.kind], "objectives[%d].target_id" % index)
			if not problem.is_empty():
				problems.append(problem)
		if objective.grants_quest_item != &"":
			var item := registry.get_definition(objective.grants_quest_item) as ItemDefinition
			if item == null or item.kind != ItemDefinition.Kind.QUEST:
				problems.append("objectives[%d].grants_quest_item precisa ser item de missão" % index)
		if objective.kind == QuestObjective.Kind.DELIVER:
			var delivered := registry.get_definition(objective.target_id) as ItemDefinition
			if delivered != null and delivered.kind != ItemDefinition.Kind.QUEST:
				problems.append("objectives[%d]: só itens de missão são entregues (INV-006)" % index)
	for index: int in rewards.size():
		var problem := check_reference(registry, rewards[index].item_id, "item", "rewards[%d].item_id" % index)
		if not problem.is_empty():
			problems.append(problem)
	if next_quest_id != &"":
		var problem := check_reference(registry, next_quest_id, "quest", "next_quest_id")
		if not problem.is_empty():
			problems.append(problem)
	return problems
