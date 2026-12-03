class_name StatModifier
extends Resource
## Um modificador de estatística (PRG-010): soma um valor fixo ou um percentual a uma estatística
## do personagem. Usado em dados (equipamentos) e em tempo de jogo (efeitos).

enum Mode { FLAT, PERCENT }

## ID da estatística alvo (ver CharacterStats.is_stat).
@export var stat: StringName = &""
@export var mode: Mode = Mode.FLAT
@export var value: float = 0.0


static func create(stat_id: StringName, modifier_mode: Mode, amount: float) -> StatModifier:
	var modifier := StatModifier.new()
	modifier.stat = stat_id
	modifier.mode = modifier_mode
	modifier.value = amount
	return modifier


func to_save_data() -> Dictionary:
	return {"stat": String(stat), "mode": "percent" if mode == Mode.PERCENT else "flat", "value": value}


static func is_valid_save_data(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var entry := data as Dictionary
	return entry.get("stat") is String and CharacterStats.is_stat(StringName(entry["stat"])) \
		and entry.get("mode") in ["flat", "percent"] and SaveCodec.is_number(entry.get("value"))


static func from_save_data(data: Dictionary) -> StatModifier:
	return create(StringName(data["stat"]), Mode.PERCENT if data["mode"] == "percent" else Mode.FLAT, float(data["value"]))
