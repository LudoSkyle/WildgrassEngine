## Trace (feature 33, step 6e'''b), as the reference's: as the holder
## comes onto the field, a foe on it whose ability can be copied (not one
## of `UNCOPIABLE`) gives it: the holder's banner, the new ability's,
## "It traced {pokemon}'s {ability}!" by the foe's side (19:381-383),
## then the new ability comes in as on entering (`change_ability()` of
## `battle_abilities.gd`). One foe drawn among several (none drawn with
## one: `randi_range(0, 0)` keeps the draws as they are); no foe to copy:
## nothing, and no new try. Its Pokémon keeps Trace, taken back as it
## leaves the field, as the reference's.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## The abilities Trace can't copy, as the reference's.
const UNCOPIABLE: Array[StringName] = [
	&"trace",
	&"battle_bond",
	&"schooling",
	&"wonder_guard",
	&"illusion",
	&"imposter",
	&"forecast",
	&"flower_gift",
	&"zen_mode",
	&"multitype",
	&"stance_change",
	&"comatose",
	&"shields_down",
	&"disguise",
	&"rks_system",
	&"power_construct",
	&"power_of_alchemy",
	&"receiver",
	&"ice_face",
	&"gulp_missile",
	&"neutralizing_gas",
	&"hunger_switch",
]


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder or _BattleAbilities.shielded(battle, holder):
		return
	var foes := battle.foes_of(holder).filter(
		func(foe: WgBattler) -> bool:
			return not foe.ability.is_empty() and not foe.ability in UNCOPIABLE
	)
	if foes.is_empty():
		return
	var foe: WgBattler = foes[battle.random.randi_range(0, foes.size() - 1)]
	show_banner(battle)
	var banner := WgBattleEvent.of(&"ability", holder)
	banner.what = foe.ability
	battle.events.append(banner)
	battle.say(
		"wg.battle.traced",
		{"pokemon": foe.name(), "ability": _BattleAbilities.ability_name(battle, foe.ability)},
		foe
	)
	_BattleAbilities.change_ability(battle, holder, foe.ability)
