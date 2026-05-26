extends Node2D

@export var player_scene: PackedScene
@onready var spawner = $MultiplayerSpawner

var peer_connection: WebRTCPeerConnection
var data_channel: WebRTCDataChannel
var is_host: bool = false
var _channel_opened: bool = false
var rtc_multiplayer: WebRTCMultiplayerPeer

const HOST_ID = 1
const JOINER_ID = 2

signal match_ready(is_host: bool)

func setup_multiplayer(pc: WebRTCPeerConnection, host: bool):
	print("setup_multiplayer called. Is host: ", host)
	peer_connection = pc
	is_host = host

	rtc_multiplayer = WebRTCMultiplayerPeer.new()
	if is_host:
		rtc_multiplayer.create_server()
		rtc_multiplayer.add_peer(peer_connection, JOINER_ID)
	else:
		rtc_multiplayer.create_client(JOINER_ID)
		rtc_multiplayer.add_peer(peer_connection, HOST_ID)

	get_tree().get_multiplayer().set_multiplayer_peer(rtc_multiplayer)
	print("MultiplayerPeer set. My ID: ", multiplayer.get_unique_id())

	if is_host:
		print("Host: data channel already created.")
	else:
		print("Joiner: waiting for data channel from host...")
		peer_connection.data_channel_received.connect(_on_data_channel_received)

	set_process(true)

func _on_data_channel_received(channel: WebRTCDataChannel):
	print("Joiner: data channel received!")
	data_channel = channel

func _process(_delta: float) -> void:
	if peer_connection:
		peer_connection.poll()
	if rtc_multiplayer:
		rtc_multiplayer.poll()
	if data_channel:
		data_channel.poll()
		if data_channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
			if not _channel_opened:
				_channel_opened = true
				# Defer so the current frame finishes before reparenting
				_load_map.call_deferred()

func _load_map():
	var root = get_tree().get_root()
	get_parent().remove_child(self)
	root.add_child(self)

	get_tree().change_scene_to_file("res://Scenes/Map1.tscn")
	await get_tree().process_frame

	emit_signal("match_ready", is_host)

func send_game_data(data: PackedByteArray) -> void:
	if data_channel and data_channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
		data_channel.put_packet(data)
	else:
		print("Cannot send — data channel not open")
