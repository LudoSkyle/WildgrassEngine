# Studio events: what is left

The rest is built and stated in [the spec](../spec/studio-maps.md); the original design is [archived](archive/10d-studio-events.md).

## The commands kept raw

Every RPG Maker command is written. A command the engine has no class for
is a `WgEventRaw`, with its code and parameters as they are, and counted
by name in `<maps>/events.txt`, the list of what to add. Each one becomes
the engine's command once the engine has one. Still raw:

- 129 Change Party Member: the engine has no party of RPG Maker's actors
  (STU-418);
- 204 to 207 Change Map Settings, Fog Color Tone, Fog Opacity, Show
  Animation;
- 353 Game Over, on purpose: the engine has no game over screen.

Conditions and values not read yet:

- an actor or enemy test of another number;
- an actor's or an enemy's accuracy and evasion: a constant 0, as out of
  battle, where alone lists run; its SP and max SP are 0 in the reference
  too.

## Messages: what is left

What a Studio project's scripts may set on the message window, none of it
used by the sample project, so none of it judged:

- **A place of its own**: `position_overwrite` `:right` (the reference
  computes its x from the screen's height, a defect) or `[x, y]`; the
  engine places the box at the top, middle, bottom or left (STU-053).
- **Its size**: `line_number_overwrite` and `width_overwrite`.
- **`stay_visible`**: the box left open after its message.
- **A skin by scene**: `texts_config.json`'s message layouts per scene
  class; the engine reads the `any` one only.
- **Switch 25**: the lines of a "Show Text" joined by a space. The
  reference joins only the raw lines of the event's command, never a
  line of Studio's files; a filter on every message would join those too,
  so it waits for the command to carry it.
- **An actor renamed by a script**: `\N[n]` past the player follows the
  events' commands (STU-419), not a script's own words.

The event waiting for the box's fade-out is in
[Studio look: what is left](27-studio-look.md).
