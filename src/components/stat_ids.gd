class_name StatIds
extends RefCounted
## Identificadores das estatísticas que modificadores podem alvejar (PRG-007, PRG-008, PRG-010),
## compartilhados por personagem, criaturas e inimigos (CMB-003). Quem calcula cada valor é o
## dono (fórmulas do personagem, números da espécie); aqui só a lista.

const ATTRIBUTES: Array[StringName] = [&"strength", &"agility", &"vitality", &"intelligence", &"spirit"]
const DERIVED: Array[StringName] = [
	&"life_max", &"vigor_max", &"energy_max", &"life_regen", &"vigor_regen", &"energy_regen",
	&"move_speed", &"gather_speed", &"heavy_gather_speed", &"physical_power", &"magic_power",
	&"craft_speed", &"capture_bonus", &"affinity_gain", &"effect_resistance", &"defense",
]


static func is_stat(stat: StringName) -> bool:
	return stat in ATTRIBUTES or stat in DERIVED
