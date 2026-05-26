extends RigidBody2D

@onready var damage_handler = $DamageHandler

var original_pos: Vector2

func _ready():
	damage_handler.damaged.connect(_on_damaged)
	damage_handler.died.connect(_on_died)
	
	original_pos = global_position
	mass = 10
	linear_damp = 0.35
	gravity_scale = 1
	lock_rotation = true
	contact_monitor = true
	max_contacts_reported = 4

func _physics_process(delta: float) -> void:
	damage_handler.update(delta)
	if global_position.y > 800:
		respawn()

func take_damage(damage: int, knockback: Vector2) -> void:
	damage_handler.take_damage(damage, knockback)

func respawn():
	global_position = original_pos
	linear_velocity = Vector2.ZERO
	damage_handler.respawn()

func _on_damaged(_damage: int, _knockback: Vector2):
	pass

func _on_died():
	respawn()
