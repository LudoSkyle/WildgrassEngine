## Wish's heal on a place (design 41, batch 27), as the reference's: at the
## end of the turn after the one it was made, whoever stands there, alive,
## gets back half its wisher's max HP as it was then, "{pokemon}'s wish
## came true!" (19:700), the wisher named; at full HP, "{pokemon}'s HP is
## full!" (`heal_or_say_full()`).
extends WgBattleEffect

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")

## The turns it lasts, the end of the turn it came included.
const TURNS := 2

var side := 0
var position := 0
var wisher: WgBattler
var amount := 0


func _init(battler: WgBattler) -> void:
	name = &"wish"
	counter = TURNS
	side = battler.side
	position = battler.position
	wisher = battler
	@warning_ignore("integer_division")
	amount = battler.max_hp / 2


func on_delete(battle: WgBattle) -> void:
	var target := battle.active(side, position)
	if target == null or not target.is_alive():
		return
	if _BattleHealth.heal_or_say_full(battle, target, amount, "") > 0:
		battle.say("wg.battle.wish", {"pokemon": wisher.name()}, wisher)
