extends GdUnitTestSuite

# A double battle's words in a Studio project (feature 33, step 8): two wild
# Pokémon appearing, the player's two sent out, a lone trainer's two, two
# trainers challenging and beaten, the player's beside an ally, a ball
# refused, a switch already chosen, Follow Me, Helping Hand, the Pledges
# and Telepathy; Studio's lines, a trainer said for one in French.

const EngineWords := preload("res://tests/support/engine_words.gd")
const World := preload("res://tests/support/walking_world.gd")
const StudioProject := preload("res://tests/studio/support/studio_project.gd")
const StudioWords := preload("res://tests/studio/support/studio_words.gd")

var _world: World
var _studio: StudioProject.Studio


func before_test() -> void:
	StudioWords.add()
	_world = World.new(self)


func after_test() -> void:
	StudioWords.remove()
	if _studio != null:
		_studio.uninstall()
	EngineWords.reset()
	TranslationServer.set_locale("en")
	_world.root.free()
	_world.cleanup()


## Writes Studio's file `file` with `lines` (`{line: [en, fr]}`).
func _write(file: int, lines: Dictionary, count: int) -> void:
	var rows := PackedStringArray(["en,fr"])
	for line in count:
		rows.append('"%s","%s"' % lines.get(line, ["x", "x"]))
	_world.sandbox.write("Data/Text/Dialogs/%d.csv" % file, "\n".join(rows) + "\n")


func test_a_double_s_words_are_studio_s_lines_a_trainer_said_for_one() -> void:
	_write(
		100073,
		{
			2:
			[
				"A wild [VAR PKNAME(0000)] and [VAR PKNAME(0001)] appeared!",
				"Un [VAR PKNAME(0000)] et un [VAR PKNAME(0001)] sauvages apparaissent !"
			]
		},
		4
	)
	_write(
		100018,
		{
			10:
			[
				(
					"You are challenged by [VAR 010E(0000)] [VAR TRNAME(0001)] and"
					+ " [VAR 010E(0002)] [VAR TRNAME(0003)]!"
				),
				"[VAR 019E(0000)] et [VAR 019E(0002)] veulent se battre !"
			],
			13:
			[
				"Go! [VAR PKNICK(0000)] and [VAR PKNICK(0001)]!",
				"[VAR PKNICK(0000)] et [VAR PKNICK(0001)] ! Go !"
			],
			16:
			[
				(
					"[VAR 010E(0000)] [VAR TRNAME(0001)] sent out [VAR PKNICK(0002)]"
					+ " and [VAR PKNICK(0003)]!"
				),
				(
					"[VAR 019E(0000)] envoie[VAR NUMBRNCH(0000,0200)]nt un [VAR PKNICK(0002)]"
					+ " et un [VAR PKNICK(0003)] !"
				)
			],
			18:
			[
				"[VAR TRNAME(0000)] sent out [VAR PKNICK(0001)]!",
				"[VAR TRNAME(0000)] envoie [VAR PKNICK(0001)] !"
			],
			47:
			[
				(
					"You beat [VAR 010E(0000)] [VAR TRNAME(0001)] and [VAR 010E(0002)]"
					+ " [VAR TRNAME(0003)]!"
				),
				"[VAR 019E(0000)] et [VAR 019E(0002)] ont perdu !"
			],
		},
		80
	)
	_write(
		100020,
		{
			50:
			[
				"It’s no good! It’s impossible to aim unless there is only one Pokémon!",
				"Impossible de viser quand il y a plus d’un Pokémon !"
			],
			53:
			[
				"It’s impossible to aim without being focused!",
				"Il faut se concentrer pour bien lancer !"
			],
			83:
			[
				"[VAR PKNICK(0001)] has already been selected.",
				"[VAR PKNICK(0001)] a déjà été sélectionné."
			],
		},
		90
	)
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var values := {
		"title": "Jumelles",
		"name": "Lou",
		"pokemon": "Pikachu",
		"other": "Évoli",
		"other_title": "Topdresseur",
		"other_name": "Amy",
		"player": "Red"
	}
	var expected := {
		"wg.wild.appeared.two":
		["A wild Rattata and Pidgey appeared!", "Un Rattata et un Pidgey sauvages apparaissent !"],
		"wg.battle.go.two": ["Go! Pikachu and Évoli!", "Pikachu et Évoli ! Go !"],
		"wg.battle.trainer.sent_out.two":
		[
			"Jumelles Lou sent out Pikachu and Évoli!",
			"Jumelles Lou envoie un Pikachu et un Évoli !"
		],
		"wg.battle.player.sent_out": ["Red sent out Pikachu!", "Red envoie Pikachu !"],
		"wg.battle.trainer.challenge.two":
		[
			"You are challenged by Jumelles Lou and Topdresseur Amy!",
			"Jumelles Lou et Topdresseur Amy veulent se battre !"
		],
		"wg.battle.trainer.defeated.two":
		[
			"You beat Jumelles Lou and Topdresseur Amy!",
			"Jumelles Lou et Topdresseur Amy ont perdu !"
		],
		"wg.bag.two_foes":
		[
			"It’s no good! It’s impossible to aim unless there is only one Pokémon!",
			"Impossible de viser quand il y a plus d’un Pokémon !"
		],
		"wg.bag.not_focused":
		[
			"It’s impossible to aim without being focused!",
			"Il faut se concentrer pour bien lancer !"
		],
		"wg.battle.already_chosen":
		["Pikachu has already been selected.", "Pikachu a déjà été sélectionné."],
	}
	for language: int in 2:
		_world.texts.language = ["en", "fr"][language]
		for key: String in expected:
			var given := values.duplicate()
			if key == "wg.wild.appeared.two":
				given = {"name": "Rattata", "other": "Pidgey"}
			assert_str(_world.texts.label(key, given)).is_equal(expected[key][language])


