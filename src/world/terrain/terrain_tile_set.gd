class_name TerrainTileSet
extends RefCounted
## Monta o TileSet isométrico do terreno (PA-02). O chão plano é desenhado pelo shader procedural
## (TerrainSurface); os blocos do terreno elevado vêm de assets/generated/terrain (ADR 0014).
## O layout precisa concordar com IsoMath (teste em tests/integration/world/test_iso_math_tilemap.gd).

const LAYOUT := TileSet.TILE_LAYOUT_DIAMOND_DOWN
const GROUND_TEXTURE := "res://assets/prototype/ground_tiles.png"
const BLOCK_TEXTURE := "res://assets/generated/terrain/blocks.png"

## Coordenadas no atlas do chão, na ordem de TerrainMap.Ground.
const GROUND_ATLAS := {
	TerrainMap.Ground.GRASS: Vector2i(0, 0),
	TerrainMap.Ground.FLOWERS: Vector2i(1, 0),
	TerrainMap.Ground.DIRT: Vector2i(2, 0),
	TerrainMap.Ground.STONE: Vector2i(3, 0),
}
const BLOCK_ATLAS := Vector2i(0, 0)
const RAMP_LOW_ATLAS := Vector2i(1, 0)
const RAMP_HIGH_ATLAS := Vector2i(2, 0)

## Deslocamento do desenho dos blocos: o topo (centro em y = 8 na imagem de 32 × 32)
## precisa ficar um nível acima do centro da célula.
const BLOCK_TEXTURE_ORIGIN := Vector2i(0, 8)

var tile_set: TileSet
var ground_source_id: int
var block_source_id: int


func _init() -> void:
	tile_set = TileSet.new()
	tile_set.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	tile_set.tile_layout = LAYOUT
	tile_set.tile_size = IsoMath.TILE_SIZE

	var ground := TileSetAtlasSource.new()
	ground.texture = load(GROUND_TEXTURE) as Texture2D
	ground.texture_region_size = IsoMath.TILE_SIZE
	for coords: Vector2i in GROUND_ATLAS.values():
		ground.create_tile(coords)
	ground_source_id = tile_set.add_source(ground)

	var blocks := TileSetAtlasSource.new()
	blocks.texture = load(BLOCK_TEXTURE) as Texture2D
	blocks.texture_region_size = Vector2i(32, 32)
	for coords: Vector2i in [BLOCK_ATLAS, RAMP_LOW_ATLAS, RAMP_HIGH_ATLAS]:
		blocks.create_tile(coords)
		blocks.get_tile_data(coords, 0).texture_origin = BLOCK_TEXTURE_ORIGIN
	block_source_id = tile_set.add_source(blocks)
