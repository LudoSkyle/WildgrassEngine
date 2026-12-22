# Studio events: what is left

The rest is built and stated in [the spec](../spec/studio-maps.md); the original design is [archived](archive/10d-studio-events.md).

## The commands kept raw

Every RPG Maker command is written. A command the engine has no class for
is a `WgEventRaw`, with its code and parameters as they are, and counted
by name in `<maps>/events.txt`, the list of what to add. Each one becomes
the engine's command once the engine has one. Still raw:

- 127 to 129 Change Weapons, Armor, Party Member;
- 133 Change Battle End ME;
- 204 to 207 Change Map Settings, Fog Color Tone, Fog Opacity, Show
  Animation;
- 311 to 321, the actors' commands; 340 Abort Battle;
- 353 Game Over, on purpose: the engine has no game over screen.

The timer (124) shows as the engine draws it, a label in Godot's theme;
Studio's look (its font, colour 9, 48 pixels from the right edge) is not
drawn yet.

Conditions and values not read yet:

- the weapon (9) and armor (10) tests of a Conditional Branch, and an
  actor or enemy test of another number;
- an actor's or an enemy's SP, max SP, accuracy and evasion: a constant
  0, as out of battle; in battle the stages are not read.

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
- **An actor renamed in play**: `\N[n]` past the player is the actor's
  name as the project gives it (STU-270), not one a script changes.

The event waiting for the box's fade-out is in
[Studio look: what is left](27-studio-look.md).
