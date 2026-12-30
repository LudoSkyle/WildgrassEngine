## The mystery gifts of a list on the Internet: a JSON file read as it is,
## with nothing about the player nor the game. Connects only when asked.
extends WgMysteryGiftSource

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Reader := preload("res://addons/wildgrass/mystery_gift/gift_reader.gd")
const _Codes := preload("res://addons/wildgrass/mystery_gift/gift_codes.gd")

const CHANNEL := &"mystery_gift"
## The most bytes of a list.
const MAX_BYTES := 256 * 1024
## All that is sent besides the address: Godot's own `User-Agent` tells the
## player's system.
const HEADERS: PackedStringArray = ["User-Agent: Wildgrass", "Accept: application/json"]
## This computer, where a list is tried without a certificate.
const LOCAL_HOSTS: Array[String] = ["localhost", "127.0.0.1", "[::1]"]

@warning_ignore("shadowed_global_identifier") var log: _Log
var url := ""
var timeout := 10.0

var _reader: _Reader
## Holds the request while it lasts.
var _parent: Node
var _request: HTTPRequest


## Why the game may not read a list at `address`; empty if it may.
static func address_problem(address: String) -> String:
	for letter in address:
		if letter <= " " or letter > "~" or letter == "\\":
			return "must be plain, without space nor '\\'"
	var parts := RegEx.create_from_string("^(https?)://([^/?#]+)([/?#].*)?$").search(address)
	if parts == null:
		return "must be an https:// address"
	var place := parts.get_string(2)
	if place.contains("@"):
		return "must not hold a name or a password"
	var named := (
		RegEx.create_from_string("^(\\[[0-9a-fA-F:.]+\\]|[^:\\[\\]]+)(:[0-9]{1,5})?$").search(place)
	)
	if named == null:
		return "has no valid host"
	if parts.get_string(1) == "http" and named.get_string(1) not in LOCAL_HOSTS:
		return "must be https://: http:// is for this computer only"
	return ""


func _init(logger: _Log, reader: _Reader, parent: Node) -> void:
	log = logger
	_reader = reader
	_parent = parent


func list_gifts() -> Variant:
	return await _fetch()


func find_by_code(code: String) -> Variant:
	var listed: Variant = await _fetch()
	if not listed is Array:
		return null
	for gift in _reader.read_list(listed, "the online list"):
		if not gift.code.is_empty() and gift.code == _Codes.fingerprint(gift.id, code):
			return gift
	return {}


## Ends the request under way: its coroutine goes with it, unanswered.
func cancel() -> void:
	if is_instance_valid(_request):
		_request.cancel_request()
		_request.queue_free()
	_request = null


## The list as written there; null, logged, if it cannot be had.
func _fetch() -> Variant:
	cancel()
	var problem := address_problem(url)
	if not problem.is_empty():
		log.warn(CHANNEL, "the online list's address %s" % problem)
		return null
	var request := HTTPRequest.new()
	_request = request
	request.name = "MysteryGiftList"
	request.process_mode = Node.PROCESS_MODE_ALWAYS
	request.timeout = timeout
	request.max_redirects = 0
	request.accept_gzip = false
	request.body_size_limit = MAX_BYTES
	_parent.add_child(request)
	var error := request.request(url, HEADERS)
	if error != OK:
		log.warn(CHANNEL, "the online list cannot be asked for: %s" % error_string(error))
		cancel()
		return null
	var answer: Array = await request.request_completed
	cancel()
	return _read(answer[0], answer[1], answer[3])


func _read(result: int, code: int, body: PackedByteArray) -> Variant:
	if result != HTTPRequest.RESULT_SUCCESS or code != HTTPClient.RESPONSE_OK:
		log.warn(CHANNEL, "no online list: result %d, answer %d" % [result, code])
		return null
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) == OK:
		var read: Variant = json.data
		# The game's own config file, put online as it is.
		if read is Dictionary:
			read = (read as Dictionary).get("gifts")
		if read is Array:
			return read
	log.warn(CHANNEL, "the online list is not a JSON list of gifts")
	return null
