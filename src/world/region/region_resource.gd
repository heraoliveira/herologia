class_name RegionResource
extends Resource
## Um recurso posicionado na região. `placement_id` é estável: o estado do recurso no save
## (coletado, regenerando) é guardado por ele (PER-001, COL-003).

@export var placement_id: StringName = &""
@export var resource_id: StringName = &""
@export var cell: Vector2i = Vector2i.ZERO
