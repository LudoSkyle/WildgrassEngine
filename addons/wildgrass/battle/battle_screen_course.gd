## The battle screen's course (`WgBattleScreen.run()` and `_end()`): out
## of black, the battle played turn by turn, each choice asked, to its
## end; then the words of a battle lost, a caught Pokémon's welcome, the
## screen fading out. Takes the screen.
extends RefCounted

const _ScreenParty := preload("res://addons/wildgrass/battle/battle_screen_party.gd")
const _ScreenWelcome := preload("res://addons/wildgrass/battle/battle_screen_welcome.gd")
const _ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")
const _ScreenChoice := preload("res://addons/wildgrass/battle/battle_screen_choice.gd")
const _ScreenIntro := preload("res://addons/wildgrass/battle/battle_screen_intro.gd")
const _ScreenSafari := preload("res://addons/wildgrass/battle/battle_screen_safari.gd")


## Plays `screen`'s battle to its end; its result (`won`, `lost`, `fled`,
## `caught`, `blown_away`, `foe_fled`); the screen freed first, none.
static func run(screen: WgBattleScreen) -> StringName:
	var battle := screen.battle
	# Started as the screen runs, its words played once out of black: what
	# watches the battle finds its Pokémon out from the start.
	var started := battle.start()
	await _ScreenIntro.fade(screen)
	await screen._play(started)
	while not battle.is_over() and not screen._freed:
		var kind: StringName = battle.needs()["kind"]
		if kind == &"replace":
			await _ScreenParty.replace(screen)
		elif kind == &"revive":
			await _ScreenParty.revive(screen)
		elif kind == &"offer":
			await _ScreenTrainer.offer(screen)
		else:
			# Nothing to choose: the ally fights on alone (`ally_can_win`).
			if battle.setup.safari:
				await _ScreenSafari.choose(screen)
			elif not battle.has_chosen():
				await _ScreenChoice.choose(screen)
			if not battle.is_over() and battle.has_chosen():
				await screen._play(battle.play_turn())
	if screen._freed:
		return &""
	await screen._end()
	return battle.result


## The battle's end on `screen`: lost (unless it may be), its words, the
## money lost, then to black if the player is sent away; fled, nothing;
## caught, the welcome; then the screen fades out.
static func end(screen: WgBattleScreen) -> void:
	var battle := screen.battle
	if battle.result == &"lost" and not battle.setup.can_lose:
		var lose_money := screen.lose_money
		var money: int = int(lose_money.call()) if lose_money.is_valid() else 0
		var lost := screen.lost_texts
		for text in screen.trainer_lost_texts if not battle.setup.trainers.is_empty() else lost:
			await screen.say(screen._label(text, {"player": screen.player, "money": money}))
		if screen.sent_away:
			# To black, and it stays so while the player is sent back.
			await screen._animate(
				WgBattleScreen.END_FADE,
				func(t: float) -> void: screen.modulate = Color(1.0 - t, 1.0 - t, 1.0 - t)
			)
			return
	if battle.result in [&"fled", &"foe_fled"]:
		return
	if battle.result == &"caught":
		await _ScreenWelcome.welcome(screen)
	await screen._animate(
		WgBattleScreen.END_FADE, func(t: float) -> void: screen.modulate.a = 1.0 - t
	)
