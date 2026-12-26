class_name RegionRamp
extends Resource
## Rampa entre dois níveis (VIS-003). Mesmos parâmetros de TerrainMap.Ramp.

@export var rect: Rect2i = Rect2i()
@export_range(0, 8, 1) var from_level: int = 0
@export_range(0, 8, 1) var to_level: int = 1
@export var axis: Vector2i = Vector2i(1, 0)
@export var start: float = 0.0
@export var length: float = 2.0
