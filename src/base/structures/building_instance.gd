class_name BuildingInstance
extends RefCounted
## Uma estrutura posicionada no mundo (GER-002: o estado variável fica aqui, não na definição).

var id: String
var definition_id: StringName
var origin: Vector2i
var rotation: int
## Armazenamento próprio (baú, INV-009), ou `null` se a estrutura não guarda itens.
var storage: Inventory = null


func _init(instance_id: String, building_id: StringName, origin_cell: Vector2i, orientation: int) -> void:
	id = instance_id
	definition_id = building_id
	origin = origin_cell
	rotation = posmod(orientation, 4)


func to_save_data() -> Dictionary:
	var data := {
		"id": id,
		"definition_id": String(definition_id),
		"origin": SaveCodec.vector2i_to_data(origin),
		"rotation": rotation,
	}
	if storage != null:
		data["storage"] = storage.to_save_data()
	return data


static func is_valid_save_data(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var entry := data as Dictionary
	return (
		entry.get("id") is String and InstanceId.is_valid(entry["id"])
		and entry.get("definition_id") is String
		and SaveCodec.is_vector2i(entry.get("origin"))
		and SaveCodec.is_integer(entry.get("rotation"))
	)


static func from_save_data(data: Dictionary) -> BuildingInstance:
	return BuildingInstance.new(
		data["id"], StringName(data["definition_id"]),
		SaveCodec.data_to_vector2i(data["origin"]), int(data["rotation"])
	)
