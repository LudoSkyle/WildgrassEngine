# gdlint: disable=max-public-methods
# The hooks a game's own abilities and items override, one a moment of a battle.
## What changes a battle (feature 33): a status, confusion, an ability
## (`WgAbilityEffect`), a held item (`WgItemEffect`), the weather. It
## answers hooks, named as the reference's; the battle asks every effect in
## the reference's order. Each hook's default changes nothing.
class_name WgBattleEffect
extends RefCounted

## What a prevention hook returns to stop what is asked.
const PREVENT := &"prevent"

var name: StringName = &""
## The battler it is on; null for one on a side or the field. Held weakly:
## the battler holds its effects, the battle its battlers.
var holder: WgBattler:
	get:
		return _holder.get_ref() as WgBattler if _holder != null else null
	set(value):
		_holder = weakref(value) if value != null else null
## Turns left, one less at each end of turn; it ends at 0. -1: no end.
var counter := -1
## The battle it is in, for the hooks not given it (an ability's speed in
## the rain); null if not set or gone. Held weakly, as `holder`.
var current_battle: WgBattle:
	get:
		return _battle_ref.get_ref() as WgBattle if _battle_ref != null else null
	set(value):
		_battle_ref = weakref(value) if value != null else null

var _killed := false
var _holder: WeakRef
var _battle_ref: WeakRef


func is_dead() -> bool:
	return _killed or counter == 0


func kill() -> void:
	_killed = true


## At the end of each turn, after the end of turn's events.
func count_down() -> void:
	if counter > 0:
		counter -= 1


## The action its battler must take this turn, chosen by no one (a
## two-turn move's second turn, a recharge); null: none.
func forced_choice(_battle: WgBattle) -> WgBattleChoice:
	return null


## `with` comes onto the field in place of `who` (both the same at the
## battle's start): the reference's `on_switch_event`. Asked of both
## battlers' effects; `who`'s ability and item too, so one can act as it
## leaves.
func on_switch_event(_battle: WgBattle, _who: WgBattler, _with: WgBattler) -> void:
	pass


## Why `user` cannot use `move` (Choice items, Assault Vest, Disable):
## the events to say when the player chooses it (a banner, words), never
## said here; empty when it can. Asked of every battler on the field's
## effects, as the menu, the AI and the choice ask (`move_refusal()` of
## `battle_field.gd`, step 6f); refused, the move is left out, and with
## none left, Struggle.
func on_move_disabled_check(
	_battle: WgBattle, _user: WgBattler, _move: WgMove
) -> Array[WgBattleEvent]:
	return []


## Whether `user`'s `move` goes first in its priority this turn (Quick
## Claw: drawn as the turn's actions are sorted): the events said just
## before its action; empty when it does not (`first_in_priority()` of
## `battle_field.gd`, step 6fc).
func on_speed_bypass_check(
	_battle: WgBattle, _user: WgBattler, _move: WgMove
) -> Array[WgBattleEvent]:
	return []


## A drain by `user`'s `move` from `target` (Giga Drain), times this (Big
## Root), as the reference's `on_pre_drain`; asked of both's effects.
func on_pre_drain(_battle: WgBattle, _user: WgBattler, _target: WgBattler, _move: WgMove) -> float:
	return 1.0


## `user` is to get back `amount` HP drained from `target` (by a move, or
## Leech Seed's end of turn), whether it can heal or not: `PREVENT` keeps
## the heal off (Liquid Ooze), its words given. Asked of both's effects,
## as the reference's `on_drain_prevention`.
func on_drain_prevention(
	_battle: WgBattle, _user: WgBattler, _target: WgBattler, _amount: int
) -> StringName:
	return &""


