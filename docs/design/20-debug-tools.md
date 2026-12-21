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
