extends RigidBody2D

@export var explosion_force: float = 500.0
@export var explosion_damage: int = 25
@export var trigger_speed: float = 200.0

@onready var particle = $CPUParticles2D
@onready var area = $Area2D

var exploded: bool = false

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 4
	mass = 5
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if exploded:
		return
	if body is RigidBody2D and body.linear_velocity.length() > trigger_speed:
		explode()

func take_damage(_damage: int, _knockback: Vector2) -> void:
	explode()

func explode() -> void:
	if exploded:
		return
	exploded = true

	# Flash
	modulate = Color(2, 2, 2, 1)
	await get_tree().create_timer(0.1).timeout
	modulate = Color(1, 1, 1, 1)
	await get_tree().create_timer(0.1).timeout
	modulate = Color(2, 2, 2, 1)
	await get_tree().create_timer(0.05).timeout
	
	# BOOM!
	particle.emitting = true

	# Launch all nearby RigidBody2D bodies
	var bodies = area.get_overlapping_bodies()
	for body in bodies:
		if body is RigidBody2D:
			var dir = (body.global_position - global_position).normalized()

			body.linear_velocity += dir * explosion_force
	
			if body.has_method("take_damage"):
				body.take_damage(explosion_damage, dir * explosion_force)

	# Fade out
	var fade_time = 1.3
	var elapsed = 0.0
	while elapsed < fade_time:
		elapsed += get_process_delta_time()
		modulate.a = 1.0 - (elapsed / fade_time)
		await get_tree().process_frame

	queue_free()
