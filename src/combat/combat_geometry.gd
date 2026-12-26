class_name CombatGeometry
extends RefCounted
## Acerto pela forma lógica no ponto de chão (CMB-010, GER-001, VIS-002): distância e ângulo em
## células, nunca pelo desenho. Golpes só acertam no mesmo nível lógico (VIS-003), salvo se um
## dos dois estiver numa rampa.


## Se o alvo está no arco do golpe. Pontos em espaço de tela (pontos de chão) são convertidos
## para células contínuas; `facing` é a direção da mira, também em tela.
static func in_arc(origin: Vector2, facing: Vector2, target: Vector2, reach_cells: float, arc_degrees: float) -> bool:
	var from := IsoMath.screen_to_cell_continuous(origin)
	var to := IsoMath.screen_to_cell_continuous(target)
	var offset := to - from
	if offset.length() > reach_cells:
		return false
	if offset.length() < 0.05 or arc_degrees >= 360.0:
		return true
	var aim := IsoMath.screen_to_cell_continuous(origin + facing) - from
	if aim.is_zero_approx():
		return true
	return absf(rad_to_deg(aim.angle_to(offset))) <= arc_degrees * 0.5


## Mesmo nível ou passando por rampa (sem terreno, sempre).
static func same_height(terrain: TerrainMap, a: Vector2, b: Vector2) -> bool:
	var cell_a := IsoMath.screen_to_cell(a)
	var cell_b := IsoMath.screen_to_cell(b)
	return Interaction.can_reach(terrain, cell_a, cell_b, 1 << 20)
