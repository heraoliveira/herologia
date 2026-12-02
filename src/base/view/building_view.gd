class_name BuildingView
extends StaticBody2D
## Apresentação de uma estrutura posicionada, com a arte gerada da rotação dela (ADR 0014).
##
## A posição do nó é o centro da área ocupada no chão; ela define a ordenação por Y (VIS-004).
## Colisão e oclusor de luz usam a área no chão; só o desenho sobe com a elevação.

const COLLISION_LAYER := 8
const FOOTPRINT_INSET := 1.0

var instance_id: String
var definition: BuildingDefinition
var footprint_polygon := PackedVector2Array()
var elevation_offset := Vector2.ZERO
var rotation_index: int = 0
var _sprite: Sprite2D
var _art: GeneratedArt.BuildingArt

var _fader: OcclusionFader


static func create(instance: BuildingInstance, building: BuildingDefinition, level: int) -> BuildingView:
	var view := BuildingView.new()
	view.name = "Building_%s" % instance.id.left(8)
	view.instance_id = instance.id
	view.definition = building
	view.collision_layer = COLLISION_LAYER
	view.collision_mask = 0
	var size := BuildGrid.rotated_size(building.footprint, instance.rotation)
	var world_polygon := IsoMath.cells_rect_polygon(instance.origin, size)
	var center := (world_polygon[0] + world_polygon[2]) * 0.5
	view.position = center
	view.elevation_offset = IsoMath.elevation_offset(level)
	view.rotation_index = instance.rotation
	for point: Vector2 in world_polygon:
		view.footprint_polygon.append(point - center)
	view._build_children()
	return view


func _build_children() -> void:
	var shape := CollisionPolygon2D.new()
	shape.polygon = _inset(footprint_polygon, FOOTPRINT_INSET)
	add_child(shape)
	if definition.occludes_light:
		var occluder := LightOccluder2D.new()
		var polygon := OccluderPolygon2D.new()
		polygon.polygon = footprint_polygon
		occluder.occluder = polygon
		add_child(occluder)
	_fader = OcclusionFader.new()
	add_child(_fader)
	_sprite = _create_sprite()
	if _sprite != null:
		add_child(_sprite)


func _create_sprite() -> Sprite2D:
	_art = GeneratedArt.building(definition.art_name, rotation_index)
	if _art == null:
		return null
	var sprite := Sprite2D.new()
	sprite.texture = _art.texture
	sprite.centered = false
	sprite.offset = -_art.origin + elevation_offset
	return sprite


func _ready() -> void:
	if _sprite != null:
		# Só a parte desenhada da imagem conta; a margem transparente não cobre ninguém.
		_fader.visual_rect = Rect2(global_position + _sprite.offset + _art.bounds.position, _art.bounds.size)


static func _inset(polygon: PackedVector2Array, amount: float) -> PackedVector2Array:
	var result := Geometry2D.offset_polygon(polygon, -amount)
	return result[0] if not result.is_empty() else polygon
