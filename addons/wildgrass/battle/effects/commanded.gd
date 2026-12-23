## Its commander in its mouth (Commander), as the reference's: its holder
## can't leave the field, "{pokemon} can't escape!", its commander fainted or
## not; no other takes its place.
extends WgBattleEffect


func _init() -> void:
	name = &"commanded"


func escape_refusal(battle: WgBattle, battler: WgBattler, _running: bool) -> bool:
	if battler != holder:
		return false
	battle.say("wg.battle.cant_escape", {"pokemon": battler.name()}, battler)
	return true
