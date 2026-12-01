class_name BuildingView
extends StaticBody2D
## Apresentação de uma estrutura posicionada (arte provisória desenhada em código).
##
## A posição do nó é o centro da área ocupada no chão; ela define a ordenação por Y (VIS-004).
## Colisão e oclusor de luz usam a área no chão; só o desenho sobe com a elevação.

const COLLISION_LAYER := 8
const FOOTPRINT_INSET := 1.0

var instance_id: String
var definition: BuildingDefinition
var footprint_polygon := PackedVector2Array()
var elevation_offset := Vector2.ZERO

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


func _ready() -> void:
	var height := float(definition.visual_height)
	var top := footprint_polygon[0].y - height + elevation_offset.y
	var bottom := footprint_polygon[2].y + elevation_offset.y
	_fader.visual_rect = Rect2(global_position + Vector2(footprint_polygon[3].x, top), Vector2(footprint_polygon[1].x - footprint_polygon[3].x, bottom - top))


func _draw() -> void:
	var height := Vector2(0.0, -float(definition.visual_height))
	var base := PackedVector2Array()
	for point: Vector2 in footprint_polygon:
		base.append(point + elevation_offset)
	var top := PackedVector2Array()
	for point: Vector2 in base:
		top.append(point + height)
	var color := definition.placeholder_color
	# Faces visíveis: a da esquerda (borda baixo → esquerda) e a da direita (direita → baixo).
	draw_colored_polygon(PackedVector2Array([top[3], top[2], base[2], base[3]]), color.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([top[2], top[1], base[1], base[2]]), color.darkened(0.45))
	draw_colored_polygon(top, color.lightened(0.12))
	var outline := color.darkened(0.7)
	draw_polyline(PackedVector2Array([top[0], top[1], top[2], top[3], top[0]]), outline)
	draw_line(top[3], base[3], outline)
	draw_line(top[2], base[2], outline)
	draw_line(top[1], base[1], outline)
	draw_polyline(PackedVector2Array([base[3], base[2], base[1]]), outline)


static func _inset(polygon: PackedVector2Array, amount: float) -> PackedVector2Array:
	var result := Geometry2D.offset_polygon(polygon, -amount)
	return result[0] if not result.is_empty() else polygon
