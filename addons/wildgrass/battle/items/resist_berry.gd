## The berries weakening a blow (held items, batch 1), as the reference's:
## Occa to Babiri and Roseli Berry, a super effective blow of their type on
## their holder, Chilan Berry any Normal blow. The berry is used up, then
## "The {item} weakened the damage to {pokemon}!" (19:219), before the HP
## fall; the damage × 0.5 (`mod3_multiplier`, the damage's last), × 0.25
## with Ripen. A substitute taking the blow eats it all the same. A foe
## with Unnerve or As One keeps it uneaten. Eaten through Pluck, Bug Bite
## or Fling, it does nothing.
##
## Why: Better than the reference: its Harvest eats the berry at once, for
## nothing, a slip; the berry waits for a blow.
extends "res://addons/wildgrass/battle/items/berry.gd"

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## The type of blow each weakens.
const TYPES: Dictionary[StringName, StringName] = {
	&"occa_berry": &"fire",
	&"passho_berry": &"water",
	&"wacan_berry": &"electric",
	&"rindo_berry": &"grass",
	&"yache_berry": &"ice",
	&"chople_berry": &"fighting",
	&"kebia_berry": &"poison",
	&"shuca_berry": &"ground",
	&"coba_berry": &"flying",
	&"payapa_berry": &"psychic",
	&"tanga_berry": &"bug",
	&"charti_berry": &"rock",
	&"kasib_berry": &"ghost",
	&"haban_berry": &"dragon",
	&"colbur_berry": &"dark",
	&"babiri_berry": &"steel",
	&"roseli_berry": &"fairy",
	&"chilan_berry": &"normal",
}
## The berries weakening a blow of their type however hard it hits.
const ANY_BLOW: Array[StringName] = [&"chilan_berry"]
## The damage, times this.
const FACTOR := 0.5
## The damage, times this with Ripen.
const RIPE_FACTOR := 0.25


func mod3_multiplier(
	_user: WgBattler, target: WgBattler, move: WgMove, effectiveness: float
) -> float:
	if target != holder or TYPES.get(name) != move.type:
		return 1.0
	if effectiveness <= 1.0 and name not in ANY_BLOW:
		return 1.0
	var berry := _BattleBag.item_of(current_battle, name)
	if berry == null or is_unnerved(current_battle):
		return 1.0
	_Items.use_up(current_battle, holder)
	tell_eaten(current_battle, berry)
	var words := {"pokemon": holder.name(), "item": _Items.item_name(current_battle, name)}
	current_battle.say("wg.battle.berry_weakened", words, holder)
	return RIPE_FACTOR if holder.ability == &"ripen" else FACTOR


## Eaten another way: nothing, as the reference's.
func eaten_by_force(_battle: WgBattle) -> bool:
	return true
