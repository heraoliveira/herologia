class_name GroundPileView
extends Node2D
## Apresentação de um monte de itens no chão. O conteúdo fica em `WorldItems` (GER-001).

const ART_GROUP := "items"
const ART_SHEET := "ground_pile"


static func create(ground_point: Vector2, level: int) -> GroundPileView:
	var view := GroundPileView.new()
	view.position = ground_point
	var frame := GeneratedArt.sheet_frame(ART_GROUP, ART_SHEET, 0)
	var offset := -frame.anchor + IsoMath.elevation_offset(level)
	var shadow := Sprite2D.new()
	shadow.texture = frame.shadow
	shadow.centered = false
	shadow.offset = offset
	shadow.z_index = -5
	view.add_child(shadow)
	var sprite := Sprite2D.new()
	sprite.texture = frame.texture
	sprite.centered = false
	sprite.offset = offset
	view.add_child(sprite)
	return view
