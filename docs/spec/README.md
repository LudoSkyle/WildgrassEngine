# The spec

What the engine does today, domain by domain, and why where it chose. The
wiki (`docs/wiki/`) says how to use it; a design (`docs/design/`) is the
proposal made before the code. Once merged, the spec keeps its result.

A page, `docs/spec/<domain>.md`:

```markdown
# Trainers

This page states what the engine does for trainers today, and why where it
differs from the reference. (Links to its wiki page and its design.)

## A part of the domain

### TRN-012 The money won stops at the bag's most

- **Given** a bag 20 below `max_money`, **when** a trainer giving 50 is
  beaten, **then** the bag holds `max_money`.

Tests: `tests/battle/trainer_screen_test.gd::test_the_money_won_stops_at_the_bag_s_most`

Why: the reference adds the money with no limit; the main games have one.
```

- One requirement: one behaviour a player or a game sees, that could have
  been decided otherwise, in a short sentence. Not the formulas: the design
  has them.
- Its ID: the page's prefix and three digits. Never renumbered nor reused:
  a requirement removed leaves its number.
- One scenario or two, "Given … when … then …".
- `Tests:` the tests that prove it, `file::function`.
- `Why:` when the engine differs from the reference, or a choice was made:
  "the reference does X; we do Y, because …", with who chose and when.
- `## Pending: …`: requirements of a pull request not merged yet, with
  `Tests: none yet.`; they get their tests as it is merged.

`python3 tools/check_spec.py` checks the pages (the CI runs it): their
first lines, the headings and IDs, a scenario and a test for each
requirement, and that each test cited exists.

Domains with a page: [trainers](trainers.md).
