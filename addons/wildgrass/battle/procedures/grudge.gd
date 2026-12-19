## `grudge` (design 41, batch 18), as the reference's: "{pokemon} wants its
## target to bear a grudge!" (19:632), then the move knocking its user out
## loses all its PP (`effects/grudge.gd`).
extends WgMoveProcedure

const _Grudge := preload("res://addons/wildgrass/battle/effects/grudge.gd")


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		battle.say("wg.battle.grudge", {"pokemon": target.name()}, target)
		target.add_effect(_Grudge.new())
	return true
