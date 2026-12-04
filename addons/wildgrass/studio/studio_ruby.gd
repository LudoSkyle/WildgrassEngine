## Translates the Ruby of Studio's scripts into GDScript in Studio's words
## (feature 22), running nothing: a condition into an expression, a
## script's lines into statements, by fixed rules (see the design), or not
## at all if a part is not one Studio's context has. The output is written
## one way only, so that it can be read back and compared:
## - GDScript's precedences (`or` 1, `and` 2, `not` 3, comparisons 4, `+ -` 5,
##   `* / %` 6, unary `-` 7, a value 8); parentheses only where they are
##   needed: a left operand of lower precedence, a right one of lower or the
##   same, either side of a comparison of the same;
## - one space around an operator, `name(a, b)`, `[a, b]`, keyword arguments
##   as a Dictionary last, `{key = value}`;
## - `gv[n]` as `gv(n)`, `@x` read as `memory.get("x")`, written
##   `memory["x"] = …`, `:name` as `&"name"`, strings in double quotes;
## - a local declared first, `var name: Variant`, then set where Ruby sets it;
##   `if … elsif … else … end` as GDScript's blocks, a tab deeper; a comment
##   (`# …`) left out.
extends RefCounted

const _StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const PRECEDENCE: Dictionary[String, int] = {
	"or": 1, "and": 2, "not": 3, "==": 4, "!=": 4, "<": 4, ">": 4, "<=": 4, ">=": 4,
	"+": 5, "-": 5, "*": 6, "/": 6, "%": 6, "neg": 7, "value": 8,
}
## The members of what Studio's words give: a character, the text variables.
const CHARACTER_MEMBERS: Array[String] = [
	"x", "y", "z", "direction", "front_system_tag", "offset_screen_x", "offset_screen_y", "offset_shadow_screen_x", "offset_shadow_screen_y", "shadow_disabled",
]
const CHARACTER_WRITTEN: Array[String] = [
	"z", "direction", "offset_screen_x", "offset_screen_y", "offset_shadow_screen_x", "offset_shadow_screen_y", "shadow_disabled",
]
const CHARACTER_METHODS: Array[String] = [
	"moveto", "reset_follower", "leave_cycling_state", "animate_from_charset", "cancel_charset_animation", "wait_charset_animation",
	"set_follower", "find_path", "stop_path", "emotion", "set_appearance_set", "enter_in_fishing_state", "leave_fishing_state",
	"enter_in_giving_pokemon_state", "enter_in_taking_pokemon_state",
]
## The trainer's (`$trainer`): read and written, called.
const TRAINER_MEMBERS: Array[String] = ["name"]
const TRAINER_METHODS: Array[String] = ["define_gender", "set_gender"]
const TRAINER := "$trainer"
## The map's view's (`gm`) and the followers' line's (`follow_me`), called.
const MAP_METHODS: Array[String] = ["scroll_up", "scroll_down", "scroll_left", "scroll_right"]
const FOLLOW_ME_METHODS: Array[String] = ["smart_disable", "smart_enable", "update", "reset_position"]
## A module's last name, in snake_case, Studio's context has as a word.
const MODULES: Array[String] = ["follow_me"]
const TEXT_METHODS: Array[String] = ["set_variable", "unset_variable", "reset_variables"]
## A Pokémon's (`$actors[i]`, `pokemon_from_hash(…)`): read, written, called.
const POKEMON_MEMBERS: Array[String] = ["id", "db_symbol", "form", "level", "loyalty", "shiny", "hp", "max_hp", "given_name", "name"]
const POKEMON_WRITTEN: Array[String] = ["form", "loyalty", "given_name", "hp"]
const POKEMON_METHODS: Array[String] = ["egg", "dead", "cure"]
## The bag's (`$bag`): called; read and written.
const BAG_METHODS: Array[String] = ["add_item", "remove_item", "contain_item", "has_item", "item_quantity"]
const BAG_MEMBERS: Array[String] = ["locked"]
## `$actors`'s and `$pokemon_party`'s, called.
const ACTORS_METHODS: Array[String] = ["empty", "size"]
const PARTY_METHODS: Array[String] = ["heal_party", "pokemon_alive", "size", "empty", "full"]
## Studio's named variables and switches (`<module>::Var::Party_Menu_Sel`,
## `::<module>::Sw::Gender`, whatever their module): their numbers.
const NAMED_VARIABLES: Dictionary[String, int] = {"Player_ID": 1, "Pokedex_Seen": 2, "Pokedex_Catch": 3, "Boxes_Current": 4, "EnteredNumber": 5, "Max_Pokemon_Select": 6, "Trainer_Battle_ID": 8, "PAR_DatID": 9, "TJN_Hour": 10, "TJN_Min": 11, "TJN_Sec": 12, "TJN_WDay": 13, "TJN_Week": 14, "TJN_Month": 15, "TJN_MDay": 16, "TJN_Tone": 17, "FM_N_Human": 18, "FM_N_Pokem": 19, "FM_N_Friend": 20, "FM_Sel_Foll": 21, "E_Dig_ID": 23, "E_Dig_X": 24, "E_Dig_Y": 25, "TMP1": 26, "TMP2": 27, "TMP3": 28, "TMP4": 29, "TMP5": 30, "TrainerTransitionType": 31, "MapTransitionID": 32, "AI_LEVEL": 34, "Second_Trainer_ID": 35, "Allied_Trainer_ID": 36, "Third_Trainer_ID": 37, "Second_Allied_Trainer_ID": 38, "CoinCase": 41, "SootSack": 42, "Party_Menu_Sel": 43, "E_Return_ID": 47, "E_Return_X": 48, "E_Return_Y": 49, "BT_Mode": 50, "Current_Player_ID": 51, "Contest_Coordinator1_ID": 52, "Contest_Coordinator2_ID": 53, "Contest_Coordinator3_ID": 54, "Last_Contest_Final_Place": 55, "Last_Contest_Final_Score": 56}
const NAMED_SWITCHES: Dictionary[String, int] = {"Gender": 1, "CharaShadow": 2, "ThroughEvent": 3, "NoSurfContact": 4, "EV_Acted": 5, "TJN_RealTime": 7, "TJN_NoTime": 8, "SYS_Stored": 9, "TJN_Enabled": 10, "TJN_DayTime": 11, "TJN_NightTime": 12, "TJN_MorningTime": 13, "TJN_SunsetTime": 14, "WRP_Transition": 15, "Nuzlocke_ENA": 16, "EV_AccroBike": 17, "FM_NoReset": 18, "FM_Enabled": 19, "Env_CanFly": 20, "Env_CanDig": 21, "Env_FM_REP": 22, "EV_Bicycle": 23, "EV_Strength": 24, "MSG_Recalibrate": 25, "MSG_ChoiceOnTop": 26, "MSG_Ponctuation": 27, "MSG_Noturn": 28, "FollowMe_LetsGoMode": 29, "BT_PhaseUpdate": 30, "BT_Phase1": 31, "BT_Phase2": 32, "BT_Phase3": 33, "BT_Wild_Flee": 34, "BT_Player_Flee": 35, "BT_Defeat": 36, "BT_Victory": 37, "BT_Catch": 38, "MixWeather": 39, "BT_HardExp": 40, "BT_NoEscape": 41, "BT_NoExp": 42, "BT_NoCatch": 43, "BT_NO_MOVE_WHEN_DEFAULT": 44, "BT_NO_BALL_ANIMATION": 45, "BT_AUTHORIZE_DEFEAT_NUZLOCKE": 46, "BT_Party_Menu_Reminder": 47, "BT_AI_CAN_WIN": 48, "DISABLE_BATTLEBACK_RESET": 49, "BT_ScaledExp": 50, "WATER_REFLECTION_DISABLED": 51, "EV_Run": 52, "EV_CanRun": 53, "EV_TurnRapids": 54, "EV_Flash": 55, "WT_Rain": 56, "WT_Sunset": 57, "WT_Sandstorm": 58, "WT_Snow": 59, "WT_Fog": 60, "Env_Detection": 75, "CantLeaveBike": 76, "OW_Poison": 77, "Alola": 96, "RuinsVictory": 97, "FM_WasEnabled": 98, "Pokedex_Nat": 99, "Pokedex": 100}
## Studio's temporary state (`$game_temp`): its members read.
const GAME_TEMP := "$game_temp"
const GAME_TEMP_MEMBERS: Array[String] = ["temp_team"]
## Ruby's words a local cannot be, and GDScript's a local name cannot take.
const RESERVED: Array[String] = [
	"if", "elsif", "else", "end", "then", "unless", "while", "until", "do", "return", "true", "false", "nil", "self", "and", "or", "not",
	"var", "func", "pass", "match", "signal", "class", "const", "enum", "static", "await", "super", "in", "is", "as", "break",
	"continue", "for", "elif", "gp", "gm", "gv", "gs",
]
## The words a script waits for: called as statements, they are awaited.
const AWAITED: Array[String] = ["call_party_menu"]
## Studio's globals and modules, as Studio's words name them.
const CHARACTERS: Array[String] = ["gp", "$game_player"]
const VARIABLES: Array[String] = ["gv", "$game_variables"]
const SWITCHES: Array[String] = ["gs", "$game_switches"]
const TEXT_MODULE := "PFM::Text"
const ACTORS := "$actors"
const PARTY := "$pokemon_party"
const BAG := "$bag"
const WILD_BATTLE := "$wild_battle"
## The wild encounters' (`$wild_battle`, feature 31): called.
const WILD_METHODS: Array[String] = ["check_fishing_chances", "any_fish", "any_hidden_pokemon"]

