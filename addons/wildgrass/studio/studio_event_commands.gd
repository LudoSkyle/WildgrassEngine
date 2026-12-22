## The commands of a Studio event's list, one at a time (feature 10 quater):
## each of RPG Maker's codes as the engine's command class, its pictures,
## sounds and maps found as the events reader finds them; kept raw, and
## counted, until the engine has one. The events reader owns it; it holds
## the reader weakly.
extends RefCounted

const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const _StudioSounds := preload("res://addons/wildgrass/studio/studio_sounds.gd")
const _Conditions := preload("res://addons/wildgrass/studio/studio_event_conditions.gd")
const _StudioKeys := preload("res://addons/wildgrass/studio/studio_keys.gd")
const _StudioFogs := preload("res://addons/wildgrass/studio/studio_fogs.gd")
const _LinePeople := preload("res://addons/wildgrass/studio/studio_line_people.gd")

## RPG Maker's numbers of Studio's buttons, as Button Input Processing (105)
## gives them; L3, R3, START and SELECT have no action in the engine.
const BUTTON_NUMBERS: Dictionary[StringName, int] = {
	&"A": 13,
	&"B": 12,
	&"X": 14,
	&"Y": 15,
	&"L": 17,
	&"R": 18,
	&"UP": 8,
	&"DOWN": 2,
	&"LEFT": 4,
	&"RIGHT": 6,
	&"L2": 16,
	&"R2": 25,
}

var _events: WeakRef
var _conditions: _Conditions


## RPG Maker's tone or colour: its four numbers (red, green, blue, gray or
## alpha), as Studio keeps them.
static func _four(value: Variant) -> Array[float]:
	var given: Variant = (value as Dictionary).get("data") if value is Dictionary else null
	var data: PackedByteArray = given if given is PackedByteArray else PackedByteArray()
	if data.size() >= 32:
		return [
			data.decode_double(0),
			data.decode_double(8),
			data.decode_double(16),
			data.decode_double(24)
		]
	return [0.0, 0.0, 0.0, 0.0]


## Studio's buttons as Button Input Processing (105) listens to them: each
## button's action (`studio_keys.gd`) -> its number, in the reference's
## order.
static func button_numbers() -> Dictionary[StringName, int]:
	var made: Dictionary[StringName, int] = {}
	for button: StringName in BUTTON_NUMBERS:
		var action := _StudioKeys.action_of(button)
		if not action.is_empty():
			made[StringName(action)] = BUTTON_NUMBERS[button]
	return made


func _init(events: _StudioEvents) -> void:
	_events = weakref(events)
	_conditions = _Conditions.new(events)


## RPG Maker's Shop Processing (302) with its goods (605 lines), each
## `[kind, number]`: a shop of its items, by Studio's numbers. Weapons and
## armors are left out: a Studio project has none.
func shop(goods: Array) -> WgEventShop:
	var made := WgEventShop.new()
	for good: Variant in goods:
		var p: Array = good if good is Array else []
		if p.size() > 1 and int(p[0]) == 0:
			made.goods.append(_conditions.item_of(int(p[1])))
	return made


