# Feature 22b — Studio's scripts, written by hand

Status: agreed (Ludovic, 05/12: the three proposals as written); implemented.

A Studio project brings its data (Pokémon, moves, items, maps, events) and
its scripts, in Ruby. The engine uses the data. **It does not translate the
Ruby**: the developer writes each script in GDScript, with Studio's words
(feature 22's context). Studio is there to declare the game's data, not to
bring code.

Today the importer translates the scripts it can (`studio/studio_ruby.gd`,
549 lines). This change takes the translator out.

## What the sample has

773 different pieces of Ruby, used 1 742 times in its events and common
events:

| Kind | Different | Translated today | Not translated |
|---|---|---|---|
| Script (command 355) | 566 | 341 | 225 |
| Script condition (branch kind 12) | 171 | 98 | 73 |
| Move route step (code 45) | 36 | 14 | 22 |
| **All** | **773** | **453** | **320** |

Five of the 453 are already written by hand (the nurse's and the party's,
step 3 of feature 33).

## What we do

### The importer

A script, a script condition, a route step:

1. **The project's file**, if it has one: `res://studio/scripts/<hash>.gd`,
   as feature 22 says (a real GDScript file extending Studio's context, its
   Ruby in a comment at its top, `func run() -> void:` or `func check():`).
   The importer takes that function's body, as today.
2. Else **a file to write**: `res://studio/scripts/to_translate/<hash>.gd`,
   as today, its body `pass` (or `return false`). The command stays raw, the
   condition is not read, the step keeps its `original`, as today.

A file to write that nobody wrote in (its function still `pass` or
`return false`, the rule that already removes the files no longer
waiting) is written again at each import, so its header and its quoted
Ruby follow the importer; one somebody started is never touched.

Step 2 of today (the importer's own translation) is gone. `studio_ruby.gd`
is deleted. `script_method` stays: the import report still counts the raw
scripts by the method they call.

**Studio's names of variables and switches** (`TMP5` is variable 30,
`Gender` is switch 1) live only in the translator today. They move into
Studio's context as two enums, `Var` and `Sw`, so a developer can write
`gv(Var.TMP5)` as Ruby says `<module>::Var::TMP5`, or simply `gv(30)`.

**Better than today**, for the developer who writes them: a raw script at
play time says **which file to write** in its warning ("a script to write:
res://studio/scripts/to_translate/<hash>.gd"), not only "command 355"; a
condition not read says it too. A route's step not written says its Ruby
("a route's script to write: …"): the move routes know nothing of Studio's
files.

### The sample

The 448 scripts translated today and not yet written by hand are **written
by hand**, one by one, grouped by map and common event, each read from its
Ruby. None is made by a program. Each file credits the Ruby's authors when
they are known, as the five of step 3.

They are written **before** the sample takes the new engine: a file of the
project wins over the translator, so the sample can move a map at a time
and its judges stay at zero all along.

**How a hand-written script is checked** (the `play` judge reaches only
some of them, and a wrong number still loads):
- **After each batch**, the sample is imported again with today's engine
  and the imported events are compared with git: each script body that
  changed is read, and either means the same or the difference is
  explained (a better way to say it, a bug of the translator).
- **At the switch** to the new engine, a new import changes no event's
  script body. The only differences allowed are the ones this change makes
  (the files to write, the raw script's warning).

The 320 never translated stay to write. Each feature that brings their
words writes them (the battles' at step 10 of feature 33, the naming
screen with its feature…).

### The sample's judges

- `ruby2gd.py` (418 lines, the translator again, in Python) is deleted.
- `scripts` becomes simpler: every piece of Ruby in Studio's project has a
  file, written (`studio/scripts/`) or to write (`to_translate/`); every
  written file loads as GDScript and has its `run()` or `check()`; the
  imported event holds that body. It counts the written and the to write.
- `conditions` keeps checking every branch; a script condition is read if
  its file is written.

### Feature 33, step 10

It becomes: the engine's battle words in GDScript, for a developer's
scripts (`start_trainer_battle` and its variants, `call_battle_wild`, the
trainer's eye, the result switches); Studio's trainers imported; the
sample's battle scripts written by hand; common event 3's Nuzlocke branch.

### The documents

- `22-event-scripts.md`: the importer's order (three steps become two),
  the "The translator" paragraphs, "the importer's for most". Its table
  "From Ruby to GDScript" stays: it is the developer's guide.
- `10d-studio-events.md`: "not translated" becomes "not written".
- `23-party.md`, `25-party-screen.md`: their lines on the translator.
- `33-battles.md`: the step 10 row.

## Decisions for Ludovic

1. **Module names in the quoted Ruby.** The Ruby quoted in a file to write
   names the reference's modules. Proposed: the importer writes them as
   `<module>::`, as the five hand-written files do.
2. **Editing a script.** Today a written file is copied into the event at
   import: after editing it, the developer imports again (about 10 minutes
   for the sample's maps). Proposed for this change: keep it so. Reading
   the file at play time (no import needed) can be its own change later.
3. **Where a script is used.** A file to write could list, under its Ruby,
   each map, event and page (or common event) that uses it, so the
   developer knows what it does in the game. Written only on a full import
   (a one-map import would shorten the list), and rewritten while the
   function is still `pass` or `return false` (the rule that already
   removes files nobody wrote in). Proposed: yes, but it is extra work,
   beyond the removal; it can wait.

## Tests

- Removed: the translator's tests in `events_test` (scripts, sheets and
  paths, conditions as expressions). The test of `script_method` stays.
  Other tests that expect a translated body are found when the code is
  written, and given a project file instead.
- Kept and adjusted: the project's file wins; a script without a file gets
  its file to write and stays raw; files no longer waiting are removed.
- New: the module names are hidden (decision 1); a raw script's warning
  names its file; `Var` and `Sw` give Studio's numbers; where a script is
  used (if decision 3 is yes).
- The whole suite green, exit 0; mutations on the importer's changes.
- The sample: all its judges at zero after each batch of hand-written
  scripts, then with the new engine.

## Not here

- Reading a written file at play time (decision 2).
- The 320 scripts never translated: with the features that bring their
  words.