## `user` tries to use `move`: `PREVENT` stops it (its message given).
## Asked of the user's own effects only.
func on_move_prevention_user(
	_battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	return &""


## `move` of `user` reached `target`, a holder of it (its accuracy, its
## immunity and Protect tested): true sends it back, played by `target`
## on `user` (Magic Coat), its words said here; a move sent back is not
## sent again. Asked of the target's effects, only for a status move that
## can be (`reflectable`): `reflectors()` of `battle_field.gd`.
func on_move_reflection(
	_battle: WgBattle, _user: WgBattler, _target: WgBattler, _move: WgMove
) -> bool:
	return false


## A foe of its holder, `user`, tries to use `move`: `PREVENT` stops it
## (its message given), as `on_move_prevention_user()`. Asked of the
## effects of the user's foes on the field, after its own (Imprison).
func on_move_prevention_foe(
	_battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	return &""


## The type `move` of `user` is played with on `targets`, changed (Liquid
## Voice); `type` is what it is so far, the procedure's (Weather Ball).
## Asked of the effects of the user and its targets, after "used".
func on_move_type_change(
	_battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], _move: WgMove, type: StringName
) -> StringName:
	return type


## `move` of `user`, as played (its type changed), is about to be tried on
## `targets`: before their immunities and its accuracy (Protean). Asked of
## the effects of the user and its targets.
func on_pre_accuracy_check(
	_battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> void:
	pass


## `move` of `user` reached `targets`, before its damage (strong winds'
## words), as the reference's `on_post_accuracy_check`: asked of the user's
## and the targets' effects.
func on_post_accuracy_check(
	_battle: WgBattle, _user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> void:
	pass


## The weather felt changed from `last` to `felt` (names as `weather_felt()`
## of `battle_field.gd` gives them; empty: none): a weather started, ended
## or cleared, Air Lock coming or going. Asked of every effect on the field.
func on_weather_change(_battle: WgBattle, _felt: StringName, _last: StringName) -> void:
	pass


## The terrain changed from `last` to `terrain` (empty: none), as the
## reference's `on_post_fterrain_change`: one started, replaced another or
## ended (`tell_terrain()` of `battle_field.gd`). Asked of every effect on
## the field (the terrain seeds).
func on_terrain_change(_battle: WgBattle, _terrain: StringName, _last: StringName) -> void:
	pass


## `user`'s two-turn `move` has charged: true makes it hit this turn (Power
## Herb), its words given. Asked of `user`'s effects (`shortcut()` of
## `procedures/two_turns.gd`).
func on_two_turn_shortcut(_battle: WgBattle, _user: WgBattler, _move: WgMove) -> bool:
	return false


## `target`'s ability is about to become `ability` (Trace), as the
## reference's `on_pre_ability_change`: asked of `target`'s effects, its
## ability still the old one (a primal weather ending).
func on_pre_ability_change(_battle: WgBattle, _ability: StringName, _target: WgBattler) -> void:
	pass


## `move` of `user` is to reach `target`: true keeps it off (Protect, a
## Pokémon out of reach), its words given.
func on_move_prevention_target(
	_battle: WgBattle, _user: WgBattler, _target: WgBattler, _move: WgMove
) -> bool:
	return false


## `status` is to be given to `target`: `PREVENT` keeps it out.
func on_status_prevention(
	_battle: WgBattle, _target: WgBattler, _status: StringName, _launcher: WgBattler, _move: WgMove
) -> StringName:
	return &""


## `stat` of `target` is to change by `stages`, up or down: `PREVENT`
## keeps it, unsaid (a doll, `substitute.gd`).
func on_stat_change_prevention(
	_battle: WgBattle,
	_target: WgBattler,
	_stat: StringName,
	_stages: int,
	_launcher: WgBattler,
	_move: WgMove
) -> StringName:
	return &""


## `stat` of `target` is to be lowered by `stages`: `PREVENT` keeps it
## (Mist, step 4; its message given).
func on_stat_decrease_prevention(
	_battle: WgBattle,
	_target: WgBattler,
	_stat: StringName,
	_stages: int,
	_launcher: WgBattler,
	_move: WgMove
) -> StringName:
	return &""


## `stat` of `target` is to be lowered by `launcher`, another, nothing
## keeping it: true sends the drop back, `launcher`'s stat falling in its
## place (Mirror Armor), its banner given.
func on_stat_reflection(
	_battle: WgBattle, _target: WgBattler, _stat: StringName, _launcher: WgBattler, _move: WgMove
) -> bool:
	return false


## `stat` of `target` is to change by `stages`, before any bound or
## prevention: the stages it changes by (Contrary turns them), as the
## reference's `on_stat_change`.
func on_stat_change(
	_battle: WgBattle,
	_target: WgBattler,
	_stat: StringName,
	stages: int,
	_launcher: WgBattler,
	_move: WgMove
) -> int:
	return stages


## `stat` of `target` changed by `stages` (Defiant answers a drop), as the
## reference's `on_stat_change_post`.
func on_stat_change_post(
	_battle: WgBattle,
	_target: WgBattler,
	_stat: StringName,
	_stages: int,
	_launcher: WgBattler,
	_move: WgMove
) -> void:
	pass


## `stat` of `foe`, a foe of the holder, rose by `stages`, all it could
## (Mirror Herb); not told of a rise that copies another's
## (`copying_rises` of `WgBattler`).
func on_foe_stat_rise(_battle: WgBattle, _foe: WgBattler, _stat: StringName, _stages: int) -> void:
	pass


## A foe took `focus` by a move: Focus Energy, or Dragon Cheer built on it
## (`take()` of `effects/focus_energy.gd`; Opportunist). Asked as
## `on_foe_stat_rise()`.
func on_foe_focus(_battle: WgBattle, _foe: WgBattler, _focus: WgBattleEffect) -> void:
	pass


## `move` of `user` missed `target` on its accuracy, its words said (Blunder
## Policy): not one kept off (Protect, an immunity) nor one that could not
## hit (a target out of reach). Asked of the user's effects.
func on_move_missed(_battle: WgBattle, _user: WgBattler, _target: WgBattler, _move: WgMove) -> void:
	pass


## `target` now holds `item` (&"": none), changed by `launcher`'s `move`
## or by no one (`change_item()` of `battle_items.gd`; Unburden), as the
## reference's `on_post_item_change`. Asked of the effects of `target`
## and of `launcher`.
func on_post_item_change(
	_battle: WgBattle, _target: WgBattler, _item: StringName, _launcher: WgBattler, _move: WgMove
) -> void:
	pass


## `eater` ate `berry`, after the berry did what it does (`eat()` of
## `battle_items.gd`: Pluck, Persim Berry, Leppa Berry; not the bag's).
## Asked of `eater`'s effects (Cheek Pouch).
func on_berry_eaten(_battle: WgBattle, _eater: WgBattler, _berry: WgItem) -> void:
	pass


## `battler` tries to run away (`running`) or to switch out: true keeps it
## in (Wrap, Mean Look, a foe's Arena Trap), its words given. Asked of its
## effects and of its foes' on the field.
func escape_refusal(_battle: WgBattle, _battler: WgBattler, _running: bool) -> bool:
	return false


## The damage `move` of `user` is to deal `target`, changed (Endure); its
## words, said after the HP, go in `said`. Asked only as the blow is
## dealt (an item may be used up); the end of turn's damage doesn't come
## here.
func damage_from_move(
	_battle: WgBattle,
	_target: WgBattler,
	amount: int,
	_user: WgBattler,
	_move: WgMove,
	_said: Array[WgBattleEvent]
) -> int:
	return amount


## True keeps the blow of `move` of `user` off `target` (Disguise), as
## the reference's `on_damage_prevention`: the effect does what it does
## instead; no critical hit's nor effectiveness' words, nothing after the
## blow, and the target gets nothing more of the move. Asked of the
## target's effects, as the blow is dealt.
func blow_prevention(
	_battle: WgBattle, _target: WgBattler, _amount: int, _user: WgBattler, _move: WgMove
) -> bool:
	return false


## `type`'s factor on its holder's `defending` type, replaced (Foresight:
## Normal on a Ghost ×1); -1 changes nothing.
func type_factor(_type: StringName, _defending: StringName) -> float:
	return -1.0


## Once it has ended, at the end of a turn (Mist's words), or once taken
## away (`remove_effect()` of `battle_statuses.gd`: Rapid Spin, Defog).
func on_delete(_battle: WgBattle) -> void:
	pass


## True if its holder's item works not while it holds (Embargo), or every
## battler's (Magic Room, on the field), as the reference's: `active_item()`
## of `battler.gd` reads none. Asked of the field's effects and of the
## battler's own.
func on_held_item_use_prevention() -> bool:
	return false


## The effect `to` takes in its holder's place by Baton Pass, as the
## reference's `baton_switch_transfer`: a new one (Leech Seed, a doll,
## Embargo…), or null: not passed.
func on_baton_pass(_battle: WgBattle, _to: WgBattler) -> WgBattleEffect:
	return null


## True if Rapid Spin or Defog takes it away: a bind or Leech Seed on its
## user, the hazards on a side.
func rapid_spin_affected() -> bool:
	return false


## Court Change took it to `to`'s side (0 the player's, 1 the foe's): one
## that knows its side takes the new one (its words, whom it guards).
func on_side_swap(_to: int) -> void:
	pass


## The end of turn's event of this effect (poison's damage…).
func on_end_turn_event(_battle: WgBattle) -> void:
	pass


## The damage's first modifier (burn halving physical damage; a wall,
## unless a `critical` hit).
func mod1_multiplier(_user: WgBattler, _target: WgBattler, _move: WgMove, _critical: bool) -> float:
	return 1.0


## The damage's second modifier, after the critical hit and before the
## random factor (Life Orb), as the reference's `mod2_multiplier`.
func mod2_multiplier(_user: WgBattler, _target: WgBattler, _move: WgMove) -> float:
	return 1.0


## The move's power, times this (Mud Sport on Electric moves), rounded
## down after each effect, as the reference's. `power`: the move's own
## power on this target, before any effect (Technician reads it).
func base_power_multiplier(
	_user: WgBattler, _target: WgBattler, _move: WgMove, _power: int
) -> float:
	return 1.0


## The attack the move hits with, `stat`, times this (Water Bubble on a
## Water move), rounded down after each effect, as the reference's
## `sp_atk_multiplier`: `defense_multiplier()`'s pair.
func attack_multiplier(
	_user: WgBattler, _target: WgBattler, _move: WgMove, _stat: StringName
) -> float:
	return 1.0


## The defense the move hits, `stat`, times this (a sandstorm on a Rock
## type's Special Defense, Marvel Scale), rounded down after each effect,
## as the reference's `sp_def_multiplier` and `dfe_modifier`.
func defense_multiplier(
	_user: WgBattler, _target: WgBattler, _move: WgMove, _stat: StringName
) -> float:
	return 1.0


## The damage's last modifier, after the types' (Strong Jaw, Tinted
## Lens), as the reference's `mod3_multiplier`. `effectiveness`: how hard
## the move hits the target's types (0.5: not very effective). The damage
## is reckoned only as the blow is dealt (a gem may be used up).
func mod3_multiplier(
	_user: WgBattler, _target: WgBattler, _move: WgMove, _effectiveness: float
) -> float:
	return 1.0


## A stat of the battler it is on, times this (paralysis' speed).
func stat_modifier(_stat: StringName) -> float:
	return 1.0


## The added effect's chance, times this.
func effect_chance_modifier(_move: WgMove) -> float:
	return 1.0


## The critical stage, plus this.
func critical_count_modifier(_user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	return 0


## True keeps any critical hit off `move` of `user` on `target` (Shell
## Armor), asked before the draw and by the always-critical moves.
func prevents_critical_hit(_user: WgBattler, _target: WgBattler, _move: WgMove) -> bool:
	return false


## True makes `move` of `user` on `target` a critical hit, unless one is
## kept off (`prevents_critical_hit()`): Laser Focus, as the reference's
## `force_critical_hit?`.
func forces_critical_hit(_user: WgBattler, _target: WgBattler, _move: WgMove) -> bool:
	return false


## The chance in 100 that `move` of `user` reaches `target`, times this
## (Hustle, Sand Veil). A move that can't miss doesn't ask.
func chance_of_hit_multiplier(_user: WgBattler, _target: WgBattler, _move: WgMove) -> float:
	return 1.0


## `move`'s priority for `user`, changed (Gale Wings); `priority` is what
## it is so far.
func move_priority(_user: WgBattler, _move: WgMove, priority: int) -> int:
	return priority


## `battler` tries to run away: true lets it, before anything holds it,
## its words given (Run Away).
func on_flee_passthrough(_battle: WgBattle, _battler: WgBattler) -> bool:
	return false


## True if `target`'s ability keeps `move` of `user` off (Levitate,
## Sturdy), status moves too; its banner shown. The move then says "It
## doesn't affect {pokemon}…".
func on_move_ability_immunity(
	_battle: WgBattle, _user: WgBattler, _target: WgBattler, _move: WgMove
) -> bool:
	return false


## After each action, and after each entry onto the field (`enter()` of
## `battle_field.gd`): Water Veil's cure, White Herb.
func on_post_action_event(_battle: WgBattle) -> void:
	pass


## True if its battler is to leave once the action is over
## (`on_post_action_event`): Emergency Exit. U-turn asks its targets'.
func leaves_after_action(_battle: WgBattle) -> bool:
	return false


## `target`'s doll (Substitute) took `taken` of a blow of `launcher`'s
## `move`: asked of `launcher`'s effects alone (Life Orb), as nothing else
## after a blow follows (`on_post_damage` is not asked).
func on_post_substitute_damage(
	_battle: WgBattle, _target: WgBattler, _taken: int, _launcher: WgBattler, _move: WgMove
) -> void:
	pass


## After a blow of `move` of `launcher` took `lost` HP from `target`,
## still standing (Stamina, Effect Spore); not a fixed loss (poison).
func on_post_damage(
	_battle: WgBattle, _target: WgBattler, _lost: int, _launcher: WgBattler, _move: WgMove
) -> void:
	pass


## `target` lost `lost` HP to what is no move's blow (the weather, a
## status, recoil, Spikes) and still stands: Emergency Exit. A move's blow
## is `on_post_damage`'s.
func on_post_hurt(_battle: WgBattle, _target: WgBattler, _lost: int) -> void:
	pass


## After a blow of `move` of `launcher` made `target` faint (Moxie).
func on_post_damage_death(
	_battle: WgBattle, _target: WgBattler, _lost: int, _launcher: WgBattler, _move: WgMove
) -> void:
	pass


## `fainted` is fainting, its effects still on it: asked first of the
## other battlers' abilities on the field, its allies' then its foes'
## (Receiver, Soul-Heart); then of every battler's own effects on the
## field, the fainted one's too, in no order (Sky Drop); then, after its
## words, of the fainted one's ability (a primal weather ending).
func on_battler_fainted(_battle: WgBattle, _fainted: WgBattler) -> void:
	pass


## After `status` (a status, `confusion` or `flinch`) was given to
## `target` (Steadfast).
func on_post_status_change(
	_battle: WgBattle, _status: StringName, _target: WgBattler, _launcher: WgBattler, _move: WgMove
) -> void:
	pass
