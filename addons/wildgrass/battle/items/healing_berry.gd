## The healing berries (design 39), as the reference's: once a blow of
## another's move (not Pluck's) or a turn's end leaves its holder, standing,
## at `trigger()` of its max HP or less, it eats its berry: its HP back,
## "{pokemon} restored its health using its {item}!" (19:914), through
## `heal()` of `battle_health.gd` (under Heal Block, "{pokemon} was
## prevented from healing due to Heal Block!", no HP, the berry still
## eaten). Then the berry is used up; one of `FLAVORS` confuses a holder
## whose nature dislikes its flavor; its effects are told it ate it
## (`on_berry_eaten`: Cheek Pouch). No banner. A foe with Unnerve or As One
## on the field keeps it uneaten; Ripen doubles what it gives (Enigma
## Berry's too, as the main games). A berry the game does not list stays
## held.
extends WgItemEffect

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")

## The HP each gives: a number, or a part of its holder's max HP
## (`part`: 4, a quarter).
const HEALS: Dictionary[StringName, Dictionary] = {
	&"oran_berry": {"hp": 10},
	&"berry_juice": {"hp": 20},
	&"sitrus_berry": {"part": 4},
	&"figy_berry": {"part": 3},
	&"wiki_berry": {"part": 3},
	&"mago_berry": {"part": 3},
	&"aguav_berry": {"part": 3},
	&"iapapa_berry": {"part": 3},
	&"enigma_berry": {"part": 4},
}
## The berries confusing a holder that dislikes their flavor: eaten at a
## quarter of its HP (a half with Gluttony), as the reference's.
const FLAVORS: Dictionary[StringName, StringName] = {
	&"figy_berry": &"spicy",
	&"wiki_berry": &"dry",
	&"mago_berry": &"sweet",
	&"aguav_berry": &"bitter",
	&"iapapa_berry": &"sour",
}
## The foes' abilities keeping it uneaten, as the reference's.
const UNNERVING: Array[StringName] = [&"unnerve", &"as_one"]


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, _launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or move.effect == &"pluck":
		return
	_eaten_if_low(battle)


func on_end_turn_event(battle: WgBattle) -> void:
	_eaten_if_low(battle)


func harvested(battle: WgBattle) -> void:
	_eaten_if_low(battle)


## The HP rate at or below which it is eaten.
func trigger() -> float:
	if name in FLAVORS:
		return 0.5 if holder.ability == &"gluttony" else 0.25
	return 0.5


## The HP it gives its holder (`heal()` gives at least 1); twice with
## Ripen.
func healed() -> int:
	var heal: Dictionary = HEALS.get(name, {})
	var times := 2 if holder.ability == &"ripen" else 1
	if not heal.has("part"):
		return int(heal.get("hp", 0)) * times
	@warning_ignore("integer_division")
	return holder.max_hp * times / int(heal["part"])


func _eaten_if_low(battle: WgBattle) -> void:
	if float(holder.hp) / holder.max_hp <= trigger():
		eat(battle)


## Its holder eats it, unless a foe unnerves it.
func eat(battle: WgBattle) -> void:
	for foe in battle.foes_of(holder):
		if foe.ability in UNNERVING:
			return
	var berry := _BattleBag.item_of(battle, name)
	if berry == null:
		return
	_eaten(battle)
	holder.ate_berry = true
	for effect in battle.each_effects([holder]):
		effect.on_berry_eaten(battle, holder, berry)


## Eaten through Pluck or Bug Bite, its holder the user, as the
## reference's: whatever its HP, Unnerve or not.
func eaten_by_force(battle: WgBattle) -> bool:
	_eaten(battle)
	return true


## Its HP, then the berry used up if its holder holds one (the
## reference's, a plucker's own too), then its flavor.
func _eaten(battle: WgBattle) -> void:
	var eater := holder
	if _BattleHealth.heal(battle, eater, healed(), "") > 0:
		var words := {"pokemon": eater.name(), "item": _Items.item_name(battle, name)}
		battle.say("wg.battle.restored_with_item", words, eater)
	var flavor: StringName = FLAVORS.get(name, &"")
	if eater.held_item == name:
		_Items.use_up(battle, eater)
	if not flavor.is_empty() and eater.pokemon.nature_data().disliked_flavor == flavor:
		_BattleStatuses.give_status(battle, eater, &"confusion", eater)
