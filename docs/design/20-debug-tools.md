# Debug tools: what is left

The rest is built and stated in [the spec](../spec/debug.md); the original design is [archived](archive/20-debug-tools.md).

## Keys

These come with the options' keys:

- a key to save anywhere;
- autosave.

## The key held to walk through walls

The reference counts no wild step while the key is held; here the step
counts and only the Pokémon met is cancelled (DBG-050). If a game needs
the countdowns frozen too, the walk's `roll` would take the held key.

## Tools not built

What the reference or another engine has and this one has not, in no
order:

- in a battle: a debug menu, a log to read, the rules chosen for a test
  battle, a battle against trainers passed over;
- on the map: a panel of what is under the player (the cell's tags, the
  wild Pokémon of the place);
- in the game's state: the boxes filled at once, the roaming Pokémon, the
  day care, an egg hatched at once, the trainers beaten forgotten;
- in the menu: a line describing the tool under the cursor;
- at the start: the title screen passed over.
