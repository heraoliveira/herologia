extends GutTest
## IsoMath concorda com TileMapLayer no layout usado pelo projeto (VIS-001, ADR 0002).

const LAYOUTS := {
	"DIAMOND_DOWN": TileSet.TILE_LAYOUT_DIAMOND_DOWN,
	"DIAMOND_RIGHT": TileSet.TILE_LAYOUT_DIAMOND_RIGHT,
}


func _layer(layout: TileSet.TileLayout) -> TileMapLayer:
	var tile_set := TileSet.new()
	tile_set.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	tile_set.tile_layout = layout
	tile_set.tile_size = IsoMath.TILE_SIZE
	var layer: TileMapLayer = autofree(TileMapLayer.new())
	layer.tile_set = tile_set
	return layer


# REGRA: VIS-001
func test_iso_math_matches_tilemap_in_project_layout() -> void:
	var layer := _layer(TerrainTileSet.LAYOUT)
	var origin := layer.map_to_local(Vector2i.ZERO)
	for x: int in range(-4, 5):
		for y: int in range(-4, 5):
			var cell := Vector2i(x, y)
			assert_almost_eq(layer.map_to_local(cell) - origin, IsoMath.cell_to_screen(cell), Vector2(0.01, 0.01), str(cell))
			assert_eq(layer.local_to_map(IsoMath.cell_to_screen(cell) + origin), cell, str(cell))


func test_report_other_layouts() -> void:
	# Só documenta quais layouts batem; não falha.
	for layout_name: String in LAYOUTS:
		var layer := _layer(LAYOUTS[layout_name])
		var origin := layer.map_to_local(Vector2i.ZERO)
		var matches := (layer.map_to_local(Vector2i(1, 0)) - origin).is_equal_approx(IsoMath.cell_to_screen(Vector2i(1, 0))) \
			and (layer.map_to_local(Vector2i(0, 1)) - origin).is_equal_approx(IsoMath.cell_to_screen(Vector2i(0, 1)))
		gut.p("%s: %s (origem %s)" % [layout_name, "bate" if matches else "não bate", origin])
	pass_test("relatório")
