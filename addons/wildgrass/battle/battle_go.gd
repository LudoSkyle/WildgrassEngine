## The player's words sending a Pokémon out and calling it back (feature
## 33), by the foe's HP. Each takes the battle.
extends RefCounted

## The player's words sending a Pokémon out, by the foe's HP share: the
## first share it reaches, as the main games.
const GO_WORDS := [
	[0.7, ""], [0.4, ".in_charge"], [0.25, ".for_it"], [0.1, ".little_more"], [0.0, ".weak"]
]
## Calling one back, by the share of the foe's HP taken since it came out
## (none: `.switch`): the first share it is under.
const COME_BACK_WORDS := [[0.25, ""], [0.5, ".enough"], [0.7, ".ok"], [INF, ".good_job"]]


## "Go! {pokemon}!" or another word by the foe's HP; that share is kept for
## its recall (the reference draws them by HP modulo 5 and 2: two never
## show). Two sent together (a double's start): "Go! {pokemon} and
## {other}!"; three (a triple's): "Go! {pokemon}, {other}, and {third}!".
static func say_go(battle: WgBattle, sent: Array[WgBattler]) -> void:
	var share := foe_share(battle)
	for battler in sent:
		battler.foe_share_seen = share
	if sent.size() > 2:
		var values := {"pokemon": sent[0].name(), "other": sent[1].name(), "third": sent[2].name()}
		battle.say("wg.battle.go.three", values)
		return
	if sent.size() > 1:
		battle.say("wg.battle.go.two", {"pokemon": sent[0].name(), "other": sent[1].name()})
		return
	for words: Array in GO_WORDS:
		if share >= words[0]:
			battle.say("wg.battle.go" + words[1], {"pokemon": sent[0].name()}, sent[0])
			return


## "{pokemon}, come back!" or another word by the share of the foe's HP
## taken since `gone` came out.
static func come_back(battle: WgBattle, gone: WgBattler) -> void:
	var taken := gone.foe_share_seen - foe_share(battle)
	var word := ".switch"
	if taken > 0.0:
		for words: Array in COME_BACK_WORDS:
			if taken < words[0]:
				word = words[1]
				break
	battle.say("wg.battle.come_back" + word, {"pokemon": gone.name()}, gone)


## The foe's HP share now: its first standing on the field, else its
## first; 1 with none.
static func foe_share(battle: WgBattle) -> float:
	var foe := battle.active(1)
	for position in battle.places():
		var standing := battle.active(1, position)
		if standing != null and standing.is_alive():
			foe = standing
			break
	return float(foe.hp) / foe.max_hp if foe != null and foe.max_hp > 0 else 1.0
