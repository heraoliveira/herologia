class_name IsoMath
extends RefCounted
## Conversões entre a célula lógica e o plano projetado isométrico 2:1.
##
## A célula (x, y) é desenhada como um losango com o centro em
## ((x - y) * largura / 2, (x + y) * altura / 2). É o mesmo arranjo do layout
## "diamond down" do TileMapLayer (confirmado em tests/integration/world/test_iso_math_tilemap.gd).
##
## Regras: VIS-001 (projeção) e VIS-003 (elevação), em docs/REGRAS.md.
## Decisões: docs/decisions/0002-logica-e-apresentacao-2-5d.md e 0012-solucao-2-5d.md.

## Tamanho do losango de uma célula, em pixels (VIS-001).
const TILE_SIZE := Vector2i(32, 16)

## Quanto um nível de elevação sobe o sprite, em pixels (VIS-003).
const ELEVATION_STEP_PX: int = 16


## Devolve o centro do losango da célula no plano projetado.
static func cell_to_screen(cell: Vector2i, tile_size: Vector2i = TILE_SIZE) -> Vector2:
	var half := Vector2(tile_size) * 0.5
	return Vector2(float(cell.x - cell.y) * half.x, float(cell.x + cell.y) * half.y)


## Devolve a posição contínua, em unidades de célula, de um ponto do plano projetado.
## O centro de cada célula fica em coordenadas inteiras.
static func screen_to_cell_continuous(point: Vector2, tile_size: Vector2i = TILE_SIZE) -> Vector2:
	assert(tile_size.x > 0 and tile_size.y > 0, "tile_size must be positive")
	var half := Vector2(tile_size) * 0.5
	var diff := point.x / half.x # x - y
	var sum := point.y / half.y # x + y
	return Vector2((sum + diff) * 0.5, (sum - diff) * 0.5)


## Devolve a célula cujo losango contém o ponto. Pontos exatamente sobre a
## borda entre duas células ficam com a célula de coordenada maior.
static func screen_to_cell(point: Vector2, tile_size: Vector2i = TILE_SIZE) -> Vector2i:
	var continuous := screen_to_cell_continuous(point, tile_size)
	return Vector2i(floori(continuous.x + 0.5), floori(continuous.y + 0.5))


## Deslocamento do sprite para um nível de elevação. Só a parte visual sobe;
## o ponto de chão, usado por física e navegação, não muda (VIS-002).
static func elevation_offset(level: int, step_px: int = ELEVATION_STEP_PX) -> Vector2:
	return Vector2(0.0, -float(level * step_px))


## Borda da célula voltada para `direction` (um dos quatro vizinhos), como par de pontos
## no plano projetado: +x → direita/baixo, -x → esquerda/cima, +y → baixo/esquerda, -y → cima/direita.
static func cell_edge(cell: Vector2i, direction: Vector2i, tile_size: Vector2i = TILE_SIZE) -> PackedVector2Array:
	var center := cell_to_screen(cell, tile_size)
	var half := Vector2(tile_size) * 0.5
	var top := center + Vector2(0.0, -half.y)
	var right := center + Vector2(half.x, 0.0)
	var bottom := center + Vector2(0.0, half.y)
	var left := center + Vector2(-half.x, 0.0)
	match direction:
		Vector2i(1, 0):
			return PackedVector2Array([right, bottom])
		Vector2i(-1, 0):
			return PackedVector2Array([left, top])
		Vector2i(0, 1):
			return PackedVector2Array([bottom, left])
		Vector2i(0, -1):
			return PackedVector2Array([top, right])
	assert(false, "direção inválida: %s" % direction)
	return PackedVector2Array()


## Polígono do losango de uma área retangular de células (para colisão, oclusão e navegação).
static func cells_rect_polygon(origin: Vector2i, rect_size: Vector2i, tile_size: Vector2i = TILE_SIZE) -> PackedVector2Array:
	var last := origin + rect_size - Vector2i.ONE
	var half := Vector2(tile_size) * 0.5
	return PackedVector2Array([
		cell_to_screen(origin, tile_size) + Vector2(0.0, -half.y),
		cell_to_screen(Vector2i(last.x, origin.y), tile_size) + Vector2(half.x, 0.0),
		cell_to_screen(last, tile_size) + Vector2(0.0, half.y),
		cell_to_screen(Vector2i(origin.x, last.y), tile_size) + Vector2(-half.x, 0.0),
	])


## Converte a direção pedida pela entrada (unitária, "para cima" = para cima na tela) no
## deslocamento na tela que mantém a mesma velocidade no chão em todas as direções (MOV-001).
## Na projeção 2:1 a profundidade aparece encurtada pela metade: subir na tela é mais lento
## que andar de lado, e a diagonal da entrada segue a borda das células.
static func ground_direction_to_screen(direction: Vector2) -> Vector2:
	if direction.is_zero_approx():
		return Vector2.ZERO
	var unit := direction.normalized()
	return Vector2(unit.x, unit.y * 0.5)
