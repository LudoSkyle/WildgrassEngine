# Growing: what is left

The rest is built and stated in [the spec](../spec/pokemon.md); the original design is [archived](archive/29-growing.md).

## Studio's evolution checks not done yet

Studio's named checks (its `func` condition, `studio_evolution_checks.gd`)
that need what the engine has not yet are false, the party logging each
once:

- Gimmighoul's coins (those counting in battle or by steps, Farfetch'd,
  Primeape, Bisharp, Basculin, Pawmo, Bramblin and Rellor, are the
  engine's counting conditions: PKM-128, PKM-129, PKM-134);
- Ursaring's full moon.

## The `env` condition

Studio's `env` condition (a system tag under the player) is kept as it is
for the `evolution_check` filter hook; no hook answers it yet, so it is
false, logged once.
