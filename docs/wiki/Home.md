Wildgrass is a Godot 4 engine for monster-taming fan games, written in GDScript. It ships no assets and no words: your game brings its pictures, sounds, data and translations, and the engine runs them.

This wiki tells how to use it, a page per task. Each page says what it covers, shows a concrete example, then gives the steps and the tables you need.

## Start here

1. [Install the engine](Install-the-engine): copy the addon, enable it, make your first scene.
2. [Add a map](Add-a-map) and [make the player walk](Make-the-player-walk) on it.
3. [Add an NPC](Add-an-NPC) who [shows a message](Show-a-message).
4. [Add a Pokémon](Add-a-Pokemon), then [give it to the player](Give-the-player-a-Pokemon).
5. [Add wild Pokémon](Add-wild-Pokemon) in the grass, and fight them.

## How the engine is organised

- **One autoload, `Wildgrass`.** Every service is a field of it: `Wildgrass.maps`, `Wildgrass.bag`, `Wildgrass.quests`… One service per subject.
- **Configs** are files in `res://config/`, JSON or a resource; set only what you change. See [Configure the engine](Configure-the-engine).
- **Data** are Godot resources in conventional folders (`res://pokemon/`, `res://items/`, `res://moves/`…), read at start.
- **Screens** are scenes you can replace one by one ([Replace a screen](Replace-a-screen)); **hooks** let your code step in ([Hook into the engine](Hook-into-the-engine)).
- **Words** are keys (`wg.menu.bag`) your translations give ([Translate your game](Translate-your-game)).
- **Pokémon Studio** projects run too, through the optional Studio module: see [Studio: import a project](Studio-Import-a-project). Delete `addons/wildgrass/studio/` and the engine runs without it.

Every page is listed in the sidebar.

## Keeping this wiki right

The pages are written in the engine's repository, in [`docs/wiki/`](https://github.com/LudoSkyle/WildgrassEngine/tree/develop/docs/wiki), and copied here at each change of `develop`. A pull request that changes the engine changes its pages too. To fix a page, open a pull request there: an edit made here is replaced by the next copy.
