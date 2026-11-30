## The `look` config (feature 27): what Studio's screens are drawn with.
## Written by the maps importer for a game made from a Studio project;
## given by the Studio layer for a Studio project.
class_name WgStudioLookConfig
extends WgConfig

## Where the fonts and the windowskins are.
@export var fonts_folder := "res://fonts/"
@export var skins_folder := "res://graphics/windowskins/"
## Font ids (as text) -> `{file, size, line}`: Studio's `texts_config.json`.
@export var fonts: Dictionary = {"0": {"file": "PokemonDS.ttf", "size": 13, "line": 16}}
## Builder name -> `[x, y, width, height, left, top(, right, bottom)]`:
## how a windowskin is cut; `message_box` for a skin named `m_…`, else
## `generic`.
@export var builders: Dictionary = {"generic": [16, 16, 8, 8, 16, 8], "message_box": [14, 7, 8, 8, 16, 8]}
## The frames the player may pick: `[{skin, name}]`, the first the default.
@export var frames: Array = [{"skin": "message", "name": "X/Y"}]
## The message box's lines and its spacing from the screen's edges.
@export var message_lines := 2
@export var border := 2
## A message's text color and its shadow (Studio's color 0).
@export var text_color := Color("101821")
@export var shadow_color := Color("d0d0c8")
