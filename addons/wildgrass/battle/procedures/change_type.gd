## `change_type` (design 41, batch 21): Soak (Water), Magic Powder (Psychic),
## as the reference's: its target's type set as its only one till it
## leaves (`retype()` of `battle_field.gd`), marked so (`change_type`). A
## target marked already, of that type alone, behind a doll or whose types
## can't change (Multitype, RKS System) is left out; "But it failed!" when
## all are.
extends WgMoveProcedure

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## The type each move gives; another: none, typeless, as the reference's.
const GIVEN: Dictionary[StringName, StringName] = {
	&"soak": &"water",
	&"magic_powder": &"psychic",
}


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(func(target: WgBattler) -> bool: return _kept(target, move)):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, _user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if _kept(target, move):
			continue
		var mark := WgBattleEffect.new()
		mark.name = &"change_type"
		target.add_effect(mark)
		_BattleField.retype(battle, target, GIVEN.get(move.id, &""))
	return true


static func _kept(target: WgBattler, move: WgMove) -> bool:
	return (
		target.effect(&"change_type") != null
		or target.types == _only(GIVEN.get(move.id, &""))
		or target.ability in _BattleAbilities.TYPE_KEEPERS
		or target.effect(&"substitute") != null
	)


static func _only(type: StringName) -> Array[StringName]:
	var types: Array[StringName] = [type]
	return types
