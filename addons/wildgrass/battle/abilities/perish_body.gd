## Perish Body, as the reference's: another's contact move hitting its
## holder, still standing: its banner, "All Pokémon that hear the song will
## faint in three turns!" (18:125), and both are counted down as by Perish
## Song (`effects/perish_song.gd`). Nothing when one of them is already.
extends WgAbilityEffect

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _PerishSong := preload("res://addons/wildgrass/battle/effects/perish_song.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if not _BattleField.makes_contact(launcher, move):
		return
	if holder.effect(&"perish_song") != null or launcher.effect(&"perish_song") != null:
		return
	show_banner(battle)
	battle.say("wg.battle.perish_song")
	holder.add_effect(_PerishSong.new())
	if launcher.is_alive():
		launcher.add_effect(_PerishSong.new())
