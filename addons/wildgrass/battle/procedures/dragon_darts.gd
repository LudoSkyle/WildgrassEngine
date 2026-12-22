## `dragon_darts`: `basic`, two darts. With several Pokémon on a side, one on
## the target and one on an ally next to it (drawn if it has two); both on
## the one left if the other is missed, immune or protected. Both on the
## target alone in a single battle, on its user's own ally, or on a target
## drawing the moves to itself (Follow Me). Then "Hit {count} time(s)!".
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
const DARTS := 2


func _init() -> void:
	goes_past_dolls = true
	strikes_many = true


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var aimed: Array[WgBattler] = [targets[0]]
	var other := _other(battle, user, targets[0])
	if other != null:
		aimed.append(other)
	return super(battle, user, move, aimed)


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.category == WgMove.Category.STATUS:
		return true
	var count := 0
	for dart in DARTS:
		var target := targets[dart % targets.size()]
		if not user.is_alive() or not target.is_alive():
			continue
		count += 1
		if count > 1:
			var struck_next: Array[WgBattler] = [target]
			animate(battle, user, move, struck_next)
		var critical := is_critical(battle, user, target, move)
		var dealt := damage_of(battle, user, target, move, critical)
		_BattleFormulas.hurt_by_move(
			battle,
			user,
			move,
			target,
			dealt,
			critical,
			effectiveness_of(battle, user, target, move),
			targets.size() > 1 or dart == DARTS - 1 or dealt >= target.hp
		)
	battle.say("wg.battle.hit_times", {"count": count, "plural": count != 1})
	return user.is_alive()


## The ally of `target` its second dart is for; null if none.
static func _other(battle: WgBattle, user: WgBattler, target: WgBattler) -> WgBattler:
	if target.side == user.side or target.effect(&"center_of_attention") != null:
		return null
	var allies := _BattleTargets.near(target, _BattleTargets.allies_of(battle, target))
	if allies.size() > 1:
		return allies[battle.random.randi_range(0, allies.size() - 1)]
	return allies[0] if not allies.is_empty() else null
