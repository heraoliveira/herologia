class_name NavigationBuilder
extends RefCounted
## Monta a malha de navegação de uma região a partir de dados lógicos (§3.4, TRB-004).
##
## Não depende de colisores na cena: usa o contorno do mapa, as bordas de penhasco e os
## obstáculos (estruturas, objetos fixos). É refeita só quando a ocupação muda.

## Meia espessura, em pixels, de uma borda de penhasco transformada em obstáculo.
const CLIFF_HALF_THICKNESS := 1.5


## Contorno externo do mapa, encolhido um pouco para os agentes não encostarem na borda.
static func map_outline(terrain: TerrainMap) -> PackedVector2Array:
    return IsoMath.cells_rect_polygon(Vector2i.ZERO, terrain.size)


## Transforma um segmento num retângulo fino, para virar obstáculo da navegação.
static func thicken_segment(segment: PackedVector2Array, half_thickness: float = CLIFF_HALF_THICKNESS) -> PackedVector2Array:
    var direction := (segment[1] - segment[0]).normalized()
    var normal := Vector2(-direction.y, direction.x) * half_thickness
    var extend := direction * half_thickness
    return PackedVector2Array([
        segment[0] - extend + normal,
        segment[1] + extend + normal,
        segment[1] + extend - normal,
        segment[0] - extend - normal,
    ])


## Monta e assa a malha. `obstacles` são polígonos no plano projetado.
static func build(terrain: TerrainMap, obstacles: Array[PackedVector2Array], agent_radius: float) -> NavigationPolygon:
    var navigation_polygon := NavigationPolygon.new()
    navigation_polygon.agent_radius = agent_radius
    var source := NavigationMeshSourceGeometryData2D.new()
    source.add_traversable_outline(map_outline(terrain))
    for edge: PackedVector2Array in terrain.cliff_edges():
        source.add_obstruction_outline(thicken_segment(edge))
    for obstacle: PackedVector2Array in obstacles:
        source.add_obstruction_outline(obstacle)
    NavigationServer2D.bake_from_source_geometry_data(navigation_polygon, source)
    return navigation_polygon


## Se um ponto está dentro de algum polígono navegável da malha.
static func is_point_navigable(navigation_polygon: NavigationPolygon, point: Vector2) -> bool:
    var vertices := navigation_polygon.vertices
    for index: int in navigation_polygon.get_polygon_count():
        var polygon := PackedVector2Array()
        for vertex_index: int in navigation_polygon.get_polygon(index):
            polygon.append(vertices[vertex_index])
        if Geometry2D.is_point_in_polygon(point, polygon):
            return true
    return false
