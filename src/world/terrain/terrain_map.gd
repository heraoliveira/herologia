class_name TerrainMap
extends RefCounted
## Terreno lógico de uma região: tipo de cada célula, nível de elevação e rampas (VIS-002, VIS-003).
##
## Independente de TileMapLayer e de sprites: a apresentação lê este mapa para desenhar,
## a física e a navegação leem para montar colisão, e a construção para saber onde pode construir.

enum Ground { GRASS, FLOWERS, DIRT, STONE }

## Uma rampa: liga `from_level` a `to_level` ao longo de `axis`, entre as coordenadas
## contínuas `start` e `start + length` nesse eixo.
class Ramp:
    var from_level: int
    var to_level: int
    var axis: Vector2i
    var start: float
    var length: float

    func _init(from: int, to: int, direction: Vector2i, start_at: float, ramp_length: float) -> void:
        from_level = from
        to_level = to
        axis = direction
        start = start_at
        length = ramp_length

    ## Progresso de 0 a 1 de um ponto contínuo (em unidades de célula) ao longo da rampa.
    func progress(continuous_cell: Vector2) -> float:
        var along := continuous_cell.dot(Vector2(axis))
        return clampf((along - start) / length, 0.0, 1.0)


var size: Vector2i
var _ground: Dictionary[Vector2i, int] = {}
var _level: Dictionary[Vector2i, int] = {}
var _ramps: Dictionary[Vector2i, Ramp] = {}
var _blocked: Dictionary[Vector2i, bool] = {}


func _init(map_size: Vector2i) -> void:
    size = map_size
    for y: int in size.y:
        for x: int in size.x:
            _ground[Vector2i(x, y)] = Ground.GRASS
            _level[Vector2i(x, y)] = 0


func has_cell(cell: Vector2i) -> bool:
    return _ground.has(cell)


func get_cells() -> Array[Vector2i]:
    var cells: Array[Vector2i] = []
    cells.assign(_ground.keys())
    return cells


func set_ground(cell: Vector2i, ground: Ground) -> void:
    assert(has_cell(cell), "célula fora do mapa: %s" % cell)
    _ground[cell] = ground


func get_ground(cell: Vector2i) -> Ground:
    return _ground.get(cell, Ground.GRASS) as Ground


func set_level(cell: Vector2i, level: int) -> void:
    assert(has_cell(cell), "célula fora do mapa: %s" % cell)
    _level[cell] = level


func get_level(cell: Vector2i) -> int:
    return _level.get(cell, 0)


func add_ramp(cells: Array[Vector2i], ramp: Ramp) -> void:
    for cell: Vector2i in cells:
        assert(has_cell(cell), "célula fora do mapa: %s" % cell)
        _ramps[cell] = ramp
        _level[cell] = ramp.from_level


func get_ramp(cell: Vector2i) -> Ramp:
    return _ramps.get(cell)


func is_ramp(cell: Vector2i) -> bool:
    return _ramps.has(cell)


## Marca uma célula como ocupada por um objeto fixo do cenário (árvore, poste).
func set_blocked(cell: Vector2i, blocked: bool = true) -> void:
    if blocked:
        _blocked[cell] = true
    else:
        _blocked.erase(cell)


func is_blocked(cell: Vector2i) -> bool:
    return _blocked.has(cell)


## Se a célula aceita construção: dentro do mapa, sem rampa, sem pedra e sem objeto fixo.
func is_buildable(cell: Vector2i) -> bool:
    return has_cell(cell) and not is_ramp(cell) and not is_blocked(cell) and get_ground(cell) != Ground.STONE


## Altura contínua, em níveis, de um ponto de chão: inteira fora das rampas, interpolada nelas.
func height_at(ground_point: Vector2) -> float:
    var continuous := IsoMath.screen_to_cell_continuous(ground_point)
    var cell := IsoMath.screen_to_cell(ground_point)
    var ramp := get_ramp(cell)
    if ramp != null:
        return lerpf(float(ramp.from_level), float(ramp.to_level), ramp.progress(continuous))
    return float(get_level(cell))


## Nível lógico inteiro de um ponto de chão (o mais próximo, nas rampas).
func level_at(ground_point: Vector2) -> int:
    return roundi(height_at(ground_point))


## Copia o terreno para uma grade de construção (CON-003: a grade guarda a própria ocupação).
func apply_to_grid(grid: BuildGrid) -> void:
    for cell: Vector2i in _ground:
        grid.set_terrain_cell(cell, is_buildable(cell), get_level(cell))


## Bordas entre células de níveis diferentes, que viram penhascos (colisão e navegação).
## Rampas ligam os níveis pela borda do eixo e não geram penhasco nessa direção.
## Devolve pares de pontos no plano projetado.
func cliff_edges() -> Array[PackedVector2Array]:
    var edges: Array[PackedVector2Array] = []
    for cell: Vector2i in _ground:
        for direction: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
            var neighbor := cell + direction
            if not has_cell(neighbor) or _is_walkable_link(cell, neighbor, direction):
                continue
            # Cada borda aparece uma vez: só a do lado de nível mais alto (ou da rampa).
            if _edge_owner(cell, neighbor):
                edges.append(IsoMath.cell_edge(cell, direction))
    return edges


func _is_walkable_link(cell: Vector2i, neighbor: Vector2i, direction: Vector2i) -> bool:
    var ramp_a := get_ramp(cell)
    var ramp_b := get_ramp(neighbor)
    if ramp_a != null and ramp_b != null:
        return ramp_a == ramp_b
    if ramp_a != null:
        return _ramp_connects(ramp_a, direction, neighbor)
    if ramp_b != null:
        return _ramp_connects(ramp_b, -direction, cell)
    return get_level(cell) == get_level(neighbor)


## A rampa liga pela frente (sentido do eixo, ao nível de chegada) e por trás (ao nível de partida).
func _ramp_connects(ramp: Ramp, direction_from_ramp: Vector2i, other: Vector2i) -> bool:
    if direction_from_ramp == ramp.axis:
        return get_level(other) == ramp.to_level and not is_ramp(other)
    if direction_from_ramp == -ramp.axis:
        return get_level(other) == ramp.from_level and not is_ramp(other)
    return false


func _edge_owner(cell: Vector2i, neighbor: Vector2i) -> bool:
    var a := float(get_level(cell)) + (0.5 if is_ramp(cell) else 0.0)
    var b := float(get_level(neighbor)) + (0.5 if is_ramp(neighbor) else 0.0)
    if is_equal_approx(a, b):
        return cell < neighbor
    return a > b
