## `heal_bell` (feature 33, step 5d): Heal Bell and Aromatherapy cure the
## status of each Pokémon of their user's party able to fight, on the
## field or not; Refresh its user's poison, burn or paralysis, as the main
## games (the reference: any status). Each cure said; none: "But it had no
## effect!".
extends WgMoveProcedure

## The statuses Refresh cures.
const REFRESHED: Array[StringName] = [&"poison", &"toxic", &"burn", &"paralysis"]


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var party: Array[WgBattler] = [user]
	if move.id != &"refresh":
		party.assign(battle.sides[user.side])
	var cured := false
	for battler in party:
		if (
			not battler.is_alive()
			or battler.status.is_empty()
			or (move.id == &"refresh" and not battler.status in REFRESHED)
		):
			continue
		battle.cure(battler, true)
		cured = true
	if not cured:
		battle.say("wg.battle.no_effect_at_all")
	return true
