## Run Away (feature 33, step 6d), as the reference's: the holder always
## gets away, nothing holding it and nothing drawn: its banner, then
## "{pokemon} fled from battle!" (19:767). A trainer's battle and one with
## no running still refuse.
extends WgAbilityEffect


func on_flee_passthrough(battle: WgBattle, battler: WgBattler) -> bool:
	if battler != holder:
		return false
	show_banner(battle)
	battle.say("wg.battle.fled", {"pokemon": holder.name()}, holder)
	return true
