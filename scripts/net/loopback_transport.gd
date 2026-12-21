class_name DDLoopbackTransport
extends DDTransport

## One client's end of a DDLoopbackNetwork.

var network: DDLoopbackNetwork
var conn := 0
var connected := false


func _init(p_network: DDLoopbackNetwork, p_conn: int) -> void:
	network = p_network
	conn = p_conn


func open() -> void:
	connected = true
	network._enqueue("connect", conn)


func send(msg: Dictionary) -> void:
	if connected:
		network._enqueue("to_server", conn, JSON.stringify(msg))


func close() -> void:
	if connected:
		connected = false
		network._enqueue("drop", conn, "closed")


func is_open() -> bool:
	return connected
