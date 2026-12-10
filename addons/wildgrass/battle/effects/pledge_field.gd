## What two Pledges joined leave on a side (feature 33, step 8) for 4 turns,
## counting the turn it comes, as the reference's: a rainbow (the added
## effects of its side's moves twice as likely, but a flinch), a sea of
## fire (at each end of turn, each of its side's Pokémon but a Fire type
## loses 1/8 of its max HP, at least 1; not a Magic Guard), a swamp (its
## side's Speed × 1/4). Its words as it comes and as it ends, by side.
extends WgBattleEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
## Its turns.
const TURNS := 4

## Its side: 0 the player's, 1 the foe's.
var side := 0


func _init(field: StringName, on_side: int) -> void:
	name = field
	side = on_side
	counter = TURNS


## Its words as it comes.
func said_coming() -> String:
	return "wg.battle.%s%s" % [name, "" if side == 0 else ".foe"]


func effect_chance_modifier(move: WgMove) -> float:
	if name != &"rainbow":
		return 1.0
	for given: Dictionary in move.statuses:
		if StringName(str(given.get("status", ""))) == &"flinch":
			return 1.0
	return 2.0


func stat_modifier(stat: StringName) -> float:
	return 0.25 if name == &"swamp" and stat == &"speed" else 1.0


func on_end_turn_event(battle: WgBattle) -> void:
	if name != &"sea_of_fire":
		return
	for battler in battle.fighting():
		if (
			battler.side != side
			or battler.has_type(&"fire")
			or not _BattleAbilities.hurt_indirectly(battler)
		):
			continue
		@warning_ignore("integer_division")
		battle.hurt(battler, maxi(battler.max_hp / 8, 1))
		battle.say("wg.battle.sea_of_fire.hurt", {"pokemon": battler.name()}, battler)


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.%s.ended%s" % [name, "" if side == 0 else ".foe"])
