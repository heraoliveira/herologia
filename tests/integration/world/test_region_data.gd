extends GutTest
## Região em dados (MUN-009): a região do protótipo, agora em data/regions/prototype.tres, dá o
## mesmo resultado que a versão montada em código na F1. As somas de verificação abaixo foram
## tiradas da implementação antiga (PrototypeRegion) antes da migração.

const F1_TERRAIN_MD5 := "bbcb7166857b22fe840191d9406a7e6b"
const F1_CLIFFS_MD5 := "08aed92c50b91cb61ca1efad915636a0"
const F1_BUSHES := "[(6, 0), (9, 22), (18, 17), (24, 18), (15, 18), (22, 13), (16, 25), (21, 17), (10, 0), (5, 23), (19, 11), (9, 0), (2, 22), (19, 24), (12, 6), (10, 4), (25, 11), (5, 3), (9, 2), (24, 25), (25, 21), (17, 21), (5, 4), (16, 1), (18, 15), (13, 20)]"

var registry: DefinitionRegistry
var region: RegionDefinition


func before_each() -> void:
	registry = DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	region = registry.get_definition(&"region.prototype") as RegionDefinition


func _terrain_md5(terrain: TerrainMap) -> String:
	var parts := PackedStringArray()
	for cell: Vector2i in terrain.get_cells():
		parts.append("%d,%d:%d:%d:%d:%d" % [cell.x, cell.y, terrain.get_ground(cell), terrain.get_level(cell), int(terrain.is_ramp(cell)), int(terrain.is_blocked(cell))])
	return "|".join(parts).md5_text()


# REGRA: MUN-009
func test_prototype_region_matches_the_f1_layout() -> void:
	assert_not_null(region)
	var terrain := RegionBuilder.build_terrain(region)
	assert_eq(_terrain_md5(terrain), F1_TERRAIN_MD5, "chão, níveis, rampa e objetos fixos")
	assert_eq(str(terrain.cliff_edges()).md5_text(), F1_CLIFFS_MD5, "penhascos")
	RegionBuilder.apply_resources(terrain, region)
	assert_eq(str(RegionBuilder.bush_cells(region, terrain)), F1_BUSHES, "arbustos decorativos nos mesmos lugares")


# REGRA: MUN-009
func test_resources_block_their_cells_and_are_not_buildable() -> void:
	var terrain := RegionBuilder.build_terrain(region)
	RegionBuilder.apply_resources(terrain, region)
	for placement: RegionResource in region.resources:
		assert_true(terrain.is_blocked(placement.cell), String(placement.placement_id))
		assert_false(terrain.is_buildable(placement.cell))


# REGRA: MUN-009
func test_initial_buildings_fit_the_region() -> void:
	var base := BaseState.new(registry)
	var terrain := RegionBuilder.build_terrain(region)
	RegionBuilder.apply_resources(terrain, region)
	terrain.apply_to_grid(base.grid)
	for building: RegionBuilding in region.buildings:
		assert_eq(base.place(building.building_id, building.origin, building.rotation).error, BuildGrid.PlacementError.NONE, String(building.building_id))


# REGRA: GER-007
func test_region_validation_catches_layout_mistakes() -> void:
	var broken := region.duplicate(true) as RegionDefinition
	broken.player_start = Vector2i(99, 0)
	var duplicate_placement := RegionResource.new()
	duplicate_placement.placement_id = region.resources[0].placement_id
	duplicate_placement.resource_id = &"resource.stone_node"
	duplicate_placement.cell = Vector2i(0, 25)
	broken.resources.append(duplicate_placement)
	var problems := broken.validate()
	assert_true(problems.size() >= 2, "\n".join(problems))
