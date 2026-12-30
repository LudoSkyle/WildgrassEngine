## What a battle is (feature 33): who fights, and its rules.
class_name WgBattleSetup
extends RefCounted

## `wild` or `trainer`.
var kind: StringName = &"wild"
## Two of each side on the field at once (step 8): a wild double, a
## trainer fighting double, two trainers.
var double := false
## Three of each side (a triple, as the reference's): `double` then
## unread.
var triple := false
## A rotation battle (feature 46): one of each side on the field, its next
## two standing at its back (`battle_rotation.gd`); `double` and `triple`
## then false.
var rotation := false
## The player's Pokémon (side 0), then the foe's (side 1), in party order.
var sides: Array[Array] = [[], []]
## The foe's trainers (step 7; two at step 8): their words, their money;
## none, a wild battle's words.
var trainers: Array[WgTrainer] = []
## The trainer of each side's Pokémon, in party order (step 8): an index
## into `trainers` on the foe's side (`WgBattler.trainer_index`); none
## given, the first's. Two trainers each send their own to their place.
var trainer_indexes: Array[Array] = [[], []]
## The items each trainer's AI may use and how many (step 7b), by
## `trainers`' order: a copy of its bag, which the battle uses up.
var trainer_bags: Array[Dictionary] = []
## The trainers fighting beside the player (step 8; two in a triple, as
## the reference's): each one's Pokémon after the party's on the player's
## side (`trainer_indexes` 1, then 2), dealt in turn with the player's
## (`WgBattle` places them), thinking at its AI level, using its bag in
## `ally_bags`; none, the player alone.
var allies: Array[WgTrainer] = []
var ally_bags: Array[Dictionary] = []
## A Safari battle (feature 53): the first wild Pokémon against the player
## alone, its party out of it, who throws Safari Balls, bait or mud, or
## runs away (`battle_safari.gd`).
var safari := false
## The player may run away.
var can_flee := true
## The wild foe runs away as soon as it may, as the reference's roaming
## Pokémon: its AI thinks at level 3 while held, and the
## battle ends `foe_fled`.
var foe_flees := false
## Losing does not send the player back (step 3).
var can_lose := false
## Beside an ally, the battle goes on once the player's own are down, the
## ally fighting alone until it wins or falls (the reference's switch 48):
## lost only once both have none left.
var ally_can_win := false
## Experience (step 3): gained at all; by the scaled formula; only by those
## that met the foe; the Exp. Share in the bag.
var experience := true
var scaled_experience := false
var hard_experience := false
var exp_share := false
## Whether a Pokémon would evolve by level now (its experience × 1.2):
## `func(pokemon: WgPokemon) -> bool`; none: never.
var evolves := Callable()
## Each stat's most EVs, and the total's (the `party` config's).
var ev_limits: Array[int] = [252, 510]
## The player's name, for "{player} used {item}." (step 4).
var player := ""
## Catching (step 4): refused (the `battle` config's `no_catch_flag`); and
## what the balls' rules read: the encounter came from a rod, the player
## surfs, stands in a cave, it is night.
var no_catch := false
## The Nuzlocke mode (`WgNuzlockeService`): on, no fainted Pokémon revived;
## the zone locked, no ball thrown.
var nuzlocke := false
var catch_locked := false
var fishing := false
var surfing := false
var in_cave := false
var night := false
## The weather on at the start, for the whole battle, unsaid (step 6b):
## `rain`, `sunny`, `sandstorm`, `hail`, `snow`, `fog`, or one the game
## registered; empty, none. `play()` sets the map's.
var weather: StringName = &""
## Where the battle is fought (design 41, batch 12), as the reference's
## location: `grass`, `cave`, `water`… (Secret Power's effect); empty,
## regular ground. `play()` sets the tile's under the player (its
## `battle_place` data). An active terrain goes first (`current_place()` of
## `WgBattle`).
var place: StringName = &""
## Whether the battle is fought outside (Burmy's cloak as it ends):
## `play()` sets the current map's `outside`.
var outside := false
## The foe's first Pokémon sent out comes without a ball, gliding in from
## the right (the `battle` config's `no_ball_flag`); the screen clears it
## once it came.
var foe_without_ball := false
## How many species the player has caught (the critical capture's chance),
## and whether a species was caught before: `func(species: StringName) ->
## bool`; none: never.
var caught_count := 0
var caught := Callable()
## Whether the player is asked to switch when the trainer's Pokémon fainted
## (step 7c): the `battle_style` option.
var offers_switch := true
## The id of its transition (step 9), a wild one's or a trainer's; one the
## transition does not know is its default. `play()` sets the `battle`
## config's `transition_variable`.
var transition := 0
## The player's picture from behind (step 9), its frames one under the
## other; null: `play()` takes the `battle` config's `player_picture`,
## through the `battle_player_picture` hook.
var player_picture: Texture2D
## A doll's pictures (Substitute), from the front and from behind; null:
## `play()` takes the `battle` config's, and with none there the Pokémon
## keeps its own.
var substitute_front: Texture2D
var substitute_back: Texture2D
## The Bait's and the Mud's pictures in a Safari battle, their frames one
## under the other; null: `play()` takes the `safari` config's.
var bait_picture: Texture2D
var mud_picture: Texture2D
## Its own script (step 11), called at its moments; null: none.
var battle_script: WgBattleScript


## A wild battle against `foe`, the party's Pokémon on the player's side.
static func wild(party: Array, foe: Array) -> WgBattleSetup:
	var setup := WgBattleSetup.new()
	setup.sides = [party.duplicate(), foe.duplicate()]
	return setup
