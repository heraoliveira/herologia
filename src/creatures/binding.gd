class_name Binding
extends RefCounted
## Vínculo de criaturas selvagens (CRI-002, CRI-003, CRI-012). A chance combina a base da espécie,
## a Vida perdida, o dispositivo e o Espírito do jogador, com teto; menos Vida nunca reduz a
## chance. O dispositivo é gasto em toda tentativa; na falha a criatura resiste ou foge.

enum Outcome { BOUND, RESISTED, FLED, NOT_BINDABLE }

const MESSAGE_KEYS: Dictionary = {
	Outcome.BOUND: "bind.done",
	Outcome.RESISTED: "bind.resisted",
	Outcome.FLED: "bind.fled",
	Outcome.NOT_BINDABLE: "bind.not_bindable",
}


## Chance de 0 a teto. `life_fraction` é a Vida atual sobre a máxima (0 a 1).
static func chance(species: SpeciesDefinition, life_fraction: float, device_bonus: float, capture_bonus: float, settings: CreatureSettings) -> float:
	if not species.bindable:
		return 0.0
	var missing := 1.0 - clampf(life_fraction, 0.0, 1.0)
	var value := species.bind_base_chance * (1.0 + settings.missing_life_weight * missing) + device_bonus + capture_bonus
	return clampf(value, 0.0, settings.bind_ceiling)


## Uma tentativa com dois sorteios (vínculo e, se falhar, fuga) de um gerador com semente.
static func attempt(species: SpeciesDefinition, life_fraction: float, device_bonus: float, capture_bonus: float, settings: CreatureSettings, rng: RandomNumberGenerator) -> Outcome:
	if not species.bindable:
		return Outcome.NOT_BINDABLE
	if rng.randf() < chance(species, life_fraction, device_bonus, capture_bonus, settings):
		return Outcome.BOUND
	return Outcome.FLED if rng.randf() < species.flee_chance else Outcome.RESISTED
