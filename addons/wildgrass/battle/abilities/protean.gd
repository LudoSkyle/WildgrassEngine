## Protean (feature 33, step 6e'''b) and Libero, as the reference's: before the
## accuracy of each of its moves but `UNCHANGED`'s, the holder takes the
## move's type as played (Weather Ball's, Liquid Voice's) as its only
## type, unless it already has that one alone: its banner, then
## "{pokemon} transformed into the {type} type!" (19:899-901). A typeless
## move changes nothing. Leaving the field, its types are its form's again
## (`enter()` of `battle_field.gd`). Once each time it comes in with the
## `rules` config's `protean_once`.
extends WgAbilityEffect

## The procedures whose moves leave its type: a move calling another (that
## one changes it). Struggle, typeless, changes nothing.
const UNCHANGED: Array[StringName] = [&"mirror_move"]

## True once it acted since its holder came in.
var _acted := false


func on_switch_event(_battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with == holder:
		_acted = false


func on_pre_accuracy_check(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> void:
	if user != holder or move.effect in UNCHANGED or move.type.is_empty():
		return
	if holder.types.size() == 1 and holder.types[0] == move.type:
		return
	if _acted and battle.rules.protean_once:
		return
	_acted = true
	show_banner(battle)
	holder.set_types([move.type])
	var found := battle.types.find(move.type) if battle.types != null else null
	battle.say(
		"wg.battle.protean",
		{"pokemon": holder.name(), "type": found.name if found != null else String(move.type)},
		holder
	)
