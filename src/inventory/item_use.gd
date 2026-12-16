class_name ItemUse
extends RefCounted
## Uso de consumíveis (INV-008): restaura recursos do personagem e aplica o efeito temporário
## do item. A interface só pede o uso e mostra o resultado; a regra fica aqui.

enum Status { USED, EMPTY_SLOT, NOT_CONSUMABLE, NO_EFFECT }

## Chaves de tradução de cada resultado (GER-006).
const MESSAGE_KEYS := {
	Status.USED: "use.done",
	Status.EMPTY_SLOT: "use.error.empty",
	Status.NOT_CONSUMABLE: "use.error.not_consumable",
	Status.NO_EFFECT: "use.error.no_effect",
}
## Prefixo da fonte do efeito no personagem: um efeito do mesmo item é renovado, não somado.
const EFFECT_SOURCE_PREFIX := "item:"


## Usa uma unidade do item do espaço `index`. Se ele não teria nenhum efeito agora (recursos
## cheios e sem efeito temporário), nada é gasto.
static func use(inventory: Inventory, index: int, character: CharacterStats) -> Status:
	var stack := inventory.get_slot(index)
	if stack == null:
		return Status.EMPTY_SLOT
	var definition := inventory.get_definition(stack.item_id)
	if definition == null or definition.kind != ItemDefinition.Kind.CONSUMABLE:
		return Status.NOT_CONSUMABLE
	if not would_have_effect(definition, character):
		return Status.NO_EFFECT
	if inventory.take(index, 1) == null:
		return Status.EMPTY_SLOT
	var amounts := definition.restores()
	for pool: int in amounts.size():
		if amounts[pool] > 0.0:
			character.restore(pool as CharacterStats.Pool, amounts[pool])
	if not definition.effect_modifiers.is_empty():
		character.add_effect(effect_source(definition), definition.effect_modifiers, definition.effect_seconds, false)
	return Status.USED


## Se usar o item agora mudaria alguma coisa: algum recurso que ele restaura não está cheio,
## ou ele dá um efeito temporário (que começa ou é renovado).
static func would_have_effect(definition: ItemDefinition, character: CharacterStats) -> bool:
	if not definition.effect_modifiers.is_empty():
		return true
	var amounts := definition.restores()
	for pool: int in amounts.size():
		if amounts[pool] > 0.0 and character.get_resource(pool as CharacterStats.Pool) < character.get_stat(CharacterStats.RESOURCE_MAX[pool]) - WorldClock.EPSILON:
			return true
	return false


static func effect_source(definition: ItemDefinition) -> String:
	return EFFECT_SOURCE_PREFIX + String(definition.id)
