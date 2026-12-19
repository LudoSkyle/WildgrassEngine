## Sky Drop's carrier (design 39), as the reference's: its holder carries
## `target` up (`effects/sky_dropped.gd`) till its second turn. Dropped on
## the way, "{pokemon} kept going and crashed!" for each one still
## standing: when its holder falls asleep or is frozen by the end of the
## turn, or when one of the two faints of what is not its holder's blow.
extends WgBattleEffect

## The Pokémon it carries.
var target: WgBattler:
	get:
		return _target.get_ref() as WgBattler if _target != null else null

var _target: WeakRef


func _init(carried: WgBattler) -> void:
	name = &"sky_drop"
	_target = weakref(carried)
	counter = 2


func on_end_turn_event(battle: WgBattle) -> void:
	if holder.status in [&"sleep", &"freeze"]:
		drop(battle)


func on_battler_fainted(battle: WgBattle, fainted: WgBattler) -> void:
	if fainted == target:
		drop(battle)


## Its holder drops its target, its charge lost, the words said of each
## one still standing.
func drop(battle: WgBattle) -> void:
	var carried := target
	end(holder)
	battle.show_reach()
	for battler: WgBattler in [holder, carried]:
		if battler != null and battler.is_alive():
			battle.say("wg.battle.crashed", {"pokemon": battler.name()}, battler)


## `carrier`'s charge ended: its forced move, its being out of reach and
## its carrying (its target then free), unsaid.
static func end(carrier: WgBattler) -> void:
	for effect_name: StringName in [&"forced_move", &"out_of_reach", &"sky_drop"]:
		var effect := carrier.effect(effect_name)
		if effect != null:
			effect.kill()
