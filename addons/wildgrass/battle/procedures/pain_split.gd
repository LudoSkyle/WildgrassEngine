## `pain_split` (design 41, batch 29): Pain Split, as the reference's:
## "The battlers shared their pain!", then its user and its targets each
## have the HP they share on average, rounded down: one above it loses the
## rest, unsaid; one below gets it back, "{pokemon}'s HP was restored."
## (Heal Block's words under it). A target behind a doll counts its doll's
## HP, and its doll is set to that (at most a quarter of its holder's max HP).
## Why: Better than the reference: its user's own doll is left out, as a
## move never meets its user's doll; the reference counts it too.
extends WgMoveProcedure

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
## A doll's first HP: this part of its holder's max HP.
const DOLL_PART := 4


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var sharing: Array[WgBattler] = [user]
	sharing.append_array(targets)
	var total := 0
	for battler in sharing:
		var doll := _doll(user, battler, move)
		total += doll.hp if doll != null else battler.hp
	@warning_ignore("integer_division")
	var shared := total / sharing.size()
	battle.say("wg.battle.pain_split")
	for battler in sharing:
		var doll := _doll(user, battler, move)
		if doll != null:
			@warning_ignore("integer_division")
			doll.hp = mini(shared, battler.max_hp / DOLL_PART)
		elif shared > battler.hp:
			_BattleHealth.heal(battle, battler, shared - battler.hp)
		else:
			battle.hurt(battler, battler.hp - shared)
	return true


## The doll of `battler` `move` of `user` meets; null if none.
static func _doll(user: WgBattler, battler: WgBattler, move: WgMove) -> _Substitute:
	return (
		battler.effect(&"substitute") as _Substitute
		if _Substitute.meets(user, battler, move)
		else null
	)
