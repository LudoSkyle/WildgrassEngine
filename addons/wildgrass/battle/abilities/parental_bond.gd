## Parental Bond (design 41, section 38c), as the reference's: its
## holder's damaging move on one target strikes twice, the second blow
## after its banner (`blows_of()`, played by `proceed()` of
## `move_procedure.gd`), then "Hit 2 time(s)!". Not a multi-hit move, nor
## one of `ONE_BLOW`; one of `SECOND_ONLY` does its own effect at the
## second blow only. The second blow hits a quarter as hard
## (`SECOND_FACTOR`, the main games), a fixed damage in full.
extends WgAbilityEffect

## The moves (their `effect`) that strike once: charged, used up, or
## counting their own turns. Relic Song too, as the reference means it;
## Sky Drop and Future Sight too, charged or falling later.
const ONE_BLOW: Array[StringName] = [
	&"solar_beam",
	&"2turns",
	&"endeavor",
	&"ohko",
	&"fling",
	&"explosion",
	&"misty_explosion",
	&"final_gambit",
	&"uproar",
	&"rollout",
	&"ice_ball",
	&"relic_song",
	&"electro_shot",
	&"sky_drop",
	&"future_sight",
]
## The moves (their `effect`) whose own effect comes at the second blow
## only.
const SECOND_ONLY: Array[StringName] = [
	&"secret_power",
	&"u_turn",
	&"thief",
	&"pluck",
	&"smelling_salt",
	&"wakeup_slap",
	&"knock_off",
	&"scald",
	&"smack_down",
	&"burn_up",
	&"bind",
	&"fury_cutter",
	&"split_up",
	&"reload",
	&"outrage",
	&"present",
	&"pledge",
]
## The second blow's damage, its last modifier.
const SECOND_FACTOR := 0.25

## The blow being struck: 0 the first, 1 the second.
var blow := 0


## How many blows its holder's `move` strikes `targets` with: 2 for a
## damaging move on one target, not striking many already nor one of
## `ONE_BLOW`; else 1.
func blows_of(move: WgMove, targets: Array[WgBattler], many: bool) -> int:
	if (
		move.category == WgMove.Category.STATUS
		or targets.size() != 1
		or many
		or move.effect in ONE_BLOW
	):
		return 1
	return 2


## A quarter at the second blow: `blow` is above 0 only while its holder
## strikes, its move's the only blows then.
func mod3_multiplier(
	_user: WgBattler, _target: WgBattler, _move: WgMove, _effectiveness: float
) -> float:
	return SECOND_FACTOR if blow > 0 else 1.0
