## Gorilla Tactics, as the reference's: the holder's Attack × 1.5
## (`stat_modifier`, with a Choice Band's), and once it used a move since it
## came onto the field, any other but Struggle refused, as a Choice item
## (`locked_out()` of `choice_item.gd`). Chosen, its banner and "{pokemon}
## cannot use {move}!" (19:911); used anyway: "{pokemon} used {move}!", "But
## it failed!".
extends WgAbilityEffect

const _ChoiceItem := preload("res://addons/wildgrass/battle/items/choice_item.gd")

const FACTOR := 1.5


func stat_modifier(stat: StringName) -> float:
	return FACTOR if stat == &"attack" else 1.0


func on_move_disabled_check(
	_battle: WgBattle, user: WgBattler, move: WgMove
) -> Array[WgBattleEvent]:
	if user != holder or not _ChoiceItem.locked_out(holder, move):
		return []
	var banner := WgBattleEvent.of(&"ability", holder)
	banner.what = name
	var words := WgBattleEvent.message(
		user.key("wg.battle.cannot_use"), {"pokemon": user.name(), "move": move.name}, user
	)
	return [banner, words]


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	if user != holder or not _ChoiceItem.locked_out(holder, move):
		return &""
	battle.say("wg.battle.used", {"pokemon": user.name(), "move": move.name}, user)
	battle.say("wg.battle.failed")
	return PREVENT
