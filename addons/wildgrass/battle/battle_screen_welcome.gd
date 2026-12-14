## The battle screen's welcome of a caught Pokémon (feature 33, step 4):
## its Pokédex entry, its nickname, then the party or a box. Each takes the
## screen; it holds nothing.
extends RefCounted

const _ScreenParty := preload("res://addons/wildgrass/battle/battle_screen_party.gd")


## A caught Pokémon welcomed (step 4): a species new to the Pokédex shows
## its entry if the Pokédex is open; its nickname asked; then the party,
## else a box, receives it (`Wildgrass.battles.keep_caught`).
static func welcome(screen: WgBattleScreen) -> void:
	var battle := screen.battle
	var services := screen.services
	var dialogue := screen.dialogue
	var caught := battle.caught
	var battles: WgBattlesService = services.battles if services != null else null
	if caught == null or battles == null:
		return
	var pokemon := caught.pokemon
	var pokedex: WgPokedexService = services.pokedex
	var called := screen._label(caught.name())
	if pokedex != null and not pokedex.is_caught(pokemon.species):
		pokedex.catch(pokemon.species, pokemon.form)
		if battles.dex_shows():
			await screen.say(screen._label(screen.dex_added_text, {"pokemon": called}))
			var row := {
				"species": pokemon.species,
				"form": pokemon.form,
				"number": pokedex.number_of(pokemon.species),
				"seen": true,
				"caught": true
			}
			await _open(screen, &"pokedex_entry", {"rows": [row], "index": 0})
	var named := (
		battle.config.nickname_question
		and dialogue != null
		and await dialogue.confirm(screen.nickname_text, {"values": {"pokemon": called}})
	)
	if not await _ScreenParty.back(screen):
		return
	if named:
		var naming := (
			await _open(
				screen,
				&"naming",
				{
					"max": screen.nickname_letters,
					"name": called,
					"phrase": screen._label(screen.naming_text, {"pokemon": called}),
					"icon": pokemon.picture(&"icon")
				}
			)
			as WgNamingScreen
		)
		if screen._freed:
			return
		if naming != null and not naming.result.is_empty() and naming.result != called:
			pokemon.nickname = naming.result
	var kept := battles.keep_caught(battle)
	if kept["where"] == &"box":
		var boxes: WgBoxesService = services.boxes
		await screen.say(
			screen._label(
				screen.box_sent_text,
				screen._labels(
					{
						"pokemon": pokemon.display_name(),
						"box": boxes.name(int(kept["box"])) if boxes != null else ""
					}
				)
			)
		)


## Opens the screen `screen_name` over the battle with `args` and waits for
## it to close; null if the game has none, or if the battle screen is
## freed meanwhile.
static func _open(screen: WgBattleScreen, screen_name: StringName, args: Dictionary) -> WgScreen:
	var screens := screen.screens
	if screens == null or str(screens.scene_path(screen_name)).is_empty():
		return null
	var opened := screens.open(screen_name, args)
	if opened != null and not opened.is_closed():
		await opened.closed
		if not await _ScreenParty.back(screen):
			return null
	return opened
