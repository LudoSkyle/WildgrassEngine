## A Pokémon growing on the battle screen (feature 33): its experience
## filling its bar, a level gained and its words, a move of that level
## taught. Each takes the screen.
extends RefCounted

const _ScreenParty := preload("res://addons/wildgrass/battle/battle_screen_party.gd")


## The player's bar fills from `from` to `to` experience, as the
## reference's: in twice the gauge's share in seconds, 1 point a frame at
## least; with the `experience_gain` sound. A Pokémon not shown: nothing.
static func experience(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var slot := screen._shown.find(event.battler)
	var bar := screen._bar(slot) if slot >= 0 and slot % 2 == 0 else null
	if bar == null:
		return
	var low := bar.experience_share(event.from)
	# Up to the next level's threshold: the gauge goes full.
	var high := (
		1.0
		if event.to >= WgExperience.total(_curve(event.battler), bar.level + 1)
		else bar.experience_share(event.to)
	)
	var seconds := minf(
		screen.EXPERIENCE_FILL * absf(high - low), absi(event.to - event.from) * screen.FRAME
	)
	screen._sound(&"experience_gain")
	await screen._animate(
		seconds, func(t: float) -> void: bar.show_experience(roundi(lerpf(event.from, event.to, t)))
	)
	bar.show_experience(event.to)


## A level gained: the bar shows it, the `level_up` sound, the words, then
## the `level_up` screen (feature 29) over the battle until confirmed.
static func level(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var slot := screen._shown.find(event.battler)
	var bar := screen._bar(slot) if slot >= 0 and slot % 2 == 0 else null
	if bar != null:
		bar.level = event.to
		# Its HP at that level, not as it is once the turn is over.
		bar.hp = int(event.values.get("hp", event.battler.hp))
		bar.refresh()
	screen._sound(&"level_up")
	var values := screen._labels({"pokemon": event.battler.name(), "level": str(event.to)})
	await screen.say(screen._label(screen.grew_text, values))
	if screen.screens == null or str(screen.screens.scene_path(&"level_up")).is_empty():
		return
	var opened: WgScreen = screen.screens.open(
		&"level_up",
		{
			"pokemon": event.battler.pokemon,
			"before": event.values.get("before", []),
			"after": event.values.get("after", [])
		}
	)
	if opened != null and not opened.is_closed():
		await opened.closed
		await _ScreenParty.back(screen)


## A move of the level gained: the party teaches it (feature 29: learnt in
## a free place, else the player chooses one to forget); the battler takes
## its moves after.
static func learn(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	if screen.party == null:
		return
	await screen.party.teach(event.battler.pokemon, event.what)
	event.battler.refresh_moves()


static func _curve(battler: WgBattler) -> int:
	var form := battler.pokemon.form_data()
	return form.growth_rate if form != null else WgExperience.Growth.NORMAL
