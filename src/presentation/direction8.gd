class_name Direction8
extends RefCounted
## Índice de oito direções na tela, na ordem da arte: L, SE, S, SO, O, NO, N, NE.

const COUNT := 8


static func from_vector(vector: Vector2) -> int:
	if vector.is_zero_approx():
		return -1
	return posmod(roundi(vector.angle() / (TAU / COUNT)), COUNT)
