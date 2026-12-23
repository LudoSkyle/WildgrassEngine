## `recoil` (feature 33): `basic`, then its user loses the damage it dealt
## each target / its factor (the `battle` config's `recoil_factors`, else
## `recoil_factor`), at least 1; none after a blow a doll took, as the
## reference's (`RECOIL_FROM_A_DOLL` of the formulas). One of `HALF_MAX_HP`
## (Mind Blown, Steel Beam) costs its user half its max HP, rounded up,
## whether it hits or not; one of `STOPPED_BY_DAMP` (Mind Blown alone)
## fails with a Pokémon of Damp on the field, as the main games:
## the first one's banner, then "But it failed!", as the reference's.
## Striking twice (Parental Bond), its user loses it once, for both blows,
## after the second; the second not coming, after the move.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
## The moves whose user loses half its max HP, hit or missed.
const HALF_MAX_HP: Array[StringName] = [&"mind_blown", &"steel_beam"]
## The moves a Pokémon of Damp keeps from being used.
const STOPPED_BY_DAMP: Array[StringName] = [&"mind_blown"]

## The damage of a first blow whose recoil waits for the second; 0 between
## moves.
var _kept := 0


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if move.id in STOPPED_BY_DAMP:
		var damp := _damp_holder(battle, _BattleAbilities.breaks_the_mold(battle, user))
		if damp != null:
			var banner := WgBattleEvent.of(&"ability", damp)
			banner.what = &"damp"
			battle.events.append(banner)
			battle.say("wg.battle.failed")
			return false
	var used := super(battle, user, move, targets)
	if _kept > 0:
		_recoil(battle, user, move, _kept)
		_kept = 0
	return used


## The first Pokémon of Damp on the field (the player's side first, by
## place), as the reference's; null if none. Its ability `ignored` (a mold
## breaker's move), only one its Ability Shield keeps.
static func _damp_holder(battle: WgBattle, ignored: bool) -> WgBattler:
	for battler in battle.fighting():
		if battler.ability != &"damp":
			continue
		if not ignored or _BattleAbilities.shielded(battle, battler):
			return battler
	return null


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.category == WgMove.Category.STATUS:
		return true
	var landed := false
	for target in targets:
		if not target.is_alive():
			continue
		var dealt := hit(battle, user, move, target)
		landed = true
		if move.id in HALF_MAX_HP:
			continue
		if _BattleFormulas.doll_took(battle) and not _BattleFormulas.RECOIL_FROM_A_DOLL:
			continue
		dealt = _BattleFormulas.dealt_for(battle, dealt, true) + _kept
		_kept = 0
		if struck < strikes - 1:
			_kept = dealt
			continue
		_recoil(battle, user, move, dealt)
	if landed and move.id in HALF_MAX_HP:
		_half_lost(battle, user)
	return landed


func on_failure(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler], reason: StringName
) -> void:
	if move.id in HALF_MAX_HP and reason not in [&"no_target", &"usable_by_user"]:
		_half_lost(battle, user)


## `user` loses `dealt` / the move's recoil factor.
func _recoil(battle: WgBattle, user: WgBattler, move: WgMove, dealt: int) -> void:
	_BattleHealth.recoil(
		battle,
		user,
		dealt,
		battle.config.recoil_factors.get(String(move.id), battle.config.recoil_factor)
	)


## Its user loses half its max HP, rounded up, with no words; not a Magic
## Guard.
static func _half_lost(battle: WgBattle, user: WgBattler) -> void:
	if user.is_alive() and _BattleAbilities.hurt_indirectly(user):
		@warning_ignore("integer_division")
		battle.hurt(user, (user.max_hp + 1) / 2)
