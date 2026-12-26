class_name ItemStack
extends RefCounted
## Uma pilha de itens no jogo (GER-002). Itens com estado (durabilidade) têm ID de instância
## próprio e quantidade 1 (INV-001, INV-005, GER-003).

var item_id: StringName
var count: int
## -1 para itens sem durabilidade.
var durability: int = -1
## ID de instância; vazio para itens sem estado.
var instance_id: String = ""


func _init(item: StringName, amount: int, item_durability: int = -1, id: String = "") -> void:
	item_id = item
	count = amount
	durability = item_durability
	instance_id = id


## Cria pilhas novas de um item conforme a definição: itens com estado viram uma pilha por
## unidade, com durabilidade cheia e ID próprio.
static func create(definition: ItemDefinition, amount: int, id_source: Callable = InstanceId.generate) -> Array[ItemStack]:
	var stacks: Array[ItemStack] = []
	if definition.has_state():
		for unit: int in amount:
			stacks.append(ItemStack.new(definition.id, 1, definition.max_durability, id_source.call()))
	elif amount > 0:
		stacks.append(ItemStack.new(definition.id, amount))
	return stacks


func has_state() -> bool:
	return not instance_id.is_empty()


func is_broken() -> bool:
	return durability == 0


func copy() -> ItemStack:
	return ItemStack.new(item_id, count, durability, instance_id)


## Pode somar-se a `other` (mesmo item, ambos sem estado)?
func can_merge_with(other: ItemStack) -> bool:
	return other != null and other.item_id == item_id and not has_state() and not other.has_state()


func to_save_data() -> Dictionary:
	var data := {"item_id": String(item_id), "count": count}
	if has_state():
		data["instance_id"] = instance_id
		data["durability"] = durability
	return data


## Confere a forma e as regras do item (existência, limite de pilha, durabilidade).
static func is_valid_save_data(data: Variant, registry: DefinitionRegistry, stack_limit: Callable) -> bool:
	if not data is Dictionary:
		return false
	var entry := data as Dictionary
	if not entry.get("item_id") is String or not SaveCodec.is_integer(entry.get("count")):
		return false
	var definition := registry.get_definition(StringName(entry["item_id"])) as ItemDefinition
	if definition == null:
		return false
	var amount := int(entry["count"])
	if amount < 1 or amount > int(stack_limit.call(definition)):
		return false
	if definition.has_state():
		return entry.get("instance_id") is String and InstanceId.is_valid(entry["instance_id"]) \
			and SaveCodec.is_integer(entry.get("durability")) \
			and int(entry["durability"]) >= 0 and int(entry["durability"]) <= definition.max_durability
	return not entry.has("instance_id") and not entry.has("durability")


static func from_save_data(data: Dictionary) -> ItemStack:
	if data.has("instance_id"):
		return ItemStack.new(StringName(data["item_id"]), int(data["count"]), int(data["durability"]), String(data["instance_id"]))
	return ItemStack.new(StringName(data["item_id"]), int(data["count"]))
