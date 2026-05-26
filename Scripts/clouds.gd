extends Node2D

@export var cloud_scene: PackedScene
@export var spawn_interval_min: float = 1.0
@export var spawn_interval_max: float = 3.0
@export var spawn_y_min: float = -300.0
@export var spawn_y_max: float = 300.0
@export var cloud_speed: float = 50.0
@export var cloud_lifetime: float = 250.0
@export var extra_spawn_distance: float = 150.0  

@onready var camera = get_parent()

func _ready() -> void:
	spawn_loop()

func spawn_loop() -> void:
	while true:
		spawn_cloud()
		var delay = randf_range(spawn_interval_min, spawn_interval_max)
		await get_tree().create_timer(delay).timeout

func spawn_cloud() -> void:
	if not cloud_scene:
		return
	
	var viewport = get_viewport()
	var viewport_size = viewport.get_visible_rect().size
	
	var cloud = cloud_scene.instantiate()
	get_tree().current_scene.add_child(cloud)
	
	var spawn_left = randf() > 0.5
	var x_offset = viewport_size.x / 2 + extra_spawn_distance  # Increased!
	
	if spawn_left:
		cloud.global_position.x = camera.global_position.x - x_offset
	else:
		cloud.global_position.x = camera.global_position.x + x_offset
	
	cloud.global_position.y = camera.global_position.y + randf_range(spawn_y_min, spawn_y_max)
	
	if cloud.has_method("set_speed"):
		cloud.set_speed(cloud_speed)
	
	await get_tree().create_timer(cloud_lifetime).timeout
	if is_instance_valid(cloud):
		cloud.queue_free()
