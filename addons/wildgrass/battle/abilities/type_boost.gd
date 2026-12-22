## Blaze, Overgrow, Torrent, Swarm and Steelworker (feature 33, step 6c), as
## the reference's: its type's moves of the holder at ×1.5 power. The first
## four only with 1/3 of its max HP or less (the reference compares with
## 0.333: not at exactly 1/3). Dragon's Maw and Rocky Payload too;
## Transistor ×1.3 (`FACTORS`), the main games' since Generation IX (the
## reference: ×1.5).
extends WgAbilityEffect

## The type each strengthens.
const TYPES: Dictionary[StringName, StringName] = {
	&"blaze": &"fire",
	&"overgrow": &"grass",
	&"torrent": &"water",
	&"swarm": &"bug",
	&"steelworker": &"steel",
	&"dragon_s_maw": &"dragon",
	&"rocky_payload": &"rock",
	&"transistor": &"electric",
}
## Those that do not strengthen by half.
const FACTORS: Dictionary[StringName, float] = {&"transistor": 1.3}
## Those that wait for the holder's HP to fall.
const PINCH: Array[StringName] = [&"blaze", &"overgrow", &"torrent", &"swarm"]


func base_power_multiplier(user: WgBattler, _target: WgBattler, move: WgMove, _power: int) -> float:
	if user != holder or move.type != TYPES.get(name, &""):
		return 1.0
	if name in PINCH and user.hp * 3 > user.max_hp:
		return 1.0
	return FACTORS.get(name, 1.5)
