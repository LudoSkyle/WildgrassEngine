## `perish_song` (design 39): Perish Song, as the reference's: every
## Pokémon on the field, its user too (its targets, `all_pokemon`;
## `effects/perish_song.gd`), but one
## whose ability keeps sound moves off (Soundproof; never its user), "All
## Pokémon that hear the song will faint in three turns!". "But it failed!"
## when one of them, or its user, has a count already.
extends WgMoveProcedure

const _PerishSong := preload("res://addons/wildgrass/battle/effects/perish_song.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.any(func(target: WgBattler) -> bool: return target.effect(&"perish_song") != null):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		target.add_effect(_PerishSong.new())
	battle.say("wg.battle.perish_song")
	return true
