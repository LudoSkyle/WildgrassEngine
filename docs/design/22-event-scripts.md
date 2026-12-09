# Event scripts: what is left

The rest is built and stated in [the spec](../spec/event-scripts.md); the original design is [archived](archive/22-event-scripts.md).

## A berry's and a TM's jingle

An item given by a script plays the engine's jingle, through the bag's
`given` signal: `key_item` for a pocket that reveals, else `item` (Studio's
`receiveItem`, `receiveKeyItem`). A berry and a TM play an item's for now.
Left: a berry's own jingle (Studio's `receiveBerry`) and a TM's (the
reference's own file, not in Studio's sound config), as the reference's
interpreter plays them for `add_item`.
