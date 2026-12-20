## Healing Wish's and Lunar Dance's gift on a place (design 41, batch 27),
## as the reference's: the next Pokémon to come there, whatever its HP,
## "The healing wish came true for {pokemon}!" (19:697), or "{pokemon}
## became cloaked in mystical moonlight!" (19:694), gets back all its HP
## and is cured of its status; from Lunar Dance, its moves' PP too. Then
## it is gone.
extends WgBattleEffect

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")

## The words of each move's gift.
const WORDS: Dictionary[StringName, String] = {
	&"healing_wish": "wg.battle.healing_wish",
	&"lunar_dance": "wg.battle.lunar_dance",
}

var side := 0
var position := 0


func _init(effect_name: StringName, battler: WgBattler) -> void:
	name = effect_name
	side = battler.side
	position = battler.position


func on_switch_event(battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who == with or with.side != side or with.position != position:
		return
	battle.place_effects_at(side, position).erase(self)
	battle.say(WORDS[name], {"pokemon": with.name()}, with)
	_BattleHealth.heal_or_say_full(battle, with, with.max_hp)
	battle.cure(with, true)
	if name == &"lunar_dance":
		for slot in with.moves:
			slot.pp = slot.max_pp
