## Lock-On and Mind Reader (design 39), as the reference's: its holder's
## moves cannot miss `target` (`aims()` of `move_procedure.gd`; a
## one-hit KO move's too, but never on a higher level) till the end of the
## next turn. Passed by Baton Pass, a turn more, as the reference's; gone
## when its holder leaves.
extends WgBattleEffect

## The turns it lasts, the end of the turn it came included.
const TURNS := 2

## The Pokémon aimed at; held weakly, as `holder`.
var target: WgBattler:
	get:
		return _target.get_ref() as WgBattler if _target != null else null

var _target: WeakRef


func _init(aimed: WgBattler, turns := TURNS) -> void:
	name = &"lock_on"
	_target = weakref(aimed)
	counter = turns


## Passed by Baton Pass, as the reference's: aiming at the same, a turn
## more than it has left.
func on_baton_pass(_battle: WgBattle, _to: WgBattler) -> WgBattleEffect:
	return (get_script() as GDScript).new(target, counter + 1) as WgBattleEffect
