class_name DamageCalculator
extends RefCounted
## Cálculo central do dano (CMB-001), sempre nesta ordem: base → escala pela estatística de poder
## → multiplicador de afinidade (CMB-007) → crítico → mitigação dano × 100 / (100 + defesa) →
## modificadores de status → arredondamento, mínimo 1. Nenhum outro lugar calcula dano.


class Hit:
	var amount: int = 0
	var critical: bool = false
	var affinity_multiplier: float = 1.0


## `roll` é um número em [0, 1) vindo de um gerador com semente (testes determinísticos).
static func compute(attack: AttackDefinition, power: float, settings: CombatSettings, target_affinities: Array[StringName],
		defense: float, status_multiplier: float, roll: float) -> Hit:
	var hit := Hit.new()
	var damage := attack.base_damage * maxf(power, 0.0)
	hit.affinity_multiplier = settings.affinity_multiplier(attack.affinity_id, target_affinities)
	damage *= hit.affinity_multiplier
	hit.critical = roll < attack.critical_chance
	if hit.critical:
		damage *= settings.critical_multiplier
	damage = damage * 100.0 / (100.0 + maxf(defense, 0.0))
	damage *= maxf(status_multiplier, 0.0)
	hit.amount = maxi(roundi(damage), 1)
	return hit
