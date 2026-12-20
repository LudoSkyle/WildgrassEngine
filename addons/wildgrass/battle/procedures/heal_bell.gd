## `heal_bell` (feature 33, step 5d): Heal Bell and Aromatherapy cure the
## status of each Pokémon of their user's party able to fight, on the
## field or not, but one on the field the move did not reach (Heal
## Bell on Soundproof: its banner, "It doesn't affect {pokemon}...",
## 19:210, before); Refresh its user's poison, burn or paralysis, as the
## main games (the reference: any status). Each cure said; none: "But it
## had no effect!".
## Why: As the main games, not the reference: Bulbapedia's and Pokémon
## Wiki's Heal Bell leaves a Soundproof Pokémon on the field uncured (the
## reference says so, then cures it all the same); its user always cured,
## as Bulbapedia's (from Gen VIII) and Poképédia's; Soundproof keeps off
## sound moves only, Aromatherapy not one, as both wikis list them.
extends WgMoveProcedure

## The statuses Refresh cures.
const REFRESHED: Array[StringName] = [&"poison", &"toxic", &"burn", &"paralysis"]


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var party: Array[WgBattler] = [user]
	if move.id != &"refresh":
		party.assign(battle.sides[user.side])
	var cured := false
	for battler in party:
		if (
			not battler.is_alive()
			or (battler.on_field() and battler not in targets)
			or battler.status.is_empty()
			or (move.id == &"refresh" and not battler.status in REFRESHED)
		):
			continue
		battle.cure(battler, true)
		cured = true
	if not cured:
		battle.say("wg.battle.no_effect_at_all")
	return true