## The methods of the words (a method of the script context, with its
## inherited ones): a call to any other is not translated.
var words: Dictionary[String, bool] = {}
## The first part not translated, its method as `method_of` names it.
var unread := ""
## Names a script's method (the importer's report).
var method_of := Callable()

var _tokens: Array[String] = []
## The script's locals, in the order Ruby first sets them.
var _locals: Array[String] = []
var _at := 0
var _failed := false
var _word_end := RegEx.create_from_string("^[A-Za-z0-9_]$")
var _scanner := RegEx.create_from_string("[ \\t\\r]*(\\n|;|&&|\\|\\||==|!=|>=|<=|\\+=|-=|::|[A-Za-z_$@][\\w]*[?!]?|:[A-Za-z_]\\w*[?!]?|\\d+\\.\\d+|\\d+|'(?:[^'\\\\]|\\\\.)*'|\"(?:[^\"\\\\]|\\\\.)*\"|\\S)")


## Reads the words of `context` (a script extending `WgScriptContext`).
func use_words_of(context: Script) -> void:
	words.clear()
	for method: Dictionary in context.get_script_method_list():
		if not String(method["name"]).begins_with("_"):
			words[method["name"]] = true


## `ruby`, a condition, as a GDScript expression; "" if not translated
## (`unread` says what).
func condition(ruby: String) -> String:
	if not _start(ruby):
		return ""
	var made := _expression(0)
	if _failed or _at < _tokens.size():
		return _fail(ruby)
	return made[0]


