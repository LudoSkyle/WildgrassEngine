# Studio events: what is left

The rest is built and stated in [the spec](../spec/studio-maps.md); the original design is [archived](archive/10d-studio-events.md).

## The commands kept raw

Every RPG Maker command is written. A command the engine has no class for
is a `WgEventRaw`, with its code and parameters as they are, and counted
by name in `<maps>/events.txt`, the list of what to add. Each one becomes
the engine's command once the engine has one. Still raw:

- 105 Button Input, 124 Control Timer;
- 126 to 129 Change Items, Weapons, Armor, Party Member;
- 133 to 136 Change Battle End ME, Save Access, Menu Access, Encounter;
- 204 to 208 Change Map Settings, Fog Color Tone, Fog Opacity, Show
  Animation, Change Transparent Flag;
- 302 Shop Processing; 311 to 321, the actors' commands; 340 Abort Battle;
- 351 to 354 Call Menu Screen, Call Save Screen, Game Over, Return to
  Title Screen.

## A day-care Pokémon's name in a message

Studio's `\d[…]` code in a message is not shown yet. It is counted in the
report and taken out of the words.
