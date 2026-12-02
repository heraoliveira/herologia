extends GutTest
## Testes de DefinitionRegistry e GameDefinition.


func _building(id: StringName) -> BuildingDefinition:
	var definition := BuildingDefinition.new()
	definition.id = id
	definition.name_key = "test.name"
	definition.art_name = "test_art"
	return definition


# REGRA: GER-003
func test_valid_definition_is_registered() -> void:
	var registry := DefinitionRegistry.new()
	assert_true(registry.register(_building(&"building.test_hut"), "teste"))
	assert_eq(registry.get_definition(&"building.test_hut").id, &"building.test_hut")
	assert_eq(registry.errors.size(), 0)


# REGRA: GER-003
func test_id_outside_format_is_rejected() -> void:
	var registry := DefinitionRegistry.new()
	for bad_id: StringName in [&"", &"semcategoria", &"Building.hut", &"building.Hut", &"building.hut.extra", &"building. hut"]:
		assert_false(registry.register(_building(bad_id), "teste"), "id %s" % bad_id)
	assert_eq(registry.count(), 0)


# REGRA: GER-003
func test_id_with_wrong_category_is_rejected() -> void:
	var registry := DefinitionRegistry.new()
	assert_false(registry.register(_building(&"item.hut"), "teste"))


# REGRA: GER-003
func test_duplicate_id_is_rejected_and_first_is_kept() -> void:
	var registry := DefinitionRegistry.new()
	var first := _building(&"building.test_hut")
	var second := _building(&"building.test_hut")
	registry.register(first, "a")
	assert_false(registry.register(second, "b"))
	assert_same(registry.get_definition(&"building.test_hut"), first)
	assert_eq(registry.errors.size(), 1)


func test_get_all_filters_by_category_and_sorts() -> void:
	var registry := DefinitionRegistry.new()
	registry.register(_building(&"building.zeta"), "a")
	registry.register(_building(&"building.alpha"), "b")
	var ids: Array[StringName] = []
	for definition: GameDefinition in registry.get_all("building"):
		ids.append(definition.id)
	assert_eq(ids, [&"building.alpha", &"building.zeta"] as Array[StringName])
	assert_eq(registry.get_all("item").size(), 0)


func test_unknown_id_returns_null() -> void:
	assert_null(DefinitionRegistry.new().get_definition(&"building.nothing"))
