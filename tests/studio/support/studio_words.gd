## The words in English of the keys only the Studio layer writes
## (`studio_words.en.po`): its tests give them to Godot, as a game gives
## its words; the engine's are the project's (`engine_words.en.po`).
extends RefCounted

const PATH := "res://tests/studio/support/studio_words.en.po"


## Adds them to Godot's translations.
static func add() -> void:
	TranslationServer.add_translation(load(PATH) as Translation)


## Takes them back.
static func remove() -> void:
	TranslationServer.remove_translation(load(PATH) as Translation)
