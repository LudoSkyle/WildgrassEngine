## Schooling (feature 33, step 6d''), as the reference's (its Zen Mode's
## rule): coming onto the field and at each end of turn, at level 20 or
## more with a quarter of its HP or more, the holder is in form 1 (a
## school), else in form 0. A change shows its banner, the new form, then
## "{pokemon} formed a school!" or "{pokemon} stopped schooling!" (59:1864,
## 59:1868; the reference points at lines file 18 doesn't have). Leaving
## the field, it is back in form 0, silently. Its Pokémon keeps its own
## form (`WgBattler.change_form()`).
extends WgAbilityEffect

## The lowest level it forms a school at.
const LEVEL := 20


func on_switch_event(battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who == holder and who != with:
		if holder.form != 0:
			_take(battle, 0)
	elif with == holder:
		_calibrate(battle)


func on_end_turn_event(battle: WgBattle) -> void:
	if holder.is_alive():
		_calibrate(battle)


## The form it should be in now.
func form_wanted() -> int:
	return 1 if holder.level >= LEVEL and holder.hp * 4 >= holder.max_hp else 0


func _calibrate(battle: WgBattle) -> void:
	var wanted := form_wanted()
	if wanted == holder.look_form():
		return
	show_banner(battle)
	_take(battle, wanted)
	battle.say(
		"wg.battle.schooling" if wanted == 1 else "wg.battle.schooling.ended",
		{"pokemon": holder.name()},
		holder
	)


## Takes `wanted`, the screen told (a `form` event).
func _take(battle: WgBattle, wanted: int) -> void:
	holder.change_form(wanted)
	battle.events.append(WgBattleEvent.of(&"form", holder))
