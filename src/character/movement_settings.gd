class_name MovementSettings
extends GameDefinition
## Velocidades de movimento no chão, em pixels por segundo na horizontal (MOV-002).
## Valores provisórios (PD-05).

@export_range(1.0, 400.0, 1.0) var walk_speed: float = 60.0
@export_range(1.0, 400.0, 1.0) var run_speed: float = 100.0


func get_category() -> String:
	return "config"


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if run_speed < walk_speed:
		problems.append("run_speed menor que walk_speed")
	return problems
