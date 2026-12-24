## The logic's events played on the battle screen (`WgBattleScreen._play()`),
## one after the other with the reference's timings: the words said, the
## Pokémon sent out, hit, fainting and called back, the experience, the
## trainers coming and going, the victory music once the turn is all
## played. Takes the screen.
extends RefCounted

const _ScreenBall := preload("res://addons/wildgrass/battle/battle_screen_ball.gd")
const _ScreenBanner := preload("res://addons/wildgrass/battle/battle_screen_banner.gd")
const _ScreenBars := preload("res://addons/wildgrass/battle/battle_screen_bars.gd")
const _ScreenHits := preload("res://addons/wildgrass/battle/battle_screen_hits.gd")
const _ScreenIntro := preload("res://addons/wildgrass/battle/battle_screen_intro.gd")
const _ScreenPictures := preload("res://addons/wildgrass/battle/battle_screen_pictures.gd")
const _ScreenRotation := preload("res://addons/wildgrass/battle/battle_screen_rotation.gd")
const _ScreenSafari := preload("res://addons/wildgrass/battle/battle_screen_safari.gd")
const _ScreenScript := preload("res://addons/wildgrass/battle/battle_screen_script.gd")
const _ScreenSwap := preload("res://addons/wildgrass/battle/battle_screen_swap.gd")
const _ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")


## Plays `events` on `screen`, each as its kind says.
static func play(screen: WgBattleScreen, events: Array[WgBattleEvent]) -> void:
	screen._animations.prepare(events)
	var at := 0
	# A faint of a battle won: the victory music once the turn is all played.
	var won := false
	while at < events.size() and not screen._freed:
		var event := events[at]
		at += 1
		if won and _ScreenTrainer.ends_the_turn(event):
			won = false
			_ScreenTrainer.victory_music(screen)
		if event.kind == &"message" and event.key.begins_with(WgBattleScreen.GAINED_KEY):
			var past: int = await screen._experiences(events, at - 1)
			if past >= at:
				at = past
				continue
		match event.kind:
			&"sound":
				screen._sound(event.what)
			&"message":
				var words := screen._words_at(events, at - 1)
				at = int(words[1])
				# Called back as its words are said (step 9).
				if _ScreenIntro.called_back_with_words(event, events, at):
					var jobs: Array[Callable] = [
						screen.say.bind(str(words[0])), screen._recall.bind(events[at].battler)
					]
					at += 1
					await _ScreenIntro.together(screen, jobs)
				else:
					await screen.say(str(words[0]), event.what == &"held")
			&"send_out":
				var next: WgBattleEvent = events[at] if at < events.size() else null
				if _ScreenIntro.sent_with_words(events, at - 1):
					at = await _ScreenIntro.send_with_words(screen, events, at - 1)
				elif (
					_ScreenIntro.slides_in(screen, event)
					and next != null
					and next.kind == &"send_out"
					and _ScreenIntro.slides_in(screen, next)
				):
					# A wild double's two slide in together.
					screen._send_out(event)
				else:
					await screen._send_out(event)
			&"hp":
				_ScreenBars.show(screen, event.battler)
				await screen._hp(event)
			&"faint":
				won = won or screen.battle.result == &"won"
				await screen._faint(
					event.battler, _ScreenHits.last_faint(events, at, event.battler.side)
				)
			&"stat":
				screen._sound(&"stat_rise" if event.to > event.from else &"stat_fall")
			&"status":
				screen._refresh_bar(event.battler)
			&"recall":
				await screen._recall(event.battler)
			&"experience":
				_ScreenBars.show(screen, event.battler)
				await screen._experience(event)
			&"level":
				await screen._level(event)
			&"learn":
				await screen._learn(event)
			&"throw":
				await _ScreenBall.throw(screen, event)
			&"lure":
				await _ScreenSafari.throw(screen, event)
			&"caught":
				screen._sound(&"caught")
				_ScreenTrainer.victory_music(screen)
			&"ability", &"item":
				_ScreenBanner.show(screen, event)
			&"form":
				await screen._change_form(event)
			&"reach":
				_ScreenPictures.reach(screen, event)
			&"swap":
				await _ScreenSwap.play(screen, event)
			&"rotate":
				await _ScreenRotation.play(screen, event)
			&"trainer":
				# Its first sent as it leaves (step 9).
				if event.what == &"out" and _ScreenIntro.sent_with_words(events, at):
					var leaving := _ScreenTrainer.move.bind(screen, event.what)
					at = await _ScreenIntro.send_with_words(screen, events, at, leaving)
				else:
					await _ScreenTrainer.move(screen, event.what)
			&"moved":
				_ScreenBars.moved(screen)
			&"animation":
				await screen._animations.play(event)
			&"ambience", &"music", &"wait":
				await _ScreenScript.play(screen, event)
	if won and not screen._freed:
		_ScreenTrainer.victory_music(screen)
