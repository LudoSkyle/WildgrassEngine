# Wildgrass Engine

Godot 4 engine for monster taming fan games. Runs Pokémon Studio projects too.
GDScript only, ships no assets.

**How to use it: the [wiki](https://github.com/LudoSkyle/WildgrassEngine/wiki).**

## Status

In development. Implemented so far: maps, doors and linked maps, tiles,
walking, the player's look, characters and followers; messages, texts and
languages, events, common events and event scripts, story flags and quests;
the bag, items and berries; saving, the pause menu, options, controls, the
title screen and the introduction; Pokémon species, types, moves, abilities,
natures and ribbons, the party, the summary, the boxes and the Pokédex; wild
encounters, wild and trainer battles with the foe's AI, abilities and held
items; sound, the screen's effects and pictures, day and night, weather, life
on the maps, place names and emotions; the debug tools; and the Studio
module, which imports a Studio project's maps and data and draws its screens
and message box as Studio does. The engine holds no game data: each game
brings its own species, moves and items.

## Documentation

The [wiki](https://github.com/LudoSkyle/WildgrassEngine/wiki) is the guide, a
page per task. Start with:

- [Install the engine](https://github.com/LudoSkyle/WildgrassEngine/wiki/Install-the-engine):
  copy the addon, enable it, make your first scene.
- [Add a map](https://github.com/LudoSkyle/WildgrassEngine/wiki/Add-a-map) and
  [make the player walk](https://github.com/LudoSkyle/WildgrassEngine/wiki/Make-the-player-walk) on it.
- [Configure the engine](https://github.com/LudoSkyle/WildgrassEngine/wiki/Configure-the-engine):
  configs, folders, settings.
- [Studio: import a project](https://github.com/LudoSkyle/WildgrassEngine/wiki/Studio-Import-a-project):
  run a Pokémon Studio project.

## Install

1. Copy `addons/wildgrass/` into your project.
2. Enable **Wildgrass Engine** in *Project Settings → Plugins*.

Everything then goes through the `Wildgrass` autoload. A first scene sets the
player and shows the title:

```gdscript
func _ready() -> void:
	Wildgrass.maps.traveller = preload("res://player.tscn").instantiate()
	Wildgrass.title.start()
```

The player scene, the first map and the engine's words:
[Install the engine](https://github.com/LudoSkyle/WildgrassEngine/wiki/Install-the-engine).

## License

[CC BY-NC-SA 4.0](LICENSE): non-commercial use only.

Not affiliated with Nintendo, Creatures Inc., GAME FREAK inc., The Pokémon
Company or Pokémon Workshop.
