## Perish Song (design 39), as the reference's: at each end of turn, "{pokemon}'s
## perish count fell to {count}!", 3, 2, 1, then 0, and its holder faints:
## nothing keeps it off (Sturdy, a Focus Sash). Passed by
## Baton Pass with its count; gone when its holder leaves.
extends WgBattleEffect

## The turns it counts, the end of the turn it came included.
const TURNS := 4


func _init(turns := TURNS) -> void:
	name = &"perish_song"
	counter = turns


## Passed by Baton Pass, as the reference's: its count left.
func on_baton_pass(_battle: WgBattle, _to: WgBattler) -> WgBattleEffect:
	return (get_script() as GDScript).new(counter) as WgBattleEffect


func on_end_turn_event(battle: WgBattle) -> void:
	battle.say(
		"wg.battle.perish_song.count", {"pokemon": holder.name(), "count": counter - 1}, holder
	)
	if counter == 1:
		battle.hurt(holder, holder.max_hp)
