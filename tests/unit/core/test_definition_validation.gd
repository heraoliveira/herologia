extends GutTest
## Validação de dados em duas etapas (GER-007). As definições inválidas ficam em
## tests/fixtures/data_invalid/ e citam o problema no nome do arquivo.

const INVALID := "res://tests/fixtures/data_invalid"

var registry: DefinitionRegistry


func before_each() -> void:
	registry = DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	registry.errors.clear()


func _load_invalid(file_name: String) -> PackedStringArray:
	var definition := load(INVALID.path_join(file_name)) as GameDefinition
	if registry.register(definition, file_name):
		registry.resolve_references()
	return registry.errors


func _assert_refused(file_name: String, definition_id: StringName, fragment: String) -> void:
	var errors := _load_invalid(file_name)
	assert_false(registry.has_definition(definition_id), "%s não pode ser aceita" % definition_id)
	var joined := "\n".join(errors)
	assert_string_contains(joined, file_name)
	assert_string_contains(joined, fragment)


# REGRA: GER-007
func test_valid_data_loads_without_errors() -> void:
	var clean := DefinitionRegistry.new()
	clean.load_directory(DataRegistryPaths.DATA_ROOT)
	assert_eq(clean.errors, PackedStringArray(), "\n".join(clean.errors))
	for definition_id: StringName in [&"item.stone", &"resource.stone_node", &"region.prototype", &"config.new_game"]:
		assert_true(clean.has_definition(definition_id), String(definition_id))


# REGRA: GER-007
func test_missing_item_reference() -> void:
	_assert_refused("resource_missing_item.tres", &"resource.missing_item", "item.nao_existe")


# REGRA: GER-007
func test_missing_tool_reference() -> void:
	_assert_refused("resource_missing_tool.tres", &"resource.missing_tool", "serrote")


# REGRA: GER-007
func test_missing_resource_reference() -> void:
	_assert_refused("region_missing_resource.tres", &"region.missing_resource", "resource.nao_existe")


# REGRA: GER-007
func test_reference_to_the_wrong_category() -> void:
	_assert_refused("region_wrong_category.tres", &"region.wrong_category", "não é da categoria building")


# REGRA: GER-007
func test_out_of_range_value_is_refused_in_step_one() -> void:
	_assert_refused("item_tool_without_tier.tres", &"item.tool_without_tier", "tool_tier")


# REGRA: GER-007
func test_incompatible_fields_are_refused() -> void:
	_assert_refused("item_material_with_durability.tres", &"item.material_with_durability", "durabilidade")


# REGRA: GER-007
func test_broken_reference_cascades_to_who_depends_on_it() -> void:
	# A região cita um recurso cuja referência de item está quebrada: os dois saem.
	var resource := load(INVALID.path_join("resource_missing_item.tres")) as GameDefinition
	var dependent := load(INVALID.path_join("region_depends_on_broken.tres")) as GameDefinition
	registry.register(resource, "resource_missing_item.tres")
	registry.register(dependent, "region_depends_on_broken.tres")
	assert_eq(registry.resolve_references(), 2)
	assert_false(registry.has_definition(&"region.depends_on_broken"))
	assert_string_contains("\n".join(registry.errors), "resource.missing_item")
