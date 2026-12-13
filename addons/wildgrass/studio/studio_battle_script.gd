## A battle script as Studio's battle events see it (feature 33, step 11):
## the game's `studio/battle_scripts/<number>.gd` extends it, written by
## hand from Studio's `Data/Events/Battle/<number> <name>.rb`, and a
## script's `BattleInfo.battle_id` gives it to its battle
## (`studio_battle_words.gd`). Studio's words over `WgBattleScript`'s; its
## texts a line of Studio's files (`"17, 206 …"`) or words. The Studio
## layer's; nothing of the engine depends on it.
extends WgBattleScript

## A text naming a line of Studio's files, as Studio reads it.
const TEXT_REFERENCE := "^([0-9]+),( |)([0-9]+)"

static var _reference := RegEx.create_from_string(TEXT_REFERENCE)


## The reference's `scene.show_message`: `texts`, each waiting for Confirm.
func show_message(battle: WgBattle, ...texts: Array) -> void:
	say_held(battle, keys_of(texts))


## The reference's sample `scene.show_event_message`: the foe's trainer
## comes in to say `texts`, each waiting for Confirm, then goes.
func show_event_message(battle: WgBattle, ...texts: Array) -> void:
	speak(battle, keys_of(texts))


## The reference's `bgs_play`: the ambience `sound_name` (any case), its
## volume and pitch out of 100.
func bgs_play(battle: WgBattle, sound_name: String, volume := 100, pitch := 100) -> void:
	play_ambience(battle, StringName(sound_name.to_lower()), volume / 100.0, pitch / 100.0)


## The reference's `bgs_fade`: the ambience fades out over `milliseconds`.
func bgs_fade(battle: WgBattle, milliseconds: int) -> void:
	fade_ambience(battle, milliseconds / 1000.0)


## The battle's music goes on at `pitch` out of 100, from where it is (the
## reference plays it again at that pitch and puts it back where it was).
func bgm_pitch(battle: WgBattle, pitch: int) -> void:
	music_pitch(battle, pitch / 100.0)


## Each of `texts` as the key the game says it by: `dialogs.<file>.<line>`
## for a line of Studio's files, else the words themselves.
static func keys_of(texts: Array) -> Array:
	return texts.map(
		func(text: Variant) -> String:
			var found := _reference.search(str(text))
			if found == null:
				return str(text)
			return "dialogs.%d.%d" % [found.get_string(1).to_int(), found.get_string(3).to_int()]
	)
