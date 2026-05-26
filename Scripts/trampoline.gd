extends AnimatedSprite2D

@onready var area = $Area2D
@export var launch_power: float = 20000

func _ready() -> void:
	area.body_entered.connect(launch)

func launch(body) -> void:
	if body is RigidBody2D and body.has_method("take_damage"):
		
		play("default")
		body.apply_impulse(Vector2.UP * (launch_power + (body.find_child("DamageHandler").procent_health * 10)))

		
