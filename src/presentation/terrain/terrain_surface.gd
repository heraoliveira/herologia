class_name TerrainSurface
extends RefCounted
## Liga o TerrainMap ao shader procedural do chão (ADR 0014).

const SHADER := preload("res://src/presentation/terrain/terrain_surface.gdshader")


## Textura com o material de cada célula (canal vermelho = TerrainMap.Ground).
static func create_cell_map(terrain: TerrainMap) -> ImageTexture:
	var image := Image.create(terrain.size.x, terrain.size.y, false, Image.FORMAT_RGBA8)
	for cell: Vector2i in terrain.get_cells():
		image.set_pixel(cell.x, cell.y, Color8(int(terrain.get_ground(cell)), terrain.get_level(cell), 0, 255))
	return ImageTexture.create_from_image(image)


static func create_material(cell_map: ImageTexture, map_size: Vector2i, height_offset: float, use_markers: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"cell_map", cell_map)
	material.set_shader_parameter(&"map_size", Vector2(map_size))
	material.set_shader_parameter(&"height_offset", height_offset)
	material.set_shader_parameter(&"use_markers", use_markers)
	return material