# One return per case of a single match: a table would read worse.
# gdlint: disable=max-returns
func build_command(command: Dictionary) -> WgEventCommand:
	var events := _reader()
	var code := _StudioEvents.code_of(command)
	var p: Array = _StudioEvents.parameters_of(command)
	match code:
		0, 404, 412, 604:
			return WgEventBlockEnd.new()
		106:
			var wait := WgEventWait.new()
			wait.seconds = int(p[0]) / 30.0
			return wait
		108, 408:
			var comment := WgEventComment.new()
			comment.text = str(p[0]) if not p.is_empty() else ""
			return comment
		111:
			var made := _conditions.conditional_branch(p)
			if made != null:
				return made
		411:
			return WgEventElse.new()
		601, 602, 603:
			var branch := WgEventIf.new()
			branch.kind = WgEventIf.Kind.BATTLE_RESULT
			branch.results.assign(_StudioEvents.BATTLE_BRANCHES[code])
			return branch
		112:
			return WgEventLoop.new()
		413:
			return WgEventRepeat.new()
		113:
			return WgEventBreak.new()
		115:
			return WgEventExit.new()
		354:
			return WgEventReturnToTitle.new()
		116:
			return WgEventErase.new()
		117:
			var call := WgEventCallCommon.new()
			call.common_event = int(p[0])
			return call
		118:
			var label := WgEventLabel.new()
			label.label = str(p[0])
			return label
		119:
			var jump := WgEventJump.new()
			jump.label = str(p[0])
			return jump
		121:
			var switches := WgEventSetSwitches.new()
			switches.first = int(p[0])
			switches.last = int(p[1])
			switches.on = int(p[2]) == 0
			return switches
		122:
			var made := _conditions.control_variables(p)
			if made != null:
				return made
		102:
			var asked := WgEventChoices.new()
			var texts: Array[String] = []
			for choice: Variant in p[0]:
				texts.append(events.messages.text_of(str(choice)))
			asked.choices = texts
			asked.cancel = int(p[1])
			return asked
		402:
			var when := WgEventWhen.new()
			when.choice = int(p[0])
			return when
		403:
			return WgEventWhenCancel.new()
		103:
			var number := WgEventInputNumber.new()
			number.variable = int(p[0])
			number.digits = int(p[1])
			return number
		104:
			var options := WgEventTextOptions.new()
			options.place = [
				WgEventTextOptions.Place.TOP,
				WgEventTextOptions.Place.MIDDLE,
				WgEventTextOptions.Place.BOTTOM
			][clampi(int(p[0]), 0, 2)]
			options.frame = int(p[1]) == 0
			return options
		131:
			# The skin of every message until changed, as the scripts'
			# `game_system.windowskin_name`.
			var styled := WgEventMessageStyle.new()
			styled.style = str(p[0]) if not p.is_empty() else ""
			return styled
		134, 135:
			# Change Save Access, Change Menu Access: 0 forbids, as the
			# scripts' `game_system.save_disabled`, `menu_disabled`.
			var access := WgEventScript.new()
			access.source = (
				"game_system.%s = %s"
				% [
					"save_disabled" if code == 134 else "menu_disabled",
					"true" if p.is_empty() or int(p[0]) == 0 else "false"
				]
			)
			return access
		209:
			var move := WgEventMoveRoute.new()
			move.character = int(p[0])
			move.route = events.build_route(p[1] if p[1] is Dictionary else {})
			return move
		210:
			return WgEventWaitForMoves.new()
		201:
			var transfer := _transfer(p)
			if transfer != null:
				return transfer
		202:
			var place := WgEventSetEventLocation.new()
			place.character = int(p[0])
			place.mode = clampi(int(p[1]), 0, 2) as WgEventSetEventLocation.Mode
			match place.mode:
				WgEventSetEventLocation.Mode.CELL:
					place.cell = Vector2i(int(p[2]), int(p[3]))
				WgEventSetEventLocation.Mode.VARIABLES:
					place.x_variable = int(p[2])
					place.y_variable = int(p[3])
				WgEventSetEventLocation.Mode.SWAP:
					place.other = int(p[2])
			place.direction = _StudioEvents.DIRECTIONS.get(int(p[4]), Vector2i.ZERO)
			return place
		203:
			var scrolled := WgEventScrollMap.new()
			scrolled.direction = _StudioEvents.DIRECTIONS.get(int(p[0]), Vector2i.DOWN)
			scrolled.cells = int(p[1])
			scrolled.speed = clampi(int(p[2]), 1, 6)
			return scrolled
		124:
			# Start (0) on a number of seconds, or stop (1).
			var timer := WgEventTimer.new()
			timer.start = int(p[0]) == 0
			timer.seconds = int(p[1]) if timer.start and p.size() > 1 else 0
			return timer
		126:
			# Its item, then RPG Maker's operation and operand, as 125's.
			var items := WgEventChangeItems.new()
			items.item = _conditions.item_of(int(p[0]))
			items.take = int(p[1]) == 1
			items.by_variable = int(p[2]) == 1
			if items.by_variable:
				items.variable = int(p[3])
			else:
				items.amount = int(p[3])
			return items
		136:
			var encounters := WgEventEncounters.new()
			encounters.allowed = not p.is_empty() and int(p[0]) != 0
			return encounters
		105:
			var button := WgEventButtonInput.new()
			button.variable = int(p[0])
			button.buttons = button_numbers()
			return button
		208:
			var transparent := WgEventPlayerTransparent.new()
			transparent.on = p.is_empty() or int(p[0]) == 0
			return transparent
		351:
			return WgEventOpenMenu.new()
		352:
			return WgEventOpenSave.new()
		125:
			var money := WgEventChangeMoney.new()
			money.take = int(p[0]) == 1
			money.by_variable = int(p[1]) == 1
			if money.by_variable:
				money.variable = int(p[2])
			else:
				money.amount = int(p[2])
			return money
		301:
			# The reference's wild troops (1, 30): a wild battle (feature 31).
			# Its "can escape" (p[1]) the reference leaves out: a switch keeps the
			# player from running away (the battle config's `no_escape_flag`).
			if not p.is_empty() and int(p[0]) in _StudioEvents.WILD_TROOPS:
				var wild_battle := WgEventWildBattle.new()
				wild_battle.can_lose = p.size() > 2 and bool(p[2])
				return wild_battle
			# Another troop: a trainer battle, its trainers in the reference's
			# variables as it starts; no local switch of its event changed.
			var trainer_battle := WgEventTrainerBattle.new()
			_StudioEvents.by_variables(trainer_battle)
			trainer_battle.can_lose = p.size() > 2 and bool(p[2])
			trainer_battle.disable = ""
			trainer_battle.enable = ""
			return trainer_battle
		132, 133:
			var battle := _battle_music(code, p[0] if p[0] is Dictionary else {})
			if battle != null:
				battle.won = code == 133
				return battle
			# Counted by what it lacks.
			var kept_music := WgEventRaw.new()
			kept_music.code = code
			kept_music.parameters = p
			return kept_music
		303:
			if int(p[0]) == 1:
				var named := WgEventNameInput.new()
				named.letters = int(p[1])
				return named
			return _named_actor(int(p[0]), int(p[1]))
		320:
			var renamed := WgEventScript.new()
			renamed.source = (
				"game_trainer.name = %s" % var_to_str(str(p[1]))
				if int(p[0]) == 1
				else (
					"set_value(&%s, %s)"
					% [var_to_str(_LinePeople.NAME % int(p[0])), var_to_str(str(p[1]))]
				)
			)
			return renamed
		322:
			if int(p[0]) == 1:
				var graphic := WgEventPlayerGraphic.new()
				var sheet := str(p[3]) if p.size() > 3 else ""
				graphic.sheet = (
					events.texture_of.call(events.sheet_path(sheet))
					if not sheet.is_empty() and events.texture_of.is_valid()
					else null
				)
				return graphic
			# Another actor's: the one of the followers' line it is.
			var given := WgEventScript.new()
			given.source = (
				"set_value(&%s, %s)"
				% [
					var_to_str(_LinePeople.SHEET % int(p[0])),
					var_to_str(str(p[3]) if p.size() > 3 else "")
				]
			)
			return given
		204:
			# Its panorama (0), fog (1) and battle background (2), each
			# none for no name.
			match int(p[0]):
				0:
					var panorama := WgEventPanorama.new()
					if not str(p[1]).is_empty():
						panorama.picture = _picture("panoramas", str(p[1]))
					return panorama
				1:
					# Its name, hue (ignored), opacity, blend, zoom and drift.
					if p.size() > 7:
						return _map_fog(p)
				2:
					var chosen := WgEventBattleBackground.new()
					if not str(p[1]).is_empty():
						chosen.background = _picture("battlebacks", str(p[1]))
					return chosen
		205:
			var toned_fog := WgEventFogTone.new()
			var fog_tone := _four(p[0])
			toned_fog.tone = Vector4(fog_tone[0], fog_tone[1], fog_tone[2], fog_tone[3])
			toned_fog.seconds = _StudioFogs.seconds(int(p[1]))
			return toned_fog
		206:
			var faded_fog := WgEventFogOpacity.new()
			faded_fog.opacity = clampi(int(p[0]), 0, 255) / 255.0
			faded_fog.seconds = _StudioFogs.seconds(int(p[1]))
			return faded_fog
		207:
			var animated := WgEventCharacterAnimation.new()
			animated.character = int(p[0])
			var number := int(p[1])
			if number > 0:
				animated.animation = events.battle_animation(number)
				if animated.animation == null:
					events.problems.append("no animation %d" % number)
			return animated
		221:
			return WgEventFreezeScreen.new()
		222:
			var shown := WgEventScreenTransition.new()
			if not str(p[0]).is_empty():
				shown.texture = _picture("transitions", str(p[0]))
			return shown
		223:
			var toned := WgEventScreenTone.new()
			var tone := _four(p[0])
			toned.tone = Vector4(tone[0], tone[1], tone[2], tone[3])
			toned.seconds = int(p[1]) / 30.0
			return toned
		224:
			var flashed := WgEventScreenFlash.new()
			var color := _four(p[0])
			flashed.color = Color(
				color[0] / 255.0, color[1] / 255.0, color[2] / 255.0, color[3] / 255.0
			)
			flashed.seconds = int(p[1]) / 30.0
			return flashed
		225:
			var shaken := WgEventScreenShake.new()
			shaken.power = clampi(int(p[0]), 1, 9)
			shaken.speed = clampi(int(p[1]), 1, 9)
			shaken.seconds = int(p[2]) / 30.0
			return shaken
		231, 232, 233, 234, 235:
			return _picture_command(code, p)
		236:
			var weather := WgEventWeather.new()
			weather.weather = _StudioEvents.WEATHERS[clampi(
				int(p[0]), 0, _StudioEvents.WEATHERS.size() - 1
			)]
			weather.power = int(p[1])
			# In frames as given, where a tint, a flash or a shake counts double.
			weather.seconds = int(p[2]) / 60.0
			return weather
		241, 245, 249, 250:
			var sound := _sound_command(code, p[0] if p[0] is Dictionary else {})
			if sound != null:
				return sound
			# Counted by what it lacks.
			var kept := WgEventRaw.new()
			kept.code = code
			kept.parameters = p
			return kept
		242, 246:
			var faded := WgEventFadeSound.new()
			faded.kind = (
				WgEventFadeSound.Kind.MUSIC if code == 242 else WgEventFadeSound.Kind.AMBIENCE
			)
			faded.seconds = float(p[0])
			return faded
		247:
			return WgEventMemorizeSound.new()
		248:
			return WgEventRestoreSound.new()
		251:
			return WgEventStopEffects.new()
		123:
			var local := WgEventSetLocalSwitch.new()
			local.letter = str(p[0])
			local.on = int(p[1]) == 0
			return local
	if code in _StudioEvents.DO_NOTHING:
		var nothing := WgEventComment.new()
		nothing.text = "%s: does nothing in Pokémon Studio" % _StudioEvents.COMMANDS[code]
		return nothing
	var raw := WgEventRaw.new()
	raw.code = code
	raw.parameters = p
	_count_raw(code, p)
	return raw


