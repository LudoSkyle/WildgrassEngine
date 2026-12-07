## Guts (feature 33, step 6c), as the reference's: with a status, the
## holder's Attack ×1.5, and a burn no longer halves its damage
## (`burn.gd`).
extends WgAbilityEffect


func stat_modifier(stat: StringName) -> float:
	return 1.5 if stat == &"attack" and not holder.status.is_empty() else 1.0
