## Nightmare's (design 41, batch 28), as the reference's: at each end of
## turn its holder, asleep (or Comatose), loses a quarter of its max HP
## (at least 1), "{pokemon} is locked in a nightmare!" first; awake, it
## ends, unsaid. A holder of Magic Guard loses nothing, its nightmare kept.
## Gone when its holder leaves.
extends WgBattleEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
## The part of its holder's max HP lost each turn.
const PART := 4


func _init() -> void:
	name = &"nightmare"


func on_end_turn_event(battle: WgBattle) -> void:
	if not _BattleAbilities.hurt_indirectly(holder):
		return
	if not WgBattle.acts_asleep(holder):
		kill()
		return
	battle.say("wg.battle.nightmare.locked", {"pokemon": holder.name()}, holder)
	@warning_ignore("integer_division")
	battle.hurt(holder, maxi(holder.max_hp / PART, 1))
