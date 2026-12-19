## `add_type` (feature 33, step 5d): Trick-or-Treat (Ghost), Forest's
## Curse (Grass); its target gets the type after its own, in place of one
## added before, until it leaves the field, "{type} type was added to
## {pokemon}!". A target of that type already is not affected, nor one
## whose types can't change (Multitype, RKS System), as the reference's.
extends WgMoveProcedure

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## The type each move adds; another: Normal, as the reference's.
const ADDED: Dictionary[StringName, StringName] = {
	&"trick_or_treat": &"ghost",
	&"forest_s_curse": &"grass",
}


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return (
		target.has_type(ADDED.get(move.id, &"normal"))
		or target.ability in _BattleAbilities.TYPE_KEEPERS
		or super(battle, user, target, move)
	)


func deal_effect(
	battle: WgBattle, _user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var type: StringName = ADDED.get(move.id, &"normal")
	var found := battle.types.find(type) if battle.types != null else null
	for target in targets:
		target.add_type(type)
		battle.say(
			"wg.battle.type_added",
			{"pokemon": target.name(), "type": found.name if found != null else String(type)},
			target
		)
	return true
