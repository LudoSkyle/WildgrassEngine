## The pinch berries (held items, batch 2), as the reference's: once a
## blow of another's move (not Pluck's) or a turn's end leaves its holder,
## standing, at a quarter of its max HP or less (a half with Gluttony), it
## eats its berry, then: Liechi, Ganlon, Salac, Petaya and Apicot Berry
## raise a stat a stage, Starf Berry one drawn of the seven (`STARF`), a
## stage too, Ripen doubling it; Lansat Berry gives its holder a critical
## stage +2 while it stays out (none if it has it already), "{pokemon}
## used the {item} to get pumped!" (19:1007); Micle Berry, "{pokemon}
## boosted the accuracy of its next move using its {item}!" (19:1034),
## then its next move 1.2 times as sure (`micle_accuracy.gd`). The berry
## is used up first, the stat or the words after. No banner. A foe with
## Unnerve or As One keeps it uneaten; eaten through Pluck, Bug Bite or
## Fling, it acts on its eater whatever its HP.
extends "res://addons/wildgrass/battle/items/berry.gd"

const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _Lansat := preload("res://addons/wildgrass/battle/effects/lansat_critical.gd")
const _Micle := preload("res://addons/wildgrass/battle/effects/micle_accuracy.gd")

## The stat each raises.
const STATS: Dictionary[StringName, StringName] = {
	&"liechi_berry": &"attack",
	&"ganlon_berry": &"defense",
	&"salac_berry": &"speed",
	&"petaya_berry": &"special_attack",
	&"apicot_berry": &"special_defense",
}
## The stats Starf Berry draws from, as the reference's.
const STARF: Array[StringName] = [
	&"attack", &"defense", &"speed", &"special_defense", &"special_attack", &"evasion", &"accuracy"
]
const STARF_BERRY := &"starf_berry"
const LANSAT_BERRY := &"lansat_berry"
const MICLE_BERRY := &"micle_berry"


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


## Eaten through Pluck, Bug Bite or Fling, its holder the eater, as the
## reference's: whatever its HP, Unnerve or not.
func eaten_by_force(battle: WgBattle) -> bool:
	if not _boosted():
		_eaten(battle)
	return true


## The HP rate at or below which it is eaten.
func trigger() -> float:
	return 0.5 if holder.ability == &"gluttony" else 0.25


func _eaten_if_low(battle: WgBattle) -> void:
	if not holder.is_alive() or float(holder.hp) / holder.max_hp > trigger():
		return
	if _boosted() or is_unnerved(battle):
		return
	if _BattleBag.item_of(battle, name) == null:
		return
	_eaten(battle)
	tell_eaten(battle, _BattleBag.item_of(battle, name))


## True for Lansat Berry on a holder that has its stage already.
func _boosted() -> bool:
	return name == LANSAT_BERRY and holder.effect(_Lansat.NAME) != null


## The berry used up if its holder holds one (a plucker's own too, as the
## reference's), then what it gives.
func _eaten(battle: WgBattle) -> void:
	var eater := holder
	var words := {"pokemon": eater.name(), "item": _Items.item_name(battle, name)}
	if name == MICLE_BERRY:
		battle.say("wg.battle.micle_berry", words, eater)
		var aimed := eater.effect(_Micle.NAME)
		if aimed != null:
			aimed.kill()
		eater.add_effect(_Micle.new(eater))
	if eater.held_item == name:
		_Items.use_up(battle, eater)
	if name == LANSAT_BERRY:
		eater.add_effect(_Lansat.new(eater))
		battle.say("wg.battle.pumped", words, eater)
	var stat: StringName = STATS.get(name, &"")
	if name == STARF_BERRY:
		stat = STARF[battle.random.randi_range(0, STARF.size() - 1)]
	if not stat.is_empty():
		var stages := 2 if eater.ability == &"ripen" else 1
		_BattleStatuses.change_stage(battle, eater, stat, stages, eater)