# gdlint: enable=max-returns


## Transfer Player: to a map by its id, or by variables; null (kept raw) for a
## map the project does not have.
func _transfer(p: Array) -> WgEventTransfer:
	var events := _reader()
	var made := WgEventTransfer.new()
	if int(p[0]) == 0:
		made.map = events.map_symbols.get(int(p[1]), &"")
		if made.map.is_empty():
			events.raw_counts["Transfer Player to a map not in the project"] = (
				events.raw_counts.get("Transfer Player to a map not in the project", 0) + 1
			)
			return null
		made.cell = Vector2i(int(p[2]), int(p[3]))
	else:
		made.by_variables = true
		made.map_variable = int(p[1])
		made.x_variable = int(p[2])
		made.y_variable = int(p[3])
	made.direction = _StudioEvents.DIRECTIONS.get(int(p[4]), Vector2i.ZERO)
	made.transition = &"dissolve" if int(p[5]) == 0 else &"none"
	return made


## A sound command as `WgEventSound`, its file as the game has it; null
## (the command kept raw, counted) if no file Godot plays has its name.
func _sound_command(code: int, sound: Dictionary) -> WgEventSound:
	var events := _reader()
	var made := WgEventSound.new()
	made.kind = _StudioEvents.EVENT_SOUNDS[code][0]
	made.volume = int(sound.get("volume", 100)) / 100.0
	made.pitch = int(sound.get("pitch", 100)) / 100.0
	var name := str(sound.get("name", ""))
	if name.is_empty():
		return made
	var source := _StudioEvents.sound_file(
		events.data_folder, _StudioEvents.EVENT_SOUNDS[code][2], name
	)
	if source.is_empty() or not _StudioSounds.is_played(source):
		var what := "%s: a sound with no file Godot plays" % _StudioEvents.COMMANDS[code]
		events.raw_counts[what] = events.raw_counts.get(what, 0) + 1
		return null
	made.sound = StringName(_StudioSounds.game_file(source))
	return made


