class_name RegionArea
extends Resource
## Retângulo de células de uma região com chão e/ou nível próprios (MUN-009).

## -1 mantém o que já estava.
@export var rect: Rect2i = Rect2i()
@export_range(-1, 3, 1) var ground: int = -1
@export_range(-1, 8, 1) var level: int = -1
