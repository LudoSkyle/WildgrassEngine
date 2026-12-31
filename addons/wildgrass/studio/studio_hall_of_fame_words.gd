## Studio's words for events' scripts that enter the Hall of Fame (feature
## 49): `open_hall_of_fame` and its other name `hall_of_fame`, as the
## reference's; and the mystery gifts' menu, `open_mystery_gift` and
## `mystery_gift`. The script context extends it, through the battles' words.
## The Studio layer's; nothing of the engine depends on it.
extends "res://addons/wildgrass/studio/studio_map_move_words.gd"

## The Hall of Fame's music in Studio's project, the reference's own.
const HALL_OF_FAME_MUSIC := "audio/bgm/Hall-of-Fame"


## Registers a victory won as `mode` (`league`, `title_defense`) and shows
## it (`WgHallOfFameService.enter()`), then two frames, as the reference's
## `open_hall_of_fame`: `music` its music, Studio's file in its music, the
## reference's by default (the sound `hall_of_fame`), "" the music playing
## kept. Without screens, reported.
func open_hall_of_fame(music: Variant = HALL_OF_FAME_MUSIC, mode: Variant = &"league") -> void:
	var events := _events()
	var screens := events.walkers.screens if events.walkers != null else null
	var services := screens.services if screens != null else null
	if services == null or services.hall_of_fame == null:
		_unsupported("the Hall of Fame (no screens)")
		return
	var named := str(music)
	var played := named.get_file() if named != HALL_OF_FAME_MUSIC else ""
	await services.hall_of_fame.enter(StringName(str(mode)), StringName(played), named.is_empty())
	wait_after(2.0 / 60.0)


## Studio's other name of `open_hall_of_fame`.
func hall_of_fame(music: Variant = HALL_OF_FAME_MUSIC, mode: Variant = &"league") -> void:
	await open_hall_of_fame(music, mode)


## Opens the mystery gifts' menu (`open_mystery_gift`,
## `Wildgrass.mystery_gifts.open()`); waits until the player leaves it. Without
## screens, reported.
func open_mystery_gift() -> void:
	var gifts: WgMysteryGiftsService = _events().mystery_gifts
	if gifts == null or gifts.screens == null:
		_unsupported("the mystery gifts (no screens)")
		return
	await gifts.open()


func mystery_gift() -> void:
	await open_mystery_gift()
