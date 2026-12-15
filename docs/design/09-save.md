# Saving: what is left

The rest is built and stated in [the spec](../spec/save.md); the original design is [archived](archive/09-save.md).

## A cheaper state of the boxes (later)

The autosave's write is made on a thread (SAV-068), but each part's state
is still read on the main thread, and the boxes' is the costly one.

Measured on the Sample's game, headless, at a map's edge (map019 to
map020), a party of 6:

| Boxed | Worst frame, written on the main thread | Worst frame, written on the thread | Left on the main thread |
|---|---|---|---|
| 1 | 5.0–5.6 ms | 4.3–5.1 ms | 0.7 ms |
| 60 | 12.9–13.7 ms | 7.4–7.9 ms | 4.2 ms |
| 450 (full) | 66.6–67.8 ms | 30.4–33.4 ms | 27 ms: the boxes' state 24 ms, the copy 3 ms |

A later step: keep each boxed Pokémon's state, made again only when it
changes. Not done now: every change to a boxed Pokémon would have to drop
its kept state, a risk the 24 ms left on full boxes does not justify.
