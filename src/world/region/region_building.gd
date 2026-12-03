class_name RegionBuilding
extends Resource
## Estrutura que já existe na região quando a partida começa.

@export var building_id: StringName = &""
@export var origin: Vector2i = Vector2i.ZERO
@export_range(0, 3, 1) var rotation: int = 0
