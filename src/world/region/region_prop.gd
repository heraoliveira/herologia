class_name RegionProp
extends Resource
## Objeto fixo do cenário, que bloqueia a célula (árvore, pinheiro, poste).

const KINDS: Array[StringName] = [&"tree_broadleaf", &"tree_pine", &"lamp"]

@export var kind: StringName = &"tree_broadleaf"
@export var cell: Vector2i = Vector2i.ZERO
## Variação da arte (quando a arte tiver variações).
@export_range(0, 64, 1) var variant: int = 0