## Name Input Processing for actor `number`, not the player: the name an
## event gave it, else its own, beside its sheet.
func _named_actor(number: int, letters: int) -> WgEventNameInput:
	var events := _reader()
	var made := WgEventNameInput.new()
	made.letters = letters
	made.value = StringName(_LinePeople.NAME % number)
	made.first = _LinePeople.names_in(events.data_folder).get(number, "")
	var sheet: String = _LinePeople.sheets_in(events.data_folder).get(number, "")
	if not sheet.is_empty() and events.texture_of.is_valid():
		made.sheet = events.texture_of.call(events.sheet_path(sheet))
	return made


## The battles' music `sound` (an RPG Maker sound) of the command `code` as
## the engine's, its file copied as music; null if no file Godot plays.
func _battle_music(code: int, sound: Dictionary) -> WgEventBattleMusic:
	var events := _reader()
	var made := WgEventBattleMusic.new()
	made.volume = int(sound.get("volume", 100)) / 100.0
	made.pitch = int(sound.get("pitch", 100)) / 100.0
	var name := str(sound.get("name", ""))
	if name.is_empty():
		return made
	var source := _StudioEvents.sound_file(events.data_folder, "bgm", name)
	if source.is_empty() or not _StudioSounds.is_played(source):
		var what := "%s: a sound with no file Godot plays" % _StudioEvents.COMMANDS[code]
		events.raw_counts[what] = events.raw_counts.get(what, 0) + 1
		return null
	made.music = StringName(_StudioSounds.game_file(source))
	return made


