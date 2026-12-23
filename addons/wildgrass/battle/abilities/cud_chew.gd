## Cud Chew, as the main games: the last berry its holder ate (its own,
## Pluck's or one flung at it), it eats again at the end of the next turn,
## held or not by then: its banner, then the berry's effect (`eat()` of
## `battle_items.gd`). Not a third time; not once it left the field.
extends WgAbilityEffect

const _BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")

## The berry to eat again (null: none), and the turn it was eaten.
var _berry: WgItem
var _eaten_on := 0
## True while it eats it again.
var _chewing := false


func on_berry_eaten(battle: WgBattle, _eater: WgBattler, berry: WgItem) -> void:
	if not _chewing:
		_berry = berry
		_eaten_on = battle.turn


func on_switch_event(_battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who == holder and who != with:
		_berry = null


func on_end_turn_event(battle: WgBattle) -> void:
	if _berry == null or battle.turn <= _eaten_on or not holder.is_alive():
		return
	var berry := _berry
	_berry = null
	show_banner(battle)
	_chewing = true
	_BattleItems.eat(battle, holder, berry)
	_chewing = false
