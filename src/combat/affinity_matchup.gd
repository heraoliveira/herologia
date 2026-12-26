class_name AffinityMatchup
extends Resource
## Uma linha da tabela de afinidades: ataque de `attacker` contra alvo com `defender`.

@export var attacker: StringName = &""
@export var defender: StringName = &""
@export_range(0.0, 4.0, 0.05) var multiplier: float = 1.0
