## Choice Band, Choice Specs, Choice Scarf, Assault Vest (feature 33, step
## 6f), as the reference's: one of the holder's stats × 1.5
## (`stat_modifier`, after its stage, kept on a critical hit). Their
## refusals (step 6fb): once the holder used a move since it came onto the
## field (its history's last move but Struggle, a move tried counted), a
## Choice item refuses it any other; Assault Vest refuses its status moves.
## A Dancer holder dancing another's move may dance a status one in an
## Assault Vest (design 41, batch 38). Chosen, the item's banner and "{pokemon} cannot use {move}!"
## (19:911-913); used anyway (a choice made before the item came): "{pokemon}
## used {move}!", "But it failed!".
extends WgItemEffect

const _Dancer := preload("res://addons/wildgrass/battle/abilities/dancer.gd")

## Each item's stat.
const STATS: Dictionary[StringName, StringName] = {
	&"choice_band": &"attack",
	&"choice_specs": &"special_attack",
	&"choice_scarf": &"speed",
	&"assault_vest": &"special_defense",
}
## Its stat, times this.
const FACTOR := 1.5


## True if `battler` is held to the move it used last since it came onto the
## field, not `move` (a Choice item, Gorilla Tactics).
static func locked_out(battler: WgBattler, move: WgMove) -> bool:
	if move.id == &"struggle":
		return false
	for index in range(battler.history.size() - 1, -1, -1):
		var used: WgMove = battler.history[index]["move"]
		if used.id != &"struggle":
			return battler.history[index]["turn"] > battler.came_out and used.id != move.id
	return false


func stat_modifier(stat: StringName) -> float:
	return FACTOR if STATS.get(name) == stat else 1.0


func on_move_disabled_check(
	_battle: WgBattle, user: WgBattler, move: WgMove
) -> Array[WgBattleEvent]:
	if user != holder or not _refuses(move):
		return []
	var banner := WgBattleEvent.of(&"item", holder)
	banner.what = name
	var words := WgBattleEvent.message(
		user.key("wg.battle.cannot_use"), {"pokemon": user.name(), "move": move.name}, user
	)
	return [banner, words]


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	if not _refuses(move):
		return &""
	battle.say("wg.battle.used", {"pokemon": user.name(), "move": move.name}, user)
	battle.say("wg.battle.failed")
	return PREVENT


func _refuses(move: WgMove) -> bool:
	if name == &"assault_vest":
		return move.category == WgMove.Category.STATUS and not _dancing()
	return locked_out(holder, move)


func _dancing() -> bool:
	var dancer := holder.ability_effect as _Dancer
	return dancer != null and dancer.dancing