## `ruby`, a script's lines, as GDScript statements; "" if not translated.
func statements(ruby: String) -> String:
	if not _start(ruby):
		return ""
	var lines := _block([])
	if _failed or _at < _tokens.size() or lines.is_empty():
		return _fail(ruby)
	var declared: Array[String] = []
	for local in _locals:
		declared.append("var %s: Variant" % local)
	return "\n".join(declared + lines)


## The statements up to one of `stops` (left to take) or the end.
func _block(stops: Array[String]) -> Array[String]:
	var lines: Array[String] = []
	while _at < _tokens.size() and not _peek() in stops:
		if _peek() in ["\n", ";"]:
			_at += 1
			continue
		if _peek() == "if":
			lines.append_array(_if())
		else:
			var line := _statement()
			if not _failed and not _peek() in ["\n", ";", ""] + stops:
				_fail(line)
			lines.append(line)
		if _failed:
			return []
	return lines


## Ruby's `if`, its `elsif`s and `else`, to its `end`.
func _if() -> Array[String]:
	var lines: Array[String] = []
	var keyword := "if"
	while true:
		_at += 1
		var condition := _expression(0)
		_take("then")
		if _failed:
			return []
		lines.append("%s %s:" % [keyword, condition[0]])
		lines.append_array(_indented(_block(["elsif", "else", "end"])))
		if _failed or _peek() != "elsif":
			break
		keyword = "elif"
	if _take("else"):
		lines.append("else:")
		lines.append_array(_indented(_block(["end"])))
	if not _failed and not _take("end"):
		_fail("if")
	return lines


