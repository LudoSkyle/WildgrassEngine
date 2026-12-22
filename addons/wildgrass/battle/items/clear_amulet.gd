## Clear Amulet, as the main games: no stat of the holder lowered by
## another, a move's or an ability's (Intimidate), nor by what no one
## throws (Sticky Web): the item's banner, then "{pokemon}'s stats were not
## lowered!" (19:198), Clear Body's words. Its own drops (Overheat) go
## through; a mold breaker does not go past it, an item being no ability.
extends WgItemEffect


func on_stat_decrease_prevention(
	battle: WgBattle,
	target: WgBattler,
	_stat: StringName,
	_stages: int,
	launcher: WgBattler,
	_move: WgMove
) -> StringName:
	if target != holder or launcher == holder:
		return &""
	show_banner(battle)
	battle.say("wg.battle.stats_not_lowered", {"pokemon": holder.name()}, holder)
	return PREVENT
