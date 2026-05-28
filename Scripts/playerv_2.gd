extends RigidBody2D

@onready var damage_handler = $DamageHandler
@onready var camera = $Camera2D
@onready var hands1: Sprite2D = $"../Hands"
@onready var hands2: Sprite2D = $"../Hands2"

@export var max_velocity: float = 10000.0

var Og_pos: Vector2

func _ready():
	damage_handler.damaged.connect(_on_damaged)
	damage_handler.died.connect(_on_died)

	mass = 2
	linear_damp = 0.35
	gravity_scale = 1
	lock_rotation = true
	Og_pos = global_position
	contact_monitor = true
	max_contacts_reported = 4
	can_sleep = false
	sleeping = false

	var sync = $MultiplayerSynchronizer
	var config = SceneReplicationConfig.new()
	config.add_property(":global_position") # multyplayer sync properties
	config.add_property(":linear_velocity")
	config.add_property(":rotation")
	config.add_property(":modulate")  
	
	sync.replication_config = config
	sync.replication_interval = 0.0

	await get_tree().process_frame

	if not is_multiplayer_authority():
		camera.enabled = false
		collision_layer = 2
		collision_mask = 0

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return
	damage_handler.update(delta)
	
	# Clamp velocity
	if linear_velocity.length() > max_velocity:
		linear_velocity = linear_velocity.normalized() * max_velocity

func _process(_delta: float) -> void:
	if not is_multiplayer_authority():
		return
	if global_position.y > 800:
		respawn()
# fire this function when taking damage
func take_damage(damage: int, knockback: Vector2) -> void:
	take_damage_rpc.rpc_id(get_multiplayer_authority(), damage, knockback)

@rpc("any_peer", "reliable") # to sync the damage too.
func take_damage_rpc(damage: int, knockback: Vector2) -> void:
	damage_handler.take_damage(damage, knockback)

func respawn():
	global_position = Og_pos
	linear_velocity = Vector2.ZERO
	damage_handler.respawn()
	if hands1:
		hands1.respawn = true
	if hands2:
		hands2.respawn = true

func _on_damaged(_damage: int, _knockback: Vector2):
	pass

func _on_died():
	respawn()
