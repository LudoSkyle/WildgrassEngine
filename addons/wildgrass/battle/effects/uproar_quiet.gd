## Uproar's hush (design 41, batch 14), as the reference's: on the field
## for three turns from Uproar's first, even if it stopped before, no
## Pokémon falls asleep while the Pokémon that caused it stands: "But the
## uproar kept {pokemon} awake!" (19:709).
extends WgBattleEffect

var _origin: WeakRef


func _init(origin: WgBattler) -> void:
	name = &"uproar_quiet"
	_origin = weakref(origin)
	counter = 3


func on_status_prevention(
	battle: WgBattle, target: WgBattler, status: StringName, _launcher: WgBattler, _move: WgMove
) -> StringName:
	if status != &"sleep" or not (_origin.get_ref() as WgBattler).is_alive():
		return &""
	battle.say("wg.battle.uproar.kept_awake", {"pokemon": target.name()}, target)
	return PREVENT
