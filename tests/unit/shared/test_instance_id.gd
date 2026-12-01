extends GutTest
## Testes de InstanceId (GER-003).


# REGRA: GER-003
func test_generated_ids_are_valid_and_unique() -> void:
	var seen := {}
	for index: int in range(200):
		var value := InstanceId.generate()
		assert_true(InstanceId.is_valid(value), value)
		assert_false(seen.has(value))
		seen[value] = true


func test_invalid_values_are_detected() -> void:
	for value: String in ["", "abc", "G".repeat(32), "A".repeat(32), "0".repeat(31)]:
		assert_false(InstanceId.is_valid(value), value)
