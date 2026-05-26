extends AnimatedSprite2D

@export var speed := 100.0

func _ready() -> void:
	frame = randi() % sprite_frames.get_frame_count(animation)

func _process(delta: float) -> void:
	position.x += speed * delta

	if position.x > get_viewport_rect().size.x + 200:
		queue_free()
