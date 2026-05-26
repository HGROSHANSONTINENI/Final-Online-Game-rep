extends Node2D

@export var player_scene: PackedScene
@onready var Players = $Players

func _ready():
	# Find ConnectionManager which lives under root after scene change
	var cm = get_tree().get_root().get_node_or_null("ConnectionManager")
	if cm == null:
		push_error("Map1: ConnectionManager not found under root!")
		return
	cm.match_ready.connect(_on_match_ready)
	print("Map1 ready, waiting for match_ready signal...")

func _on_match_ready(is_host: bool):
	print("Map1: match_ready received. Is host: ", is_host)
	_spawn_player(1)
	_spawn_player(2)

func _spawn_player(id: int) -> void:
	print("Spawning player ID: ", id)

	if player_scene == null:
		player_scene = load("res://Scenes/playerv_2.tscn")

	var player = player_scene.instantiate()
	player.name = str(id)
	Players.add_child(player, true)
	player.set_multiplayer_authority(id)

	if id == 1:
		player.position = Vector2(-200, 0)
	else:
		player.position = Vector2(200, 0)