## `lines` a tab deeper; `pass` for none.
static func _indented(lines: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for line in lines:
		for part in line.split("\n"):
			found.append("\t" + part)
	return found if not found.is_empty() else ["\tpass"] as Array[String]


func _start(ruby: String) -> bool:
	_tokens.clear()
	_locals.clear()
	_at = 0
	_failed = false
	unread = ""
	var depth := 0
	var position := 0
	while position < ruby.length():
		var found := _scanner.search(ruby, position)
		if found == null or found.get_end() == position:
			break
		var token := found.get_string(1)
		position = found.get_end()
		# A comment, to the end of its line.
		if token == "#":
			var line_end := ruby.find("\n", position)
			position = line_end if line_end >= 0 else ruby.length()
			continue
		if token in ["(", "[", "{"]:
			depth += 1
		elif token in [")", "]", "}"]:
			depth -= 1
		# A line goes on inside brackets.
		if token == "\n" and depth > 0:
			continue
		# `reverse:true`, a keyword argument, not a name then a symbol.
		var start := found.get_start(1)
		if token.length() > 1 and token.begins_with(":") and token != "::" and start > 0 and _word_end.search(ruby.substr(start - 1, 1)) != null:
			_tokens.append(":")
			_tokens.append(token.substr(1))
			continue
		_tokens.append(token)
	if ruby.contains("#{"):
		_fail(ruby)
		return false
	return true


func _fail(part: String) -> String:
	_failed = true
	if unread.is_empty():
		unread = str(method_of.call(part)) if method_of.is_valid() else part
	return ""


func _peek(offset := 0) -> String:
	return _tokens[_at + offset] if _at + offset < _tokens.size() else ""


func _take(token: String) -> bool:
	if _peek() == token:
		_at += 1
		return true
	return false


## One statement: a call, or an assignment to a variable, a switch, a
## character's direction, the memory.
func _statement() -> String:
	var start := _at
	var target := _peek()
	if target in VARIABLES + SWITCHES and _peek(1) == "[":
		_at += 2
		var index := _expression(0)
		if _failed or not _take("]"):
			return _fail(target)
		var operator := _peek()
		if not operator in ["=", "+=", "-="] or (operator != "=" and target in SWITCHES):
			_at = start
		else:
			_at += 1
			var right := _expression(0)
			if _failed:
				return ""
			var setter := "set_gv" if target in VARIABLES else "set_gs"
			if operator == "=":
				return "%s(%s, %s)" % [setter, index[0], right[0]]
			var read := ["gv(%s)" % index[0], PRECEDENCE["value"]]
			var sum := _binary(read, operator.substr(0, 1), right)
			return "%s(%s, %s)" % [setter, index[0], sum[0]]
	# A local: Ruby's lower-case name set.
	if target.is_valid_identifier() and target == target.to_lower() and not target in RESERVED and _peek(1) in ["=", "+=", "-="]:
		var operator := _peek(1)
		if operator != "=" and not target in _locals:
			return _fail(target)
		_at += 2
		var set_to := _expression(0)
		if _failed:
			return ""
		if not target in _locals:
			_locals.append(target)
		return "%s %s %s" % [target, operator, set_to[0]]
	if target.begins_with("@") and _peek(1) == "=":
		_at += 2
		var value := _expression(0)
		return "memory[\"%s\"] = %s" % [target.substr(1), value[0]] if not _failed else ""
	_at = start
	var made := _expression(0)
	if _failed:
		return ""
	if _peek() in ["=", "+=", "-="] and _writable(made[0]):
		return _assign(made[0])
	if not made[0].ends_with(")"):
		return _fail(made[0])
	for word in AWAITED:
		if made[0].begins_with(word + "("):
			return "await " + made[0]
	return made[0]


## `target`, a member written, then its operator and value at the cursor;
## Ruby's `a = b = value` as `b = value`, then `a = b`.
func _assign(target: String) -> String:
	var operator := _peek()
	_at += 1
	var value := _expression(0)
	if _failed:
		return ""
	if operator == "=" and _peek() == "=" and _writable(value[0]):
		var inner := _assign(value[0])
		return "%s\n%s = %s" % [inner, target, value[0]] if not _failed else ""
	return "%s %s %s" % [target, operator, value[0]]


## True if `text` is a member Studio's scripts write: a character's, a
## Pokémon's.
func _writable(text: String) -> bool:
	var dot := text.rfind(".")
	if dot <= 0:
		return false
	var base := text.substr(0, dot)
	var member := text.substr(dot + 1)
	return _is_character(base) and member in CHARACTER_WRITTEN or _is_pokemon_member(text, POKEMON_WRITTEN) or base == "game_trainer" and member in TRAINER_MEMBERS \
		or base == "bag" and member in BAG_MEMBERS


## True if `text` is a character of Studio's words: `gp`, `ge(…)`,
## `get_character(…)`, nothing after it.
func _is_character(text: String) -> bool:
	if text == "gp":
		return true
	for start: String in ["ge(", "get_character("]:
		if text.begins_with(start) and text.ends_with(")") and _closes_at_end(text, start.length() - 1):
			return true
	return false


## An expression whose precedence is above `floor`: [text, precedence].
func _expression(floor: int) -> Array:
	var left := _unary()
	while not _failed:
		var operator := _operator()
		if operator.is_empty() or PRECEDENCE[operator] <= floor:
			break
		_at += 1
		var right := _expression(PRECEDENCE[operator])
		if _failed:
			break
		if PRECEDENCE[operator] == 4 and _operator() != "" and PRECEDENCE[_operator()] == 4:
			_fail("a chained comparison")
			break
		left = _binary(left, operator, right)
	return left


## The operator at the cursor, as GDScript writes it; "" if none.
func _operator() -> String:
	var token := _peek()
	match token:
		"&&", "and":
			return "and"
		"||", "or":
			return "or"
		"==", "!=", "<", ">", "<=", ">=", "+", "-", "*", "/", "%":
			return token
	return ""


func _binary(left: Array, operator: String, right: Array) -> Array:
	var level: int = PRECEDENCE[operator]
	var left_text: String = left[0]
	var right_text: String = right[0]
	if left[1] < level or (level == 4 and left[1] == 4):
		left_text = "(%s)" % left_text
	if right[1] <= level:
		right_text = "(%s)" % right_text
	return ["%s %s %s" % [left_text, operator, right_text], level]


func _unary() -> Array:
	if _take("!"):
		var inner := _unary()
		return ["not " + (("(%s)" % inner[0]) if inner[1] < 3 else inner[0]), 3]
	if _take("not"):
		var inner := _expression(3)
		return ["not " + (("(%s)" % inner[0]) if inner[1] < 3 else inner[0]), 3]
	if _take("-"):
		var inner := _unary()
		return ["-" + (("(%s)" % inner[0]) if inner[1] < 7 else inner[0]), 7]
	return _postfix(_primary())


## A value: a literal, a word's call, a variable, a switch, a character, the
## memory, a group.
func _primary() -> Array:
	var token := _peek()
	if token == "":
		_fail("an expression cut short")
		return ["", 8]
	_at += 1
	if token == "(":
		var inner := _expression(0)
		if not _take(")"):
			_fail("(")
		return inner
	if token == "[":
		var items := _arguments("]")
		return ["[%s]" % ", ".join(items), 8]
	if token.is_valid_int() or token.is_valid_float():
		return [str(int(token)) if token.is_valid_int() else str(float(token)), 8]
	if token.begins_with("'") or token.begins_with("\""):
		return [quoted(_unquoted(token)), 8]
	# A named variable or switch: `<module>::Var::<name>`, after `::` or not.
	if token == "::" and _peek(1) == "::":
		token = _peek()
		_at += 1
	if token.is_valid_identifier() and _peek() == "::" and _peek(1) in ["Var", "Sw"] and _peek(2) == "::":
		var named: Dictionary[String, int] = NAMED_VARIABLES if _peek(1) == "Var" else NAMED_SWITCHES
		var constant := _peek(3)
		_at += 4
		if not named.has(constant):
			_fail(constant)
			return ["", 8]
		return [str(named[constant]), 8]
	if token.begins_with(":") and token.length() > 1:
		if token.ends_with("?") or token.ends_with("!"):
			_fail(token)
		return ["&\"%s\"" % token.substr(1), 8]
	match token:
		"true", "false":
			return [token, 8]
		"nil":
			return ["null", 8]
	if token in VARIABLES + SWITCHES:
		if not _take("["):
			_fail(token)
			return ["", 8]
		var index := _expression(0)
		if not _take("]"):
			_fail(token)
		return ["%s(%s)" % ["gv" if token in VARIABLES else "gs", index[0]], 8]
	if token == GAME_TEMP:
		return ["game_temp", 8]
	if token in CHARACTERS:
		return ["gp", 8]
	if token == "$game_map" and _peek() == "." and _peek(1) == "events" and _peek(2) == "[":
		_at += 3
		var index := _expression(0)
		if not _take("]"):
			_fail(token)
		return ["get_character(%s)" % index[0], 8]
	if token in ["$game_map", "gm"]:
		return ["gm", 8]
	if token.begins_with("@"):
		return ["memory.get(\"%s\")" % token.substr(1), 8]
	if token == "PFM" and _peek() == "::" and _peek(1) == "Text":
		_at += 2
		return ["text", 8]
	if token == "PFM" and _peek() == "::" and _peek(1) == "Pokemon" and _peek(2) == "." and _peek(3) == "generate_from_hash" and _peek(4) == "(":
		_at += 5
		return ["pokemon_from_hash(%s)" % ", ".join(_arguments(")")), 8]
	if token[0] == token[0].to_upper() and token[0] != token[0].to_lower() and _peek() == "::":
		var last := token
		while _take("::"):
			last = _peek()
			_at += 1
		var word := last.to_snake_case()
		if word in MODULES:
			return [word, 8]
		# A system tag (`::Game_Player::HeadButt`, `GameData::SystemTags::
		# WaterFall`): its number (feature 31).
		var tag := system_tag_number(last)
		if tag > 0:
			return [str(tag), 8]
		_fail(token)
		return ["", 8]
	if token == ACTORS:
		if not _take("["):
			return ["actors", 8]
		var index := _expression(0)
		if not _take("]"):
			_fail(token)
		return ["actors.at(%s)" % index[0], 8]
	if token == PARTY:
		return ["pokemon_party", 8]
	if token == TRAINER:
		return ["game_trainer", 8]
	if token == BAG:
		return ["bag", 8]
	if token == WILD_BATTLE:
		return ["wild_battle", 8]
	if token == "::" and _peek() != "" and _peek()[0] == _peek()[0].to_upper():
		token = _peek()
		_at += 1
	if token in _locals:
		return [token, 8]
	return _call(token)


## A word's call: `name`, `name(arguments)`; Ruby's final `?` dropped.
func _call(token: String) -> Array:
	var name := token.trim_suffix("?")
	if token.ends_with("!") or not words.has(name):
		_fail(token)
		return ["", 8]
	if not _take("("):
		return ["%s()" % name, 8]
	return ["%s(%s)" % [name, ", ".join(_arguments(")"))], 8]


## The arguments up to `closing`, keyword ones as a Dictionary last.
func _arguments(closing: String) -> Array[String]:
	var listed: Array[String] = []
	var named: Array[String] = []
	while not _failed and not _take(closing):
		if _peek() == "":
			_fail("an argument list cut short")
			break
		# `map_id = 21` in Ruby's arguments is an assignment: its value.
		if _peek(1) == "=" and _peek().is_valid_identifier():
			_at += 2
		if _peek(1) == ":" and _peek().is_valid_identifier():
			var key := _peek()
			_at += 2
			named.append("%s = %s" % [key, _expression(0)[0]])
		else:
			if not named.is_empty():
				_fail("an argument after a keyword one")
				break
			listed.append(_expression(0)[0])
		if not _take(",") and _peek() != closing:
			_fail("an argument list")
			break
	if not named.is_empty():
		listed.append("{%s}" % ", ".join(named))
	return listed


## `.member` and `.method(…)` after a value: a character's, the texts';
## a number's `.abs`.
func _postfix(value: Array) -> Array:
	while not _failed and _peek() == ".":
		var member := _peek(1).trim_suffix("?")
		_at += 2
		var is_text: bool = value[0] == "text"
		var is_character := _is_character(value[0])
		var is_pokemon := _is_pokemon(value[0])
		if is_text and member in TEXT_METHODS or is_character and member in CHARACTER_METHODS \
				or is_pokemon and member in POKEMON_METHODS or value[0] == "actors" and member in ACTORS_METHODS \
				or value[0] == "pokemon_party" and member in PARTY_METHODS or value[0] == "gm" and member in MAP_METHODS \
				or value[0] == "follow_me" and member in FOLLOW_ME_METHODS or value[0] == "game_trainer" and member in TRAINER_METHODS \
				or value[0] == "bag" and member in BAG_METHODS or value[0] == "wild_battle" and member in WILD_METHODS:
			var listed: Array[String] = []
			if _take("("):
				listed = _arguments(")")
			value = ["%s.%s(%s)" % [value[0], member, ", ".join(listed)], 8]
		elif value[0] == "game_temp" and member in GAME_TEMP_MEMBERS:
			value = ["game_temp.%s" % member, 8]
		elif value[0] == "game_temp.temp_team" and member == "empty" and _peek() != "(":
			value = ["game_temp.temp_team.is_empty()", 8]
		elif member == "abs" and _peek() != "(":
			# Ruby's `(a - b).abs`: GDScript's `abs()`.
			value = ["abs(%s)" % value[0], 8]
		elif is_character and member in CHARACTER_MEMBERS or is_pokemon and member in POKEMON_MEMBERS or value[0] == "game_trainer" and member in TRAINER_MEMBERS \
				or value[0] == "bag" and member in BAG_MEMBERS:
			value = ["%s.%s" % [value[0], member], 8]
		else:
			_fail("%s.%s" % [value[0], member])
	return value


## True if `text` is a Pokémon of Studio's words: `actors.at(…)`,
## `pokemon_from_hash(…)`, nothing after the call.
func _is_pokemon(text: String) -> bool:
	for start: String in ["actors.at(", "pokemon_from_hash("]:
		if text.begins_with(start) and text.ends_with(")") and _closes_at_end(text, start.length() - 1):
			return true
	return false


## True if `text` is a Pokémon's member among `members`.
func _is_pokemon_member(text: String, members: Array[String]) -> bool:
	var dot := text.rfind(".")
	return dot > 0 and text.substr(dot + 1) in members and _is_pokemon(text.substr(0, dot))


## True if the bracket opening at `open` closes at the end of `text`.
static func _closes_at_end(text: String, open: int) -> bool:
	var depth := 0
	var quoted := false
	var escaped := false
	for index in range(open, text.length()):
		var letter := text[index]
		if quoted:
			if escaped:
				escaped = false
			elif letter == "\\":
				escaped = true
			elif letter == "\"":
				quoted = false
		elif letter == "\"":
			quoted = true
		elif letter in ["(", "[", "{"]:
			depth += 1
		elif letter in [")", "]", "}"]:
			depth -= 1
			if depth == 0:
				return index == text.length() - 1
	return false


## A Ruby string's text: single quotes keep all but `\\` and `\'`.
func _unquoted(token: String) -> String:
	var inner := token.substr(1, token.length() - 2)
	if token.begins_with("'"):
		return inner.replace("\\\\", "\u0001").replace("\\'", "'").replace("\u0001", "\\")
	return inner.c_unescape()


## `text` as a GDScript string: double quotes, `\\`, `\"`, `\n`, `\t`.
static func quoted(text: String) -> String:
	return "\"%s\"" % text.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n").replace("\t", "\\t")


## The number of the reference's system tag named `named` (`HeadButt`,
## `WaterFall`, `Whirlpool`), as the map importer names them; 0 if none.
static func system_tag_number(named: String) -> int:
	var wanted := named.to_lower().replace("_", "")
	for number: int in _StudioMaps.TAG_NAMES:
		if String(_StudioMaps.TAG_NAMES[number]).replace("_", "") == wanted:
			return number
	return 0
