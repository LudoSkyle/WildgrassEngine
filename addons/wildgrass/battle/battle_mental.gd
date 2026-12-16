## The mental effects (design 39, batch 2), as the reference's list:
## Attract's love, Encore, Taunt, Torment, Heal Block and Disable. Mental
## Herb cures them; Oblivious cures those it keeps off.
extends RefCounted

const EFFECTS: Array[StringName] = [
	&"attract", &"encore", &"taunt", &"torment", &"heal_block", &"disable"
]


## True if `battler` has one of `names` going on.
static func has_any(battler: WgBattler, names: Array[StringName]) -> bool:
	return names.any(
		func(effect_name: StringName) -> bool: return battler.effect(effect_name) != null
	)


## Ends now each of `battler`'s effects among `names`, in its order: each
## says it ended (`on_delete`) as it goes, not at the turn's end.
static func cure(battle: WgBattle, battler: WgBattler, names: Array[StringName]) -> void:
	for effect: WgBattleEffect in battler.effects.duplicate():
		if effect.name not in names or effect.is_dead():
			continue
		effect.kill()
		battler.effects.erase(effect)
		effect.on_delete(battle)
