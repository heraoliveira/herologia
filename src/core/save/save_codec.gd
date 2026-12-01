class_name SaveCodec
extends RefCounted
## Conversões entre tipos do Godot e tipos JSON para o save (ADR 0005).
## O JSON lê todo número como float; estas funções validam e convertem de volta.


static func is_number(value: Variant) -> bool:
	return value is int or value is float


static func is_integer(value: Variant) -> bool:
	return value is int or (value is float and is_equal_approx(value, roundf(value)))


static func vector2_to_data(value: Vector2) -> Array:
	return [value.x, value.y]


static func vector2i_to_data(value: Vector2i) -> Array:
	return [value.x, value.y]


static func is_vector2(value: Variant) -> bool:
	if not value is Array:
		return false
	var items := value as Array
	return items.size() == 2 and is_number(items[0]) and is_number(items[1])


static func is_vector2i(value: Variant) -> bool:
	if not value is Array:
		return false
	var items := value as Array
	return items.size() == 2 and is_integer(items[0]) and is_integer(items[1])


static func data_to_vector2(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))


static func data_to_vector2i(value: Array) -> Vector2i:
	return Vector2i(int(value[0]), int(value[1]))
