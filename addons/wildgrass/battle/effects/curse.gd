## Curse (design 39), as the reference's: at each end of turn, "{pokemon}
## is afflicted by the curse!", and its holder loses a quarter of its HP
## (one at least), unless Magic Guard keeps it off. Passed by Baton Pass;
## gone when its holder leaves.
extends WgBattleEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func _init() -> void:
	name = &"curse"


## Passed by Baton Pass, as the reference's: a new one.
func on_baton_pass(_battle: WgBattle, _to: WgBattler) -> WgBattleEffect:
	return (get_script() as GDScript).new() as WgBattleEffect


func on_end_turn_event(battle: WgBattle) -> void:
	if not _BattleAbilities.hurt_indirectly(holder):
		return
	battle.say("wg.battle.afflicted", {"pokemon": holder.name()}, holder)
	battle.hurt(holder, maxi(holder.max_hp / 4, 1))
