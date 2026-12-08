This page covers characters: a character scene, its sheet (`WgCharacterSprite`), what it says (`WgTalk`, its states and question), and controllers, which decide how it moves by itself.

> **Example:** a fisherman walks up and down the pier. Talked to, he stops, turns to the player and says "The fish bite at dawn."; once the player owns a rod, he asks "Caught anything?" instead.

## Principle

A character is a scene whose root is a `WgWalker`, placed in a map's `Entities` node. Its children give it a look, a way of moving and words:

```
Fisher (WgWalker)
├── Sprite (WgCharacterSprite)   its character sheet
├── Wander (WgWander)            how it moves by itself: a controller
└── Talk (WgTalk)                what it says
```

- **`WgCharacterSprite`** cuts a character sheet into `idle_<dir>` (the first column) and `walk_<dir>` (every column) animations, in the editor too.
- **A controller** (`WgWalkerController`) decides each step. None: it stands. `WgWander` and `WgPatrol` are the engine's (see [Make an NPC move](Make-an-NPC-move)); write your own for anything else.
- **`WgTalk`** is talked to with the action key, on the cell the character stands on, or walks into mid-step. The character ends its step, turns to the player, speaks, then turns back, unless a script moved it meanwhile. Its controller waits while it talks.
- Nobody moves by themselves while a screen is open, a warp runs or the player is held (the movement config's `still_during_dialogue`).
- Where each character stands is saved with the game.

For a character whose look, words and behaviour change with the story in several steps, an event may be simpler (see [Add an event](Add-an-event)).

## Where things go

| What | Where | Format |
|---|---|---|
| A character scene | `res://characters/fisher.tscn` (anywhere) | root `WgWalker` |
| Its sheet | `res://graphics/characters/fisher.png` | 4 columns of steps × 4 rows facing down, left, right, up; each cell is the sheet's width / 4 by its height / 4, at any size; set `foot_line` to where the feet stand |
| What it says | its `WgTalk` | texts or translation keys |

## Steps

1. **Make the scene.** *Scene → New Scene*, *Other Node*, `WgWalker`, rename it `Fisher`. Set `facing` and `pace` (cells a second; 0: the movement config's).
2. **Give it a sheet.** Add a child `WgCharacterSprite` named `Sprite`, and drag `fisher.png` onto its `sheet`.
3. **Make it move.** Add a child `WgWander`. Set `area` to the cells of the pier, counted from its map's top-left: `Rect2i(4, 2, 1, 6)`.
4. **Make it talk.** Add a child `WgTalk`. Set:
   - `text`: `The fish bite at dawn.` (`[page]` starts a page);
   - `speaker`: `Fisher`;
   - `states`: one entry `has:old_rod => Show me your catch some day!`;
   - `ask`: `has:old_rod => Caught anything?`. Yes says the state's text; No or cancel says nothing.
5. **Place it.** Save the scene, open the map, drag `fisher.tscn` under `Entities`, onto its cell.
6. **Play the map**, face him, press the action key.

## `WgCharacterSprite`

| Field | Default | |
|---|---|---|
| `sheet` | none | the character sheet |
| `columns` | 4 | steps per row |
| `rows_order` | `["down", "left", "right", "up"]` | the direction of each row, top first |
| `fps` | 8 | frames a second of the walk, at the walk pace |
| `foot_line` | 8 | pixels below the walker's origin where the feet stand: the bottom of its cell, 8 for 16-pixel cells, whatever the scale |

A character with its own `SpriteFrames` uses a plain `AnimatedSprite2D` named `Sprite`, with animations `idle_<dir>` and `walk_<dir>`.

## `WgTalk`

| Field | Default | |
|---|---|---|
| `text` | empty | what it says; `[page]` starts a page; any message tag works (see [Show a message](Show-a-message)) |
| `states` | empty | entries `condition => text`: the **last** whose condition holds is said instead of `text` |
| `ask` | empty | a question before: `Question?` for `text`, or `condition => Question?` asked only when that state is chosen |
| `speaker` | empty | its name beside the box |
| `speaker_color` | transparent | the name's colour; transparent: the label's |
| `turns` | true | turns toward the player, then back |
| `size`, `level`, `sides`, `blocks` | | as `WgInteractable` (see [Add a sign](Add-a-sign)); inside a walker, its level is the walker's |

`current_text(Wildgrass.story)` returns what it would say now. Conditions are written as in [Set story flags](Set-story-flags). Signal `interacted(walker)` before it speaks.

**More than words:** extend `WgTalk` (or `WgInteractable`) and override `_interact()`. The player is held until it returns.

```gdscript
class_name GiftTalk
extends WgTalk

@export var item: StringName = &"old_rod"


func _interact(walker: WgWalker) -> void:
	var given := Wildgrass.story.local(self, &"given")
	if Wildgrass.story.has(given):
		await super(walker)
		return
	await Wildgrass.dialogue.say("Take this rod.", {"speaker": speaker})
	if Wildgrass.bag.receive(item):
		Wildgrass.story.set_flag(given)
```

## A controller of your own

A controller is a child node of the walker extending `WgWalkerController`. The walker calls its `_drive(walker, delta)` every frame it is free to act: start a step, turn, or do nothing.

```gdscript
class_name Pacer
extends WgWalkerController

var _way := Vector2i.LEFT


## Walks one way until something is in the way, then turns back.
func _drive(walker: WgWalker, _delta: float) -> void:
	if not walker.step(_way):
		_way = -_way
		walker.turn(_way)
```

## Check it

A state written without `=>` logs a warning on the `story` channel; a `WgPatrol` route point off its map, one on the `walking` channel (see [Read the log](Read-the-log)). While the player talks, `Wildgrass.walkers.is_busy(player)` is true.

## See also

- [Make an NPC move](Make-an-NPC-move): wandering, patrols, and walks in a scene.
- [Show a message](Show-a-message): what a message can hold.
- [Set story flags](Set-story-flags): `WgShowIf` keeps a character off a map.
- [Add a sign](Add-a-sign): talking to things that do not move.
- [Show an emotion](Show-an-emotion): a bubble over a character's head.
