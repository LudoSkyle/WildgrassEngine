## `clangorous_soul` and `fillet_away` (spec MOV-430): their stages (the
## move's own, else `STAGES`), then their user loses a part of its max HP
## (`PARTS`), rounded down, unsaid, as the reference's. "But it failed!" at
## that part of its HP or less, or when none of its stats would change.
## Why: Better than the reference: Fillet Away's stages rise once; the
## reference raises them again after the move's own. Clangorous Soul fails
## at a third exactly; the reference's test, 0.33, lets it faint its user.
extends WgMoveProcedure

## The part of its max HP each takes: one over this.
const PARTS: Dictionary[StringName, int] = {&"clangorous_soul": 3, &"fillet_away": 2}
## The stages each gives when its move says none.
const STAGES: Dictionary[StringName, Dictionary] = {
	&"clangorous_soul":
	{&"attack": 1, &"defense": 1, &"special_attack": 1, &"special_defense": 1, &"speed": 1},
	&"fillet_away": {&"attack": 2, &"special_attack": 2, &"speed": 2},
}


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	if not super(battle, user, move) or user.hp * _part(move) <= user.max_hp:
		return false
	var stages := stages_of(move)
	for stat: StringName in stages:
		if _BattleStatuses.stage_changes(battle, user, stat, stages[stat], user, move):
			return true
	return false


func deal_stats(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var stages := stages_of(move)
	for stat: StringName in stages:
		for target in targets:
			_BattleStatuses.change_stage(battle, target, stat, stages[stat], user, move)
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	@warning_ignore("integer_division")
	battle.hurt(user, user.max_hp / _part(move))
	return true


## The stages `move` gives: `{stat: stages}`.
static func stages_of(move: WgMove) -> Dictionary[StringName, int]:
	var stages: Dictionary[StringName, int] = {}
	for change: Dictionary in move.stat_changes:
		stages[StringName(str(change.get("stat", "")))] = int(change.get("stages", 0))
	if stages.is_empty():
		stages.assign(STAGES.get(move.effect, {}))
	return stages


static func _part(move: WgMove) -> int:
	return PARTS.get(move.effect, 2)