func test_follow_me_and_helping_hand_say_studio_s_lines() -> void:
	var lines := {
		670:
		[
			"[VAR PKNICK(0000)] became the center of attention!",
			"[VAR PKNICK(0000)] devient le centre d’attention !"
		],
		1050:
		[
			"[VAR PKNICK(0000)] is ready to help [VAR PKNICK(0001)]!",
			"[VAR PKNICK(0000)] est prêt à aider [VAR PKNICK(0001)] !"
		],
	}
	_write(100019, lines, 1060)
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var values := {"pokemon": "Pikachu", "other": "Évoli"}
	var expected := {
		"wg.battle.center_of_attention":
		["Pikachu became the center of attention!", "Pikachu devient le centre d’attention !"],
		"wg.battle.helping_hand":
		["Pikachu is ready to help Évoli!", "Pikachu est prêt à aider Évoli !"],
	}
	for language: int in 2:
		_world.texts.language = ["en", "fr"][language]
		for key: String in expected:
			assert_str(_world.texts.label(key, values)).is_equal(expected[key][language])


func test_the_pledges_and_telepathy_say_studio_s_lines() -> void:
	_write(
		100018,
		{
			170:
			[
				"A rainbow appeared in the sky on your team’s side!",
				"Un arc-en-ciel apparaît au-dessus de votre équipe !"
			],
			193:
			[
				"The two moves have become one! It’s a combined move!",
				"Les deux capacités se sont combinées !"
			],
		},
		200
	)
	var waiting := "is waiting for [VAR PKNICK(0001)]’s move..."
	_write(
		100019,
		{
			469:
			[
				"[VAR PKNICK(0000)] avoids attacks by its ally Pokémon!",
				"[VAR PKNICK(0000)] ne peut pas être attaqué par ses alliés !"
			],
			1152:
			["[VAR PKNICK(0000)] %s" % waiting, "[VAR PKNICK(0000)] attend [VAR PKNICK(0001)]…"],
			1156: ["The wild [VAR PKNICK(0000)] %s" % waiting, "x"],
			1158: ["The opposing [VAR PKNICK(0000)] %s" % waiting, "x"],
			1162:
			[
				"[VAR PKNICK(0000)] is hurt by the sea of fire!",
				"[VAR PKNICK(0000)] est plongé dans un océan de feu !"
			],
		},
		1170
	)
	TranslationServer.clear()
	_studio = StudioProject.install(_world)
	var values := {"pokemon": "Pikachu", "other": "Évoli"}
	var expected := {
		"wg.battle.rainbow":
		[
			"A rainbow appeared in the sky on your team’s side!",
			"Un arc-en-ciel apparaît au-dessus de votre équipe !"
		],
		"wg.battle.pledge.joined":
		[
			"The two moves have become one! It’s a combined move!",
			"Les deux capacités se sont combinées !"
		],
		"wg.battle.telepathy":
		[
			"Pikachu avoids attacks by its ally Pokémon!",
			"Pikachu ne peut pas être attaqué par ses alliés !"
		],
		"wg.battle.pledge.waiting":
		["Pikachu is waiting for Évoli’s move...", "Pikachu attend Évoli…"],
		"wg.battle.sea_of_fire.hurt":
		["Pikachu is hurt by the sea of fire!", "Pikachu est plongé dans un océan de feu !"],
	}
	for language: int in 2:
		_world.texts.language = ["en", "fr"][language]
		for key: String in expected:
			assert_str(_world.texts.label(key, values)).is_equal(expected[key][language])
	_world.texts.language = "en"
	assert_str(_world.texts.label("wg.battle.pledge.waiting.wild", values)).is_equal(
		"The wild Pikachu is waiting for Évoli’s move..."
	)
	assert_str(_world.texts.label("wg.battle.pledge.waiting.foe", values)).is_equal(
		"The opposing Pikachu is waiting for Évoli’s move..."
	)
