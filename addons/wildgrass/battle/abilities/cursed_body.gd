## Cursed Body (feature 33, step 6f), as the reference's but on any move,
## contact or not, as the main games: a move of another that hit the
## holder, the holder still standing, its user standing and without a
## move disabled, 3 times in 10: the holder's banner, that move disabled
## for 4 turns (Disable's effect) and "{pokemon}'s {move} was disabled!"
## (19:592-594). Not Struggle. Nothing on a user under an Aroma Veil, its
## own or an ally's, as the main games (design 39).
extends WgAbilityEffect

const _BattleMental := preload("res://addons/wildgrass/battle/battle_mental.gd")
const _Disable := preload("res://addons/wildgrass/battle/effects/disable.gd")


func on_post_damage(
	battle: WgBattle, target: WgBattler, _lost: int, launcher: WgBattler, move: WgMove
) -> void:
	if target != holder or launcher == null or launcher == holder or move == null:
		return
	if move.id == &"struggle" or not launcher.is_alive() or launcher.effect(&"disable") != null:
		return
	if _BattleMental.veil_of(battle, launcher) != null:
		return
	if battle.random.randi_range(0, 99) >= 30:
		return
	show_banner(battle)
	launcher.add_effect(_Disable.new(move))
	battle.say("wg.battle.disabled", {"pokemon": launcher.name(), "move": move.name}, launcher)
