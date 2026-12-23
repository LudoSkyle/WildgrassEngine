## Electromorphosis and Wind Power: another's move hitting its holder, any
## or one of the wind, gives it a charge (`effects/charge.gd`) that lasts till
## it has used an Electric move, as the main games (the reference: a turn or
## two): its banner, then "Being hit by {move} charged {pokemon} with power!"
## (66:1614), said again with one already, and as it faints. Wind Power too as
## a Tailwind rises on its side, not as it comes in on one.
extends WgAbilityEffect

const _Charge := preload("res://addons/wildgrass/battle/effects/charge.gd")
const _Tailwind := preload("res://addons/wildgrass/battle/effects/tailwind.gd")

## The Tailwind it has felt.
var _felt: WeakRef


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if name == &"wind_power" and not move.has_flag(&"wind"):
		return
	_charge(battle, move)


func on_post_damage_death(
	battle: WgBattle, target: WgBattler, lost: int, launcher: WgBattler, move: WgMove
) -> void:
	on_post_damage(battle, target, lost, launcher, move)


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with == holder:
		_felt = weakref(_Tailwind.risen(battle, holder.side))


func on_post_action_event(battle: WgBattle) -> void:
	if name != &"wind_power" or not holder.is_alive():
		return
	var tailwind := _Tailwind.risen(battle, holder.side)
	if tailwind == null or (_felt != null and _felt.get_ref() == tailwind):
		return
	_felt = weakref(tailwind)
	if battle.moves != null and battle.moves.has(&"tailwind"):
		_charge(battle, battle.moves.find(&"tailwind"))


func _charge(battle: WgBattle, move: WgMove) -> void:
	show_banner(battle)
	battle.say("wg.battle.charged_up", {"pokemon": holder.name(), "move": move.name}, holder)
	if not holder.is_alive():
		return
	var last := holder.effect(&"charge")
	if last != null:
		last.kill()
	holder.add_effect(_Charge.new(holder))
