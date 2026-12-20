## A trainer the player fights (feature 33, step 7): who it is, its
## Pokémon, its bag, its mind, its money, its words, its pictures and
## musics. Its Pokémon are made fresh for each battle. Its texts are
## labels (`Wildgrass.texts.label()`): a key or words. The game's folder
## `trainers` holds them (`<id>.tres`), read at start.
class_name WgTrainer
extends Resource

const _BattleCap := preload("res://addons/wildgrass/battle/battle_cap.gd")

@export var id: StringName = &""
## Its class ("Youngster") and its name ("Joey").
@export var title := ""
@export var name := ""
## Its Pokémon, in order, each the maker's options (`Wildgrass.pokemon.make`)
## with its `species` and its `level`, or a level drawn from `min_level` to
## `max_level`: `form`, `shiny`, `shiny_rate`, `gender`, `nature`,
## `ability`, `held_item`, `moves`, `ivs`, `evs`, `friendship`,
## `nickname`, `ball`; a `form` of -1 is drawn for each battle among its
## species' forms below 30, as the reference's (`group_form()` of
## `WgPokemonService`). A row may hold a Pokémon ready instead
## (`pokemon`, a `WgPokemon`, as a script's): each battle fights a copy.
@export var party: Array[Dictionary] = []
## The items it may use in battle and how many: its AI's (a copy each
## battle).
@export var bag: Dictionary[StringName, int] = {}
## It fights two at a time (step 8): its first two come together, each
## replaced by its next.
@export var double := false
## It fights three at a time, alone (a triple): its first three come
## together, each replaced by its next; `double` then unread.
@export var triple := false
## It fights in rotation, alone (feature 46): its first three come
## together, one at the front, two at its back; `double` and `triple`
## then unread. Beside another trainer, unread.
@export var rotation := false
## Its AI's level, 0 to 7: what it sees and may do (the `battle` config's
## `ai_levels`).
@export_range(0, 7) var ai := 1
## The money won from it: this times its last Pokémon's level.
@export var money := 0
## What it says once the player won, and once the player lost; empty:
## nothing.
@export_multiline var won_text := ""
@export_multiline var lost_text := ""
## Its picture in battle.
@export var picture: Texture2D
## Its artworks as its battle starts (step 9: the sixth generation's VS):
## the big one, else its `picture`; the small one coming first, else the
## big one.
@export var artwork_big: Texture2D
@export var artwork_small: Texture2D
## Its bar and its mugshot as a gym leader's or Team Rocket's battle
## starts (step 9: trainer transitions 3, 10 and 11); none: not drawn,
## the rest plays.
@export var vs_bar: Texture2D
@export var mugshot: Texture2D
## Its musics (names in the music folder): its battle's, once the player
## won, once the player lost, as it spots the player. Empty: the `audio`
## config's (`trainer_battle`, `trainer_victory`, none, `trainer_eye`).
@export var music: StringName = &""
@export var won_music: StringName = &""
@export var lost_music: StringName = &""
@export var eye_music: StringName = &""
## Its battles' own script: a game's script extending `WgBattleScript`, a
## new one each battle (`start_trainer()`'s `battle_script` option goes
## first). None: no script.
@export var battle_script: GDScript


## Its Pokémon, made by `maker` as its rows say: a range's level drawn;
## a Pokémon ready, a copy. A row of an unknown species is left out,
## logged by the maker.
func make_party(maker: WgPokemonService) -> Array[WgPokemon]:
	var made: Array[WgPokemon] = []
	for row in party:
		if row.get("pokemon") is WgPokemon:
			made.append(_BattleCap.copy(row["pokemon"]))
			continue
		var level := int(row.get("level", 0))
		if row.has("min_level"):
			var lowest := int(row["min_level"])
			level = maker.draw(lowest, maxi(int(row.get("max_level", lowest)), lowest))
		var species := StringName(str(row.get("species", "")))
		var options := row
		if int(row.get("form", 0)) == -1:
			options = row.duplicate()
			options["form"] = maker.group_form(species, -1)
		# The maker reads its options, not the species nor the levels.
		var pokemon := maker.make(species, level, options)
		if pokemon != null:
			made.append(pokemon)
	return made
