## Supreme Overlord: as its holder comes in with fainted Pokémon in its
## trainer's party, its banner and "{pokemon} gained strength from the
## fallen!" (66:1666); its moves then × 1.1 with one, × 1.2 with two… × 1.5
## with five or more, those that faint later not counted. The reference
## counts each time one fainted, brought back or not; the main games' wikis,
## those down.
extends WgAbilityEffect

const EACH := 0.1
const MOST := 5

## The fainted Pokémon counted as it came in.
var fallen := 0


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	fallen = 0
	for other: WgBattler in battle.sides[holder.side]:
		if (
			other.trainer_index == holder.trainer_index
			and not other.is_alive()
			and not other.pokemon.is_egg()
		):
			fallen = mini(fallen + 1, MOST)
	if fallen == 0:
		return
	show_banner(battle)
	battle.say("wg.battle.supreme_overlord", {"pokemon": holder.name()}, holder)


func base_power_multiplier(
	user: WgBattler, _target: WgBattler, _move: WgMove, _power: int
) -> float:
	return 1.0 + EACH * fallen if user == holder else 1.0
