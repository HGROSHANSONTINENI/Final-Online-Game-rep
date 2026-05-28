extends Node2D

@export var cloud_scene: PackedScene
@export var spawn_interval_min: float = 1.0
@export var spawn_interval_max: float = 3.0
@export var spawn_y_min: float = -300.0
@export var spawn_y_max: float = 300.0
@export var cloud_speed: float = 50.0
@export var cloud_lifetime: float = 20.0
@export var extra_spawn_distance: float = 100.0
@export var max_clouds: int = 15
@export var min_scale: float = 3.0
@export var max_scale: float = 8.0

@onready var camera: Camera2D = get_parent()

var active_clouds: Array[Node2D] = []

func _ready() -> void:
	if not camera is Camera2D:
		camera = get_viewport().get_camera_2d()
	spawn_loop()

func spawn_loop() -> void:
	while true:
		# cleanup
		active_clouds = active_clouds.filter(func(c): return is_instance_valid(c))
		
		if active_clouds.size() < max_clouds:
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
	active_clouds.append(cloud)
	
	# random pos, outside the screen
	var spawn_left = randf() > 0.5
	var x_offset = viewport_size.x / 2.0 + extra_spawn_distance
	
	cloud.global_position.x = camera.global_position.x - x_offset if spawn_left else camera.global_position.x + x_offset
	cloud.global_position.y = camera.global_position.y + randf_range(spawn_y_min, spawn_y_max)
	
	# random scale
	var random_scale = randf_range(min_scale, max_scale)
	cloud.scale = Vector2(random_scale, random_scale)
	cloud.modulate.a = remap(random_scale, min_scale, max_scale, 0.3, 1.0)
	
	
	if cloud.has_method("set_speed"):
		var speed_mod = remap(random_scale, min_scale, max_scale, 0.5, 1.5)
		cloud.set_speed(cloud_speed * speed_mod)
	
	# auto delete
	await get_tree().create_timer(cloud_lifetime).timeout
	if is_instance_valid(cloud):
		active_clouds.erase(cloud)
		cloud.queue_free()
