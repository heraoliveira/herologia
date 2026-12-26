extends GutTest
## Consumíveis (INV-008): restauram recursos, dão efeito temporário e nunca são gastos à toa.

var registry: DefinitionRegistry
var inventory: Inventory
var stats: CharacterStats


func before_each() -> void:
	registry = DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	inventory = Inventory.new(registry, registry.get_definition(&"config.inventory") as InventorySettings, 4)
	stats = CharacterStats.new(registry.get_definition(&"config.character") as CharacterSettings)


func _definition(item_id: StringName) -> ItemDefinition:
	return registry.get_definition(item_id) as ItemDefinition


# REGRA: INV-008
func test_berry_restores_life_and_is_spent() -> void:
	inventory.add(ItemStack.new(&"item.berry", 3))
	assert_true(stats.spend(CharacterStats.Pool.LIFE, 50.0))
	var before := stats.get_resource(CharacterStats.Pool.LIFE)
	assert_eq(ItemUse.use(inventory, 0, stats), ItemUse.Status.USED)
	assert_almost_eq(stats.get_resource(CharacterStats.Pool.LIFE), before + _definition(&"item.berry").restore_life, 0.001)
	assert_eq(inventory.count_of(&"item.berry"), 2)


# REGRA: INV-008
func test_useless_consumable_is_refused_and_not_spent() -> void:
	inventory.add(ItemStack.new(&"item.berry", 1))
	assert_eq(ItemUse.use(inventory, 0, stats), ItemUse.Status.NO_EFFECT, "Vida cheia")
	assert_eq(inventory.count_of(&"item.berry"), 1)


# REGRA: INV-008
# A restauração nunca passa do máximo (PRG-009).
func test_restore_never_exceeds_the_maximum() -> void:
	inventory.add(ItemStack.new(&"item.berry", 1))
	stats.spend(CharacterStats.Pool.LIFE, 5.0)
	assert_eq(ItemUse.use(inventory, 0, stats), ItemUse.Status.USED)
	assert_almost_eq(stats.get_resource(CharacterStats.Pool.LIFE), stats.get_stat(&"life_max"), 0.001)


# REGRA: INV-008
# O efeito temporário é aplicado, renovado (não somado) e termina no instante certo.
func test_timed_effect_is_applied_renewed_and_ends_on_time() -> void:
	inventory.add(ItemStack.new(&"item.mint_leaf", 2))
	var mint := _definition(&"item.mint_leaf")
	var base_regen := stats.get_stat(&"vigor_regen")
	assert_eq(ItemUse.use(inventory, 0, stats), ItemUse.Status.USED, "efeito vale mesmo com Vigor cheio")
	var boosted := stats.get_stat(&"vigor_regen")
	assert_almost_eq(boosted, base_regen * (1.0 + mint.effect_modifiers[0].value), 0.001)
	stats.advance_time(0.0, mint.effect_seconds * 0.5)
	assert_eq(ItemUse.use(inventory, 0, stats), ItemUse.Status.USED)
	assert_almost_eq(stats.get_stat(&"vigor_regen"), boosted, 0.001, "renovado, não somado")
	stats.advance_time(mint.effect_seconds * 0.5, mint.effect_seconds * 1.4)
	assert_true(stats.has_effect(ItemUse.effect_source(mint)), "a renovação recomeçou a contagem")
	stats.advance_time(mint.effect_seconds * 1.4, mint.effect_seconds * 1.6)
	assert_false(stats.has_effect(ItemUse.effect_source(mint)))
	assert_almost_eq(stats.get_stat(&"vigor_regen"), base_regen, 0.001)


# REGRA: INV-008
func test_only_consumables_can_be_used() -> void:
	inventory.add(ItemStack.new(&"item.stone", 5))
	assert_eq(ItemUse.use(inventory, 0, stats), ItemUse.Status.NOT_CONSUMABLE)
	assert_eq(ItemUse.use(inventory, 3, stats), ItemUse.Status.EMPTY_SLOT)
	assert_eq(inventory.count_of(&"item.stone"), 5)


# REGRA: INV-008
# A definição recusa consumível sem efeito e efeito em item que não é consumível (GER-007).
func test_definition_rules_for_consumables() -> void:
	var empty := ItemDefinition.new()
	empty.id = &"item.test_empty_food"
	empty.name_key = "x"
	empty.icon_name = "x"
	empty.kind = ItemDefinition.Kind.CONSUMABLE
	assert_false(empty.validate().is_empty())
	var rock := ItemDefinition.new()
	rock.id = &"item.test_healing_rock"
	rock.name_key = "x"
	rock.icon_name = "x"
	rock.restore_life = 10.0
	assert_false(rock.validate().is_empty())
	empty.effect_seconds = 30.0
	assert_false(empty.validate().is_empty(), "duração sem modificadores")
