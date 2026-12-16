## The mental effects (design 39, batch 2), as the reference's list:
## Attract's love, Encore, Taunt, Torment, Heal Block and Disable. Mental
## Herb cures them; Oblivious cures those it keeps off; Aroma Veil keeps
## them off its holder and its allies.
extends RefCounted

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")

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


## True if `move` gives one of them: a mental move (Studio's flag: Attract,
## Encore, Taunt, Torment), Disable or Heal Block.
static func gives_one(move: WgMove) -> bool:
	return move.has_flag(&"mental") or move.effect in EFFECTS


## The Aroma Veil keeping them off `battler`, its own or an ally's; null
## if none.
static func veil_of(battle: WgBattle, battler: WgBattler) -> WgAbilityEffect:
	for one: WgBattler in [battler] + battle.allies_of(battler):
		var own := _BattleField.ability_of(battle, one)
		if own != null and own.name == &"aroma_veil":
			return own
	return null