## A picture command (231 to 235) as `WgEventPicture`.
func _picture_command(code: int, p: Array) -> WgEventPicture:
	var made := WgEventPicture.new()
	made.number = clampi(int(p[0]), 1, 50)
	match code:
		231, 232:
			made.action = WgEventPicture.Action.SHOW if code == 231 else WgEventPicture.Action.MOVE
			if code == 231:
				made.picture = _shown(str(p[1]))
			else:
				made.seconds = int(p[1]) / 30.0
			made.origin = clampi(int(p[2]), 0, 1) as WgEventPicture._Screen.Origin
			made.by_variables = int(p[3]) != 0
			if made.by_variables:
				made.x_variable = int(p[4])
				made.y_variable = int(p[5])
			else:
				made.position = Vector2(float(p[4]), float(p[5]))
			made.zoom = Vector2(float(p[6]), float(p[7]))
			made.opacity = float(p[8])
			made.blend = clampi(int(p[9]), 0, 2) as WgEventPicture._Screen.Blend
		233:
			made.action = WgEventPicture.Action.ROTATE
			made.speed = float(p[1])
		234:
			made.action = WgEventPicture.Action.TONE
			var tone := _four(p[1])
			made.tone = Vector4(tone[0], tone[1], tone[2], tone[3])
			made.seconds = int(p[2]) / 30.0
		235:
			made.action = WgEventPicture.Action.ERASE
	return made


## Change Map Settings' fog (204 kind 1) as `WgEventMapFog`: none for no
## name, or for a picture the game lacks (reported).
func _map_fog(p: Array) -> WgEventMapFog:
	var made := WgEventMapFog.new()
	var picture := _picture("fogs", str(p[1])) if not str(p[1]).is_empty() else null
	if picture != null:
		made.fog = _StudioFogs.fog(picture, int(p[3]), int(p[4]), int(p[5]), int(p[6]), int(p[7]))
	return made


## Picture `name` of `kind` (`pictures`, `transitions`, `panoramas`,
## `fogs`, `battlebacks`) where the game has it; null, reported, if it has
## none.
func _picture(kind: String, name: String) -> Texture2D:
	var events := _reader()
	var path := events.picture_path(kind, name)
	var found: Texture2D = events.texture_of.call(path) if events.texture_of.is_valid() else null
	if found == null:
		events.problems.append("no picture %s" % path)
	return found


## What a picture command shows, `name`: its GIF where the game has one
## (step 4), else its picture; null for none.
func _shown(name: String) -> Resource:
	if name.is_empty():
		return null
	var animation := _animation(name)
	return animation if animation != null else _picture("pictures", name)


## The animated picture `name` where the game has it (its GIF, step 4); null
## if it has none.
func _animation(name: String) -> WgAnimatedPicture:
	var events := _reader()
	var path := events.pictures_folder.path_join(name + ".gif")
	return events.animation_of.call(path) if events.animation_of.is_valid() else null


func _count_raw(code: int, p: Array) -> void:
	if code in _StudioEvents.CONTINUATIONS:
		return
	var events := _reader()
	var what := str(_StudioEvents.COMMANDS.get(code, "command %d" % code))
	if code == 355 and not p.is_empty():
		what = "script %s" % events.script_method(str(p[0]))
	events.raw_counts[what] = events.raw_counts.get(what, 0) + 1


func _reader() -> _StudioEvents:
	return _events.get_ref() as _StudioEvents
