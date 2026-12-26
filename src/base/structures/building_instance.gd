class_name BuildingInstance
extends RefCounted
## Uma estrutura posicionada no mundo (GER-002: o estado variável fica aqui, não na definição).

## Planejada: reserva a área e espera materiais. Em construção: materiais completos, obra
## correndo pelo relógio. Pronta: funciona. (Danificada entra com as ameaças, F9.)
enum State { PLANNED, BUILDING, COMPLETE }
const STATE_KEYS: Array[String] = ["planned", "building", "complete"]

var id: String
var definition_id: StringName
var origin: Vector2i
var rotation: int
## Armazenamento próprio (baú, INV-009), ou `null` se a estrutura não guarda itens.
var storage: Inventory = null
## Estado da obra (CON-005). Só estruturas prontas funcionam.
var state: State = State.COMPLETE
## Materiais já entregues à obra ({item_id: quantidade}, CON-006).
var delivered: Dictionary[StringName, int] = {}
## Instante (relógio do mundo) em que a obra termina, quando em construção.
var complete_at: float = 0.0
## Pronta depois de receber os materiais (CON-006). Estruturas iniciais e de saves anteriores
## entram prontas sem custo (CON-010) e não devolvem nada ao serem demolidas.
var paid: bool = false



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
	if paid:
		data["paid"] = true
	if state != State.COMPLETE:
		data["state"] = STATE_KEYS[state]
		var materials := {}
		for item_id: StringName in delivered:
			materials[String(item_id)] = delivered[item_id]
		data["delivered"] = materials
		data["complete_at"] = complete_at
	return data


func is_complete() -> bool:
	return state == State.COMPLETE


static func is_valid_save_data(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var entry := data as Dictionary
	if not (
		entry.get("id") is String and InstanceId.is_valid(entry["id"])
		and entry.get("definition_id") is String
		and SaveCodec.is_vector2i(entry.get("origin"))
		and SaveCodec.is_integer(entry.get("rotation"))
	):
		return false
	if entry.has("paid") and not entry["paid"] is bool:
		return false
	# Sem "state", a estrutura está pronta: saves anteriores à F3 e estruturas iniciais (CON-010).
	if not entry.has("state"):
		return true
	if not str(entry["state"]) in STATE_KEYS or str(entry["state"]) == "complete":
		return false
	if not entry.get("delivered") is Dictionary or not SaveCodec.is_number(entry.get("complete_at")):
		return false
	for key: Variant in entry["delivered"]:
		var amount: Variant = entry["delivered"][key]
		if not SaveCodec.is_integer(amount) or int(amount) < 1:
			return false
	return true


static func from_save_data(data: Dictionary) -> BuildingInstance:
	var instance := BuildingInstance.new(
		data["id"], StringName(data["definition_id"]),
		SaveCodec.data_to_vector2i(data["origin"]), int(data["rotation"])
	)
	instance.paid = data.get("paid", false)
	if data.has("state"):
		instance.state = STATE_KEYS.find(str(data["state"])) as State
		for key: Variant in data["delivered"]:
			instance.delivered[StringName(str(key))] = int(data["delivered"][key])
		instance.complete_at = float(data["complete_at"])
	return instance


## O que ainda falta entregar ({item_id: quantidade}).
func missing(definition: BuildingDefinition) -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	for amount: ItemAmount in definition.cost:
		var left := amount.count - int(delivered.get(amount.item_id, 0))
		if left > 0:
			result[amount.item_id] = left
	return result
