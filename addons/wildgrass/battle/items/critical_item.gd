## The items raising their holder's critical hit stage (feature 33), as the
## reference's, silently, never used up: Razor Claw and Scope Lens by 1;
## Leek by 2 for Farfetch'd and Sirfetch'd, Lucky Punch by 2 for Chansey.
extends WgItemEffect

## Item → `[stages, species]`; no species, any.
const STAGES := {
	&"razor_claw": [1, []],
	&"scope_lens": [1, []],
	&"leek": [2, [&"farfetch_d", &"sirfetch_d"]],
	&"lucky_punch": [2, [&"chansey"]],
}


func critical_count_modifier(user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	var stages: Array = STAGES[name]
	var species: Array = stages[1]
	if user != holder or (not species.is_empty() and user.pokemon.species not in species):
		return 0
	return stages[0]
