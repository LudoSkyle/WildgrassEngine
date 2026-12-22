## Studio's temporary state as its scripts see it (`$game_temp`, features
## 25 and 33): the team the party screen last chose; what the battle a
## word prepared reads once the script ends; the background of the battles
## to come. The Studio layer's; nothing of the engine depends on it.
extends RefCounted

const _StudioPokemon := preload("res://addons/wildgrass/studio/studio_pokemon.gd")
const _StudioCharacter := preload("res://addons/wildgrass/studio/studio_character.gd")

## Losing the battle a word prepared does not send the player back. The word
## sets it false, as the reference's: a script sets it after the word.
var battle_can_lose := false
## Called once the battle a word prepared ended, with the reference's number
## of how it ended (`ENDINGS` of the battle words); never if none was played.
var battle_proc: Callable
## The team the party screen last chose (`call_party_menu`'s `:select`),
## each Pokémon as Studio's scripts see it.
var temp_team: Array:
	get:
		var team := []
		var events := _events()
		if events != null and events.party != null:
			for chosen: WgPokemon in events.party.chosen_team():
				team.append(_StudioPokemon.new(chosen, events.texts, events.party))
		return team
## The background of the battles to come, a picture of the game's
## `graphics/battlebacks/`, until the next warp (`Wildgrass.battles
## .background`), as Change Map Settings'; "" or a picture the game lacks:
## the map's.
var battleback_name := "":
	set(value):
		battleback_name = value
		var events := _events()
		if events == null or events.battles == null:
			return
		var setting := str(
			ProjectSettings.get_setting("wildgrass/paths/graphics", "res://graphics/")
		)
		var path := setting.trim_suffix("/") + "/battlebacks/%s.png" % value
		events.battles.background = _StudioCharacter._sheet(path)

## True while a message's box is open (`message_window_showing`).
var message_window_showing: bool:
	get:
		var events := _events()
		return events != null and events.dialogue != null and events.dialogue.is_open()

## The events keeping it, not kept by it: they hold it.
var _events_ref: WeakRef


func _init(events: WgEventsService) -> void:
	_events_ref = weakref(events)


func _events() -> WgEventsService:
	return _events_ref.get_ref() as WgEventsService
