## Ring Target (held items, batch 4), as the reference's: a type that
## would not touch one of its holder's types hits it as a neutral one
## (Ground a Flying type, Normal a Ghost type). Never used up.
extends WgItemEffect


func type_factor(type: StringName, defending: StringName) -> float:
	return 1.0 if current_battle.types.factor(type, [defending]) == 0.0 else -1.0
