class_name ConstructionHelper
extends RefCounted
## Para testes: posiciona uma estrutura e a deixa pronta pelo caminho normal (entrega de
## materiais de um inventário cheio e tempo de obra pelo relógio), sem atalho no domínio.


static func build(base: BaseState, registry: DefinitionRegistry, definition_id: StringName, origin: Vector2i, rotation: int = 0) -> BuildingInstance:
	var placed := base.place(definition_id, origin, rotation)
	if placed.instance == null:
		return null
	var definition := base.get_definition(definition_id)
	if not definition.cost.is_empty():
		var supply := Inventory.new(registry, registry.get_definition(&"config.inventory") as InventorySettings)
		for amount: ItemAmount in definition.cost:
			supply.add(ItemStack.new(amount.item_id, amount.count))
		base.deliver(placed.instance.id, MaterialProvider.new([supply] as Array[Inventory]))
	var start := base.next_time_boundary(-INF)
	if start < INF:
		base.advance_time(start, start)
	return placed.instance
