## A web server on this computer, for the tests that read an address: it keeps
## each request as written and gives the answer the test set. Free it.
extends Node

## What each connection asked, as written.
var asked: Array[String] = []
## The answer's first line, its headers and its body.
var status := "200 OK"
var headers: Array[String] = []
var body := PackedByteArray()
## Takes the request and never answers.
var is_silent := false

var _server := TCPServer.new()
var _peers: Array[StreamPeerTCP] = []
var _read: Array[String] = []


func _init() -> void:
	# A port of the system's choice.
	_server.listen(0, "127.0.0.1")


func url(path := "/gifts.json") -> String:
	return "http://127.0.0.1:%d%s" % [_server.get_local_port(), path]


## Answers `value` as a JSON file.
func answer_json(value: Variant) -> void:
	body = JSON.stringify(value).to_utf8_buffer()


func stop() -> void:
	for peer in _peers:
		peer.disconnect_from_host()
	_peers.clear()
	_server.stop()


func _process(_delta: float) -> void:
	while _server.is_connection_available():
		_peers.append(_server.take_connection())
		_read.append("")
	for index in range(_peers.size() - 1, -1, -1):
		var peer := _peers[index]
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_drop(index)
			continue
		if peer.get_available_bytes() > 0:
			_read[index] += peer.get_utf8_string(peer.get_available_bytes())
		if not _read[index].ends_with("\r\n\r\n"):
			continue
		asked.append(_read[index])
		_read[index] = ""
		if is_silent:
			continue
		var head := ["HTTP/1.1 " + status, "Content-Length: %d" % body.size()] + headers
		peer.put_data(("\r\n".join(head) + "\r\n\r\n").to_utf8_buffer())
		peer.put_data(body)


func _drop(index: int) -> void:
	_peers.remove_at(index)
	_read.remove_at(index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		stop()
