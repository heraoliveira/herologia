class_name RegionSpawn
extends Resource
## Ponto de surgimento de uma criatura selvagem (CMB-009): espécie, célula de origem e tempo de
## volta depois de derrotada ou vinculada, em horas de jogo (pelo relógio, TMP-005).

@export var spawn_id: StringName = &""
@export var species_id: StringName = &""
@export var cell: Vector2i = Vector2i.ZERO
@export_range(0.1, 240.0, 0.1) var respawn_hours: float = 12.0
