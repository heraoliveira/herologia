class_name ResourceNodeView
extends StaticBody2D
## Apresentação de um recurso posicionado. Só mostra o estado de `RegionState` (GER-001):
## quadro 0 disponível, quadro 1 coletado (esperando voltar). A célula continua ocupada.

const COLLISION_LAYER := 1
const ART_GROUP := "resources"

var placement_id: StringName
var _sprite: Sprite2D
var _available_frame: GeneratedArt.Frame
var _depleted_frame: GeneratedArt.Frame


static func create(placement: RegionResource, definition: ResourceDefinition, level: int) -> ResourceNodeView:
	var view := ResourceNodeView.new()
	view.name = "Resource_%s" % placement.placement_id
	view.placement_id = placement.placement_id
	view.position = IsoMath.cell_to_screen(placement.cell)
	view.collision_layer = COLLISION_LAYER
	view.collision_mask = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5.0
	shape.shape = circle
	view.add_child(shape)
	view._available_frame = GeneratedArt.sheet_frame(ART_GROUP, definition.art_name, 0)
	view._depleted_frame = GeneratedArt.sheet_frame(ART_GROUP, definition.art_name, 1)
	var offset := -view._available_frame.anchor + IsoMath.elevation_offset(level)
	var shadow := Sprite2D.new()
	shadow.texture = view._available_frame.shadow
	shadow.centered = false
	shadow.offset = offset
	shadow.z_index = -5
	view.add_child(shadow)
	view._sprite = Sprite2D.new()
	view._sprite.centered = false
	view._sprite.offset = offset
	view.add_child(view._sprite)
	view.set_available(true)
	return view


func set_available(available: bool) -> void:
	_sprite.texture = (_available_frame if available else _depleted_frame).texture
