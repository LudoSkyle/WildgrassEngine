## `camouflage` (design 41, batch 21), as the reference's: its user's type
## by the battle's place (`current_place()` of `WgBattle`: the terrain
## first), the `battle` config's `camouflage_types`, set as its only one
## (`retype()` of `battle_field.gd`). A place with no type keeps it off,
## unsaid.
extends WgMoveProcedure


func reach(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> StringName:
	var why := super(battle, user, target, move)
	if not battle.config.camouflage_types.has(String(battle.current_place())):
		return &"blocked"
	return why


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	var type := StringName(battle.config.camouflage_types[String(battle.current_place())])
	for target in targets:
		_BattleField.retype(battle, target, type)
	return true
