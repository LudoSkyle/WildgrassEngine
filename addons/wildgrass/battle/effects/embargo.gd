## Embargo (design 39, batch 6), as the reference's: its holder's item works
## not (`active_item()` of `battler.gd`), and no item of the bag is used on
## it (`battle_bag.gd`). Counted at the end of each turn; as it ends,
## "{pokemon} can use items again!" (19:730). Gone when its holder leaves.
extends WgBattleEffect


func _init(turns: int) -> void:
	name = &"embargo"
	counter = turns


## Passed by Baton Pass, as the reference's: its turns left.
func on_baton_pass(_battle: WgBattle, _to: WgBattler) -> WgBattleEffect:
	return (get_script() as GDScript).new(counter) as WgBattleEffect


func on_held_item_use_prevention() -> bool:
	return true


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.embargo.ended", {"pokemon": holder.name()}, holder)
