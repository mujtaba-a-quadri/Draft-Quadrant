class_name DDTransport
extends RefCounted

## A message pipe between a client and the lobby server. The game never touches a
## socket: DDNet talks to one of these. Messages are Dictionaries that must survive
## JSON (that is what goes over a WebSocket), so numbers come back as floats and
## consumers use int() (DDNet does it for the fields it owns).
##
## Implementations: DDLoopbackTransport (in-process, for tests and offline play),
## and the WebSocket one in B2. All of them: open() starts connecting, `opened`
## fires once, send() queues one message (order is kept), `message` fires per
## message received, `closed` fires once, poll() is called every frame.

signal opened
signal message(msg: Dictionary)
signal closed(reason: String)


func open() -> void:
	push_error("DDTransport.open: not implemented")


func send(_msg: Dictionary) -> void:
	push_error("DDTransport.send: not implemented")


func close() -> void:
	pass


func poll() -> void:
	pass


func is_open() -> bool:
	return false
