## Arena Trap (feature 33, step 6e''b), as the reference's: a foe on the
## ground can neither switch out nor run away while the holder is on the
## field: its banner, then "{pokemon} can't escape!" (19:878). Not a foe
## in the air (Flying, Levitate) nor a Ghost (`_held()`). The reference
## doesn't keep the player from running, and says no words.
extends WgAbilityEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")


func escape_refusal(battle: WgBattle, battler: WgBattler, _running: bool) -> bool:
	if battler.side == holder.side or not holder.on_field() or not holder.is_alive():
		return false
	if not _BattleField.is_grounded(battle, battler):
		return false
	show_banner(battle)
	battle.say("wg.battle.cant_escape", {"pokemon": battler.name()}, battler)
	return true
