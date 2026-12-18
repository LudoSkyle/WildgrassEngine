## Safeguard (design 39): on a side for 5 turns, no status or confusion
## given to a Pokémon on it but by itself, as the reference's: a foe's, an
## ally's, or one with no launcher (Toxic Spikes, Baton Pass's confusion)
## is kept off, "{pokemon} is protected by Safeguard!" for a status move
## or none, as the terrains' (`give_status()`). Yawn's sleep, once due,
## goes through; an Infiltrator goes past it, its banner shown. Its words
## as it ends.
## Why: Better than the reference: a flinch goes through, as the main
## games; Poképédia's Safeguard keeps off the major statuses, the Pokémon
## fandom wiki's the five status conditions, neither a flinch. The
## reference's keeps it off.
extends WgBattleEffect

const _Drowsiness := preload("res://addons/wildgrass/battle/effects/drowsiness.gd")

## Its side: 0 the player's, 1 the foe's.
var side := 0


func _init(on_side: int) -> void:
	name = &"safeguard"
	side = on_side
	counter = 5


## Court Change took it across.
func on_side_swap(to: int) -> void:
	side = to


func on_status_prevention(
	battle: WgBattle, target: WgBattler, status: StringName, launcher: WgBattler, move: WgMove
) -> StringName:
	# Asked only for a Pokémon on its side (`each_effects()`).
	if target == launcher or status == &"flinch":
		return &""
	var drowsy := target.effect(&"drowsiness") as _Drowsiness
	if status == &"sleep" and drowsy != null and drowsy.due:
		return &""
	if launcher != null and launcher.ability == &"infiltrator":
		var banner := WgBattleEvent.of(&"ability", launcher)
		banner.what = launcher.ability
		battle.events.append(banner)
		return &""
	if move == null or move.category == WgMove.Category.STATUS:
		battle.say("wg.battle.safeguard.protected", {"pokemon": target.name()}, target)
	return PREVENT


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.safeguard.ended" + ("" if side == 0 else ".foe"))
