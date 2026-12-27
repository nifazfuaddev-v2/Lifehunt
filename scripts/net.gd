extends Node
# The only file that knows HOW players are connected. The rest of the game just
# sends and receives dictionaries. To add a relay server later, give host() and
# join() a different MultiplayerPeer here; nothing else has to change.
#
# Today: direct connection with ENet (works over Radmin VPN, Tailscale or a LAN).

signal joined            # we connected to a host
signal peer_left(id)     # someone disconnected (1 = the host)
signal received(id, msg)
signal failed(reason)

const PORT = 24567
const MAX_PLAYERS = 4
const LIMIT = 4 * 1024 * 1024  # largest message accepted after unpacking

var peer = null
var hosting = false
var online = false  # a client that has finished connecting
var peers = []
var left = []  # reported after poll(): closing the connection inside it crashes
var waited = 0.0

func active():
	return peer != null

func host():
	close()
	var p = ENetMultiplayerPeer.new()
	if p.create_server(PORT, MAX_PLAYERS - 1) != OK: return false
	_use(p, true)
	return true

func join(address):
	close()
	var p = ENetMultiplayerPeer.new()
	if p.create_client(address, PORT) != OK: return false
	_use(p, false)
	return true

func _use(p, as_host):
	peer = p
	hosting = as_host
	online = false
	waited = 0.0
	peers = []
	left = []
	peer.peer_connected.connect(func(id): peers.append(id))
	peer.peer_disconnected.connect(func(id):
		peers.erase(id)
		left.append(id))

func close():
	if peer != null:
		var old = peer
		peer = null
		old.close()
	peers = []
	online = false
	hosting = false

func addresses():
	# Radmin VPN addresses start with 26.  Tailscale ones start with 100.
	var out = []
	for a in IP.get_local_addresses():
		if a.begins_with("26."): out.push_front(a + "  (Radmin)")
		elif a.begins_with("100.") or a.begins_with("192.168.") or a.begins_with("10."): out.append(a)
	return out

func send(id, msg, reliable = true):
	if peer == null or not id in peers: return
	var raw = var_to_bytes(msg)
	var packed = PackedByteArray()
	packed.resize(4)
	packed.encode_u32(0, raw.size())
	packed.append_array(raw.compress(FileAccess.COMPRESSION_ZSTD))
	peer.set_target_peer(id)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	peer.put_packet(packed)

func _process(dt):
	if peer == null: return
	peer.poll()
	while not left.is_empty():
		peer_left.emit(left.pop_front())
		if peer == null: return  # the game closed the connection
	if not hosting:
		var status = peer.get_connection_status()
		if status == MultiplayerPeer.CONNECTION_CONNECTED:
			if not online:
				online = true
				joined.emit()
		else:
			waited += dt
			if status == MultiplayerPeer.CONNECTION_DISCONNECTED or (not online and waited > 12.0):
				var reason = "Lost the connection to the host." if online else "Could not reach the host. Check the address, that the host is in a game, and the firewall."
				close()
				failed.emit(reason)
				return
	while peer != null and peer.get_available_packet_count() > 0:
		var from = peer.get_packet_peer()
		var data = peer.get_packet()
		if data.size() < 5: continue
		var size = data.decode_u32(0)
		if size > LIMIT: continue
		var raw = data.slice(4).decompress(size, FileAccess.COMPRESSION_ZSTD)
		if raw.size() != size: continue
		var msg = bytes_to_var(raw)  # never creates objects or runs code
		if msg is Dictionary and msg.has("t"):
			received.emit(from, msg)
