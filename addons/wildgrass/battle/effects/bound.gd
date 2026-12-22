## Its holder bound by `move` of `user` (feature 33, step 5c: Wrap, Fire
## Spin…): at each end of turn it loses 1/8 of its max HP (the `battle`
## config's `bind_part`; its user holding a Binding Band, 1/6:
## `binding_band_part`), "{pokemon} is hurt by Wrap!"; it can neither run
## away nor switch out, "{pokemon} can't escape!". Its turns over: "{pokemon}
## was freed from Wrap!". It ends, silently, once its user leaves the field.
extends WgBattleEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

var move: WgMove
var user: WgBattler:
	get:
		return _user.get_ref() as WgBattler if _user != null else null

var _user: WeakRef


func _init(by: WgBattler, used: WgMove, turns: int) -> void:
	name = &"bind"
	_user = weakref(by)
	move = used
	counter = turns


func rapid_spin_affected() -> bool:
	return true


func is_dead() -> bool:
	return super() or user == null or not user.on_field() or not user.is_alive()


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive() or not _BattleAbilities.hurt_indirectly(holder):
		return
	battle.say("wg.battle.hurt_by", {"pokemon": holder.name(), "move": move.name}, holder)
	@warning_ignore("integer_division")
	var part := battle.config.bind_part
	if user != null and user.active_item(battle) == &"binding_band":
		part = battle.config.binding_band_part
	battle.hurt(holder, maxi(holder.max_hp / part, 1))


func escape_refusal(battle: WgBattle, battler: WgBattler, _running: bool) -> bool:
	if battler != holder:
		return false
	battle.say("wg.battle.cant_escape", {"pokemon": battler.name()}, battler)
	return true


func on_delete(battle: WgBattle) -> void:
	# Its user gone: it ends silently.
	if user != null and user.on_field():
		battle.say("wg.battle.freed", {"pokemon": holder.name(), "move": move.name}, holder)
