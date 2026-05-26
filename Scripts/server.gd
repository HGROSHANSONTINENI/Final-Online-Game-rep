extends Node2D

var socket = WebSocketPeer.new()
var url = "wss://heterostyled-meniscoid-evie.ngrok-free.dev"

@onready var button_scene = preload("res://Scenes/GameButton.tscn")
@onready var connection_manager = $"../ConnectionManager"
var room_buttons = []

var peer_connection: WebRTCPeerConnection
var is_host = false

var ping_timer: float = 0.0

func _ready():
	print("Attempting to connect to: ", url)
	var err = socket.connect_to_url(url)
	if err != OK:
		set_process(false)
		print("Failed to connect: ", err)
	else:
		print("Connecting to WebSocket server...")

func _process(delta: float) -> void:
	if peer_connection:
		peer_connection.poll()

	socket.poll()
	var state = socket.get_ready_state()

	match state:
		WebSocketPeer.STATE_OPEN: #If the ython server i open
			ping_timer += delta
			if ping_timer > 10.0: # Send message pinging, in case the connection closes.
				send_message({"action": "ping"})
				ping_timer = 0.0

			while socket.get_available_packet_count() > 0:
				var packet = socket.get_packet()
				var message = packet.get_string_from_utf8()
				print("RAW MESSAGE RECEIVED: ", message)
				_on_data_received(message)

		WebSocketPeer.STATE_CLOSED:
			var code = socket.get_close_code()
			var reason = socket.get_close_reason()
			print("WebSocket closed. Code: ", code, " Reason: ", reason)
			set_process(false)

func _on_data_received(message: String) -> void:
	var data = JSON.parse_string(message)

	if data == null:
		print("Failed to parse JSON")
		return

	if data is Dictionary and data.has("action"): # Dictionary when sending and reciveing
		_handle_signaling(data)
		return

	if data is Array:
		for room in room_buttons: #Create all the room buttons, data is array when you start the game or when new data is updated
			room.queue_free()
		room_buttons.clear()

		for room_data in data: # Add the diffrent hosted servers as buttons, just need to click on one to join
			var button = button_scene.instantiate()
			$Control/Panel/ScrollContainer/VBoxContainer.add_child(button)
			button.text = str(room_data["name"]) + " (ID: " + str(room_data["id"]) + ")"
			button.pressed.connect(_on_room_button_pressed.bind(str(room_data["id"])))
			room_buttons.append(button)

func _handle_signaling(data: Dictionary):
	print("_handle_signaling: ", data["action"])

	match data["action"]: # Different commands
		"create_offer": 
			if is_host:
				_create_and_send_offer()

		"offer":
			print("Received offer from host.")
			_on_receive_offer(data["sdp"])

		"answer":
			print("Received answer from joiner.")
			_on_receive_answer(data["sdp"])

		"ice_candidate": # Exchanging ice candidates (data about your router but not something personal)
			print("Received ICE candidate.")
			_on_receive_ice(data["candidate"])

		"pong":
			print("Received pong.")

		"error":
			print("Server error: ", data.get("message", "unknown"))

func _on_room_button_pressed(room_id: String):
	print("Joining room: ", room_id)
	is_host = false
	send_message({"action": "join_request", "room_id": room_id})

func create_room(game_name: String):
	print("Creating room: ", game_name)
	is_host = true
	send_message({"action": "create_room", "name": game_name})

func _create_and_send_offer():
	print("Creating WebRTC offer...")

	if peer_connection:
		peer_connection.close()
	#Creating offer and ice cnadidate and session creation
	peer_connection = WebRTCPeerConnection.new()

	var init_result = peer_connection.initialize({
		"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}]
	})
	if init_result != OK:
		print("FAILED to initialize WebRTC peer connection!")
		return

	peer_connection.session_description_created.connect(func(type, sdp):
		print("Session description created. Type: ", type)
		peer_connection.set_local_description(type, sdp)
		send_message({"action": "offer", "sdp": sdp})
	)

	peer_connection.ice_candidate_created.connect(func(media, index, name):
		send_message({"action": "ice_candidate", "candidate": {"media": media, "index": index, "name": name}})
	)

	connection_manager.is_host = true

	
	connection_manager.setup_multiplayer(peer_connection, true)

	
	var data_channel = peer_connection.create_data_channel("game", {"negotiated": false})
	connection_manager.data_channel = data_channel

	var result = peer_connection.create_offer()
	if result != OK:
		print("FAILED to create offer! Error: ", result)

func _on_receive_offer(sdp: String):
	
	print("Setting up WebRTC as joiner...")
	peer_connection = WebRTCPeerConnection.new()
	peer_connection.initialize({
		"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}]
	})

	peer_connection.session_description_created.connect(func(type, sdp2):
		print("Answer created. Sending...")
		peer_connection.set_local_description(type, sdp2)
		send_message({"action": "answer", "sdp": sdp2})
	)

	peer_connection.ice_candidate_created.connect(func(media, index, name):
		send_message({"action": "ice_candidate", "candidate": {"media": media, "index": index, "name": name}})
	)


	connection_manager.setup_multiplayer(peer_connection, false)

	peer_connection.set_remote_description("offer", sdp)

func _on_receive_answer(sdp: String):
	print("Setting remote answer on host...")
	peer_connection.set_remote_description("answer", sdp)

func _on_receive_ice(candidate: Dictionary):
	if peer_connection:
		peer_connection.add_ice_candidate(candidate["media"], candidate["index"], candidate["name"])
	else:
		print("ERROR: No peer connection for ICE candidate!")

func send_message(msg) -> void:
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		print("Cannot send - WebSocket not open!")
		return
	var json_string = JSON.stringify(msg)
	print("Sending: ", json_string)
	socket.send_text(json_string)
